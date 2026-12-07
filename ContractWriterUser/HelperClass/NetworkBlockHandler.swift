//
//  NetworkBlockHandler.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 25/09/26.
//

import Foundation
import UIKit
import Alamofire
import SVProgressHUD

/// The backend answers with `202` when the caller's IP / Wi-Fi network is blocked.
/// It is not a real "Accepted" response and it is not a server failure either — the
/// user simply has to move to another network (cellular, a different Wi-Fi) to continue.
///
/// Detection and the user-facing banner live here only, so no screen or view model
/// has to know about the `202` convention.
enum NetworkBlockHandler {

    /// Status the backend uses to signal a blocked network.
    static let blockedStatusCode = 202

    /// User-friendly text shown for a blocked network.
    static var message: String { ConstantStringMsg.networkBlockedError }

    /// Body keys that can carry the status when the HTTP code itself is `200`.
    private static let statusKeys = ["status", "code", "status_code"]

    /// `true` when this response means "your network is blocked".
    ///
    /// The HTTP status code is checked first; when the server wraps the status inside
    /// the JSON body instead, the body is inspected as a fallback.
    static func isBlocked(statusCode: Int?, data: Data?) -> Bool {
        if statusCode == blockedStatusCode { return true }

        guard let data, !data.isEmpty,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return false
        }

        for key in statusKeys {
            guard let value = json[key] else { continue }
            if let intValue = value as? Int, intValue == blockedStatusCode { return true }
            if let stringValue = value as? String, Int(stringValue) == blockedStatusCode { return true }
        }
        return false
    }

    /// The error handed back to the caller, so existing failure handling
    /// (loaders, re-enabling buttons, observers) keeps working unchanged.
    static func error(domain: String = "AFWrapperError") -> NSError {
        NSError(domain: domain,
                code: blockedStatusCode,
                userInfo: [NSLocalizedDescriptionKey: message])
    }

    private static var lastShown: Date?
    private static let repeatInterval: TimeInterval = 3

    /// Shows the banner once, even when several requests are blocked at the same time.
    static func notifyUser() {
        DispatchQueue.main.async {
            let now = Date()
            if let lastShown, now.timeIntervalSince(lastShown) < repeatInterval { return }
            lastShown = now
            SVProgressHUD.dismiss()
            NotificationAlert.NotificationAlert(titles: message)
        }
    }

    /// Used by the response handlers: reports the block to the user and tells the
    /// caller whether the response was handled here.
    @discardableResult
    static func handleIfBlocked(statusCode: Int?, data: Data?) -> Bool {
        guard isBlocked(statusCode: statusCode, data: data) else { return false }
        #if DEBUG
        print("🚧 Network blocked (\(blockedStatusCode)) — asking the user to switch networks")
        #endif
        notifyUser()
        return true
    }
}

/// Catch-all: every request in the app goes through `NetworkSession.shared`, so this
/// monitor sees them all — including any call site added later that forgets to check.
/// It only reports to the user; it never changes the outcome of a request.
final class NetworkBlockMonitor: EventMonitor {

    let queue = DispatchQueue(label: "com.ltlc.networkblockmonitor")

    func request(_ request: Request, didCompleteTask task: URLSessionTask, with error: AFError?) {
        let statusCode = (task.response as? HTTPURLResponse)?.statusCode
        let data = (request as? DataRequest)?.data
        NetworkBlockHandler.handleIfBlocked(statusCode: statusCode, data: data)
    }
}
