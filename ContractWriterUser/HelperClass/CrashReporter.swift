//
//  CrashReporter.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 16/10/26.
//

import Foundation
import UIKit
import Alamofire
import FirebaseCore
import FirebaseCrashlytics

/// Single entry point for Firebase Crashlytics.
///
/// Nothing else in the app should import `FirebaseCrashlytics` directly — routing
/// everything through here keeps three guarantees in one place:
///
/// 1. **No PII leaves the device.** Only the numeric account id is attached as the
///    Crashlytics user identifier; emails, names, tokens and request bodies never are.
/// 2. **Non-fatals stay meaningful.** Expected failures (no connectivity, a cancelled
///    request, an expired session) are *not* reported, so the console shows real
///    defects instead of a wall of offline noise.
/// 3. **Call sites stay clean.** `log` / `record` are no-ops when Crashlytics is
///    unavailable, so screens and view models never guard before calling them.
enum CrashReporter {

    // MARK: - Custom key names

    /// Key names are centralised so the Firebase console shows a stable, searchable set.
    private enum Key {
        static let environment   = "environment"
        static let appVersion    = "app_version"
        static let deviceModel   = "device_model"
        static let isLoggedIn    = "is_logged_in"
        static let lastAPIPath   = "last_api_path"
        static let lastAPIStatus = "last_api_status"
        static let screen        = "current_screen"
    }

    // MARK: - Readiness

    /// `Crashlytics.crashlytics()` traps if the default Firebase app has not been
    /// configured. Every entry point below checks this first so that a crash reporter
    /// can never become the thing that crashes the app — including on code paths that
    /// run before `AppDelegate` finishes, such as the Keychain migration.
    private static var isReady: Bool { FirebaseApp.app() != nil }

    // MARK: - Lifecycle

    /// Call once from `AppDelegate`, immediately after `FirebaseApp.configure()`.
    ///
    /// Collection is enabled explicitly rather than relying on the default so the
    /// behaviour cannot be changed accidentally by an `Info.plist` edit, and so that
    /// Debug builds report too — otherwise there is no way to verify the integration
    /// before shipping.
    static func start() {
        guard FirebaseApp.app() != nil else {
            // FirebaseApp.configure() has not run yet. Reporting would be silently
            // dropped, so fail loudly in Debug instead of hiding the wiring mistake.
            assertionFailure("CrashReporter.start() called before FirebaseApp.configure()")
            return
        }

        Crashlytics.crashlytics().setCrashlyticsCollectionEnabled(true)

        setKey(environmentName, forKey: Key.environment)
        setKey(appVersion, forKey: Key.appVersion)
        setKey(UIDevice.current.modelIdentifier, forKey: Key.deviceModel)

        // Re-attach the signed-in account on every cold start: the Keychain survives
        // app launches, but the Crashlytics user identifier does not.
        refreshUserIdentity()

        log("Crashlytics started — env: \(environmentName), app: \(appVersion)")
    }

    // MARK: - User identity

    /// Attaches the signed-in account id, or clears it when signed out.
    ///
    /// Driven from `DataManager` so every login, logout, session-expiry and
    /// account-deletion path updates Crashlytics without having to remember to.
    static func refreshUserIdentity() {
        guard isReady else { return }
        let crashlytics = Crashlytics.crashlytics()
        if let userID = DataManager.userID {
            crashlytics.setUserID("\(userID)")
            crashlytics.setCustomValue(true, forKey: Key.isLoggedIn)
        } else {
            // An empty identifier is how Crashlytics detaches the previous user;
            // passing nil is not supported by the API.
            crashlytics.setUserID("")
            crashlytics.setCustomValue(false, forKey: Key.isLoggedIn)
        }
    }

    // MARK: - Breadcrumbs & keys

    /// Adds a breadcrumb to the log attached to the next crash or non-fatal.
    ///
    /// Never pass tokens, passwords, request bodies or anything else user-identifying —
    /// these lines are uploaded verbatim.
    static func log(_ message: String) {
        #if DEBUG
        print("🧩 Crashlytics: \(message)")
        #endif
        guard isReady else { return }
        Crashlytics.crashlytics().log(message)
    }

