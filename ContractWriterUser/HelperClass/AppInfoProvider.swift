//
//  AppInfoProvider.swift
//  LTLC
//

import Foundation

/// Snapshot of the information shown on the About screen.
struct AppInfo {
    let name: String
    let version: String
    let build: String
    let updatedDate: Date?
    let sizeInBytes: Int64?

    /// e.g. "1.0 (33)"
    var displayVersion: String {
        build.isEmpty ? version : "\(version) (\(build))"
    }
}

/// Resolves app metadata from Info.plist, with App Store (iTunes Lookup API) and on-device fallbacks.
///
/// Priority:
/// - Name / version / build: always Info.plist — this is what is actually installed.
/// - Updated date: App Store release date of the installed version, else the binary's build date.
/// - Size: App Store size of the installed version, else the size of the app bundle on disk.
enum AppInfoProvider {

    private static let bundle = Bundle.main
    @MainActor private static var cachedInfo: AppInfo?

    /// Info.plist values only. Cheap and synchronous, safe to call on the main thread.
    static var localInfo: AppInfo {
        AppInfo(
            name: infoValue("CFBundleDisplayName") ?? infoValue("CFBundleName") ?? "—",
            version: infoValue("CFBundleShortVersionString") ?? "—",
            build: infoValue("CFBundleVersion") ?? "",
            updatedDate: buildDate,
            sizeInBytes: nil
        )
    }

    /// Full info, merging App Store metadata when available. Result is cached for the app session.
    @MainActor static func fetchInfo() async -> AppInfo {
        if let cachedInfo { return cachedInfo }

        let local = localInfo
        let storeApp = await lookupAppStore()
        // Only trust store data when it describes the installed version (TestFlight / dev builds won't match).
        let matchingStoreApp = storeApp?.version == local.version ? storeApp : nil

        let storeSize = matchingStoreApp?.fileSizeBytes.flatMap { Int64($0) }
        let size: Int64?
        if let storeSize {
            size = storeSize
        } else {
            size = await Task.detached(priority: .utility) { bundleSizeOnDisk() }.value
        }

        let info = AppInfo(
            name: local.name,
            version: local.version,
            build: local.build,
            updatedDate: matchingStoreApp?.currentVersionReleaseDate ?? local.updatedDate,
            sizeInBytes: size
        )
        cachedInfo = info
        return info
    }

    // MARK: - Local helpers

    private static func infoValue(_ key: String) -> String? {
        guard let value = bundle.object(forInfoDictionaryKey: key) as? String, !value.isEmpty else { return nil }
        return value
    }

    /// Modification date of the main executable — i.e. when this build was produced / installed.
    private static var buildDate: Date? {
        guard let url = bundle.executableURL else { return nil }
        return (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    /// Total allocated size of the .app bundle. Walks the file tree, so call off the main thread.
    private static func bundleSizeOnDisk() -> Int64? {
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .fileAllocatedSizeKey]
        guard let enumerator = FileManager.default.enumerator(at: bundle.bundleURL,
                                                              includingPropertiesForKeys: keys) else { return nil }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)) else { continue }
            total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
        }
        return total > 0 ? total : nil
    }

    // MARK: - App Store lookup

    private struct LookupResponse: Decodable {
        let resultCount: Int
        let results: [StoreApp]
    }

    private struct StoreApp: Decodable {
        let version: String?
        let currentVersionReleaseDate: Date?
        let fileSizeBytes: String?
    }

    /// Queries the public iTunes Lookup API, first in the device's storefront region, then the default (US) one.
    private static func lookupAppStore() async -> StoreApp? {
        guard let bundleId = bundle.bundleIdentifier else { return nil }

        var countries: [String?] = [nil]
        if let region = currentRegionCode?.lowercased(), region != "us" {
            countries.insert(region, at: 0)
        }

        for country in countries {
            if let app = await lookup(bundleId: bundleId, country: country) {
                return app
            }
        }
        return nil
    }

    private static func lookup(bundleId: String, country: String?) async -> StoreApp? {
        var components = URLComponents(string: "https://itunes.apple.com/lookup")
        components?.queryItems = [URLQueryItem(name: "bundleId", value: bundleId)]
        if let country {
            components?.queryItems?.append(URLQueryItem(name: "country", value: country))
        }
        guard let url = components?.url else { return nil }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.httpMethod = "GET"

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            return try decoder.decode(LookupResponse.self, from: data).results.first
        } catch {
            return nil
        }
    }

    private static var currentRegionCode: String? {
        if #available(iOS 16, *) {
            return Locale.current.region?.identifier
        }
        return Locale.current.regionCode
    }
}