    /// Records the screen the user is on, so a crash report shows where they were.
    static func setScreen(_ name: String) {
        setKey(name, forKey: Key.screen)
        log("screen → \(name)")
    }

    static func setKey(_ value: Any?, forKey key: String) {
        guard isReady, let value else { return }
        Crashlytics.crashlytics().setCustomValue(value, forKey: key)
    }

    // MARK: - Non-fatal errors

    /// Reports a handled error that the user should not have hit.
    ///
    /// - Parameters:
    ///   - error: the underlying error.
    ///   - context: where it happened, e.g. `"EstimateVM.saveEstimate"`. Shown as the
    ///     non-fatal's log line, which is what makes a report diagnosable.
    ///   - info: extra non-sensitive detail merged into the report's `userInfo`.
    static func record(_ error: Error,
                       context: String? = nil,
                       info: [String: Any] = [:]) {
        guard isReady else { return }
        guard !isExpected(error) else {
            #if DEBUG
            print("🧩 Crashlytics: skipped expected error — \(error.localizedDescription)")
            #endif
            return
        }

        if let context {
            log("non-fatal in \(context): \(error.localizedDescription)")
        }

        guard !info.isEmpty else {
            Crashlytics.crashlytics().record(error: error)
            return
        }

        // Merge the caller's detail into the reported error so it lands in the
        // console's "keys" tab for this specific non-fatal.
        let nsError = error as NSError
        var userInfo = nsError.userInfo
        for (key, value) in info { userInfo[key] = value }
        if let context { userInfo["context"] = context }
        Crashlytics.crashlytics().record(
            error: NSError(domain: nsError.domain, code: nsError.code, userInfo: userInfo)
        )
    }

    /// Reports a failed API call. Used by the networking layer; safe to call from
    /// view models too when they surface a backend failure the user can't resolve.
    static func recordAPIFailure(path: String,
                                 statusCode: Int?,
                                 message: String,
                                 underlying: Error? = nil) {
        guard isReady else { return }
        let endpoint = redact(path)
        setKey(endpoint, forKey: Key.lastAPIPath)
        setKey(statusCode ?? -1, forKey: Key.lastAPIStatus)

        if let underlying, isExpected(underlying) { return }
        guard isReportable(statusCode: statusCode) else { return }

        let status = statusCode.map { "\($0)" } ?? "no status"
        let error = NSError(
            domain: "LTLC.APIError",
            code: statusCode ?? -1,
            userInfo: [
                NSLocalizedDescriptionKey: "API \(status) — \(endpoint)",
                "endpoint": endpoint,
                "status_code": statusCode ?? -1,
                "server_message": message
            ]
        )
        log("API failure [\(status)] \(endpoint): \(message)")
        Crashlytics.crashlytics().record(error: error)
    }

    /// Records a completed call so the crash report shows what the app was last
    /// talking to. Keys are kept here so `Key` can stay private.
    static func noteAPISuccess(path: String, statusCode: Int?) {
        setKey(redact(path), forKey: Key.lastAPIPath)
        setKey(statusCode ?? -1, forKey: Key.lastAPIStatus)
    }

    // MARK: - Noise filtering

    /// Failures that are part of normal operation and must not be reported.
    ///
    /// Without this filter a user riding a lift generates dozens of "non-fatals" and
    /// the console stops being useful.
    private static func isExpected(_ error: Error) -> Bool {
        if let afError = error.asAFError {
            if afError.isExplicitlyCancelledError { return true }
            if let underlying = afError.underlyingError { return isExpected(underlying) }
            // A trust-evaluation or server-response failure is a real defect.
            return false
        }

        let nsError = error as NSError

        // The app's own sentinels for conditions it already handles in the UI.
        if nsError.domain == "AFWrapperError" {
            // -2 = no internet, 401 = session expired, 202 = network blocked by backend.
            if [-2, 401, NetworkBlockHandler.blockedStatusCode].contains(nsError.code) { return true }
        }

        guard nsError.domain == NSURLErrorDomain else { return false }
        return [
            NSURLErrorCancelled,
            NSURLErrorNotConnectedToInternet,
            NSURLErrorNetworkConnectionLost,
            NSURLErrorTimedOut,
            NSURLErrorDataNotAllowed,
            NSURLErrorInternationalRoamingOff,
            NSURLErrorCallIsActive
        ].contains(nsError.code)
    }

    /// `401` is a handled sign-out and `202` is the backend's "switch networks" signal,
    /// so neither is a defect. Everything else in the 4xx/5xx range is worth seeing.
    private static func isReportable(statusCode: Int?) -> Bool {
        guard let statusCode else { return true }  // transport failure — report it
        if statusCode == 401 || statusCode == NetworkBlockHandler.blockedStatusCode { return false }
        return statusCode >= 400
    }

    /// Strips the query string and keeps only the path, so ids, tokens and search
    /// terms are never uploaded as part of an endpoint name.
    private static func redact(_ path: String) -> String {
        guard let components = URLComponents(string: path) else {
            return path.components(separatedBy: "?").first ?? path
        }
        return components.path.isEmpty ? path : components.path
    }

    // MARK: - Environment

    private static var environmentName: String {
        #if DEBUG
        return "debug"
        #else
        return "release"
        #endif
    }

    private static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    // MARK: - Verification

    #if DEBUG
    /// Crashes the app on purpose to verify the whole pipeline end-to-end.
    ///
    /// How to use it: call this from a button, **run the app from the home screen with
    /// the Xcode debugger detached** (the debugger swallows the signal, so a crash
    /// started from Xcode is never uploaded), then relaunch the app — the report is
    /// sent on the next launch and appears in the console within a few minutes.
    static func forceTestCrash() {
        log("forceTestCrash() — deliberate crash to verify Crashlytics")
        fatalError("Crashlytics verification crash — triggered from CrashReporter.forceTestCrash()")
    }

    /// Sends a non-fatal instead of crashing. Useful because it needs no relaunch:
    /// the report is uploaded on the spot and shows up under "Non-fatals".
    static func sendTestNonFatal() {
        record(
            NSError(domain: "LTLC.Verification", code: 999,
                    userInfo: [NSLocalizedDescriptionKey: "Crashlytics verification non-fatal"]),
            context: "CrashReporter.sendTestNonFatal",
            info: ["triggered_manually": true]
        )
    }
    #endif
}

// MARK: - Network breadcrumbs

/// Every request in the app goes through `NetworkSession.shared`, so attaching this
/// monitor there records a breadcrumb trail for all of them — including call sites
/// added later that never think about crash reporting.
///
/// It only observes; it never changes the outcome of a request.
final class CrashlyticsNetworkMonitor: EventMonitor {

    let queue = DispatchQueue(label: "com.ltlc.crashlytics.networkmonitor")

    func request(_ request: Request, didCompleteTask task: URLSessionTask, with error: AFError?) {
        let method = request.request?.httpMethod ?? "?"
        // `URLComponents.path` drops the query string, so ids and tokens are not logged.
        let path = request.request?.url
            .flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false)?.path } ?? "?"
        let status = (task.response as? HTTPURLResponse)?.statusCode

        if let error {
            CrashReporter.log("← \(method) \(path) failed: \(error.localizedDescription)")
            CrashReporter.recordAPIFailure(path: path,
                                           statusCode: status,
                                           message: error.localizedDescription,
                                           underlying: error)
        } else {
            CrashReporter.log("← \(method) \(path) [\(status.map { "\($0)" } ?? "no status")]")
            CrashReporter.noteAPISuccess(path: path, statusCode: status)
        }
    }
}

// MARK: - Device model

private extension UIDevice {

    /// `UIDevice.model` only ever returns "iPhone"; the hardware identifier
    /// (`iPhone15,2`) is what makes a device-specific crash pattern visible.
    var modelIdentifier: String {
        var systemInfo = utsname()
        uname(&systemInfo)
        let identifier = withUnsafePointer(to: &systemInfo.machine) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
        }
        return identifier.isEmpty ? model : identifier
    }
}
