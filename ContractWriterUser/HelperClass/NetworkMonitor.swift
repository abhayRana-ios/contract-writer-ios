//
//  NetworkMonitor.swift
//  LTLC
//
//  Created by Dr.mac on 27/11/25.
//

import Foundation
import Network

extension Notification.Name {
    static let networkStatusChanged = Notification.Name("networkStatusChanged")
    static let lowConnectivityDetected = Notification.Name("lowConnectivityDetected")
}

@MainActor
class NetworkMonitor {
    static let shared = NetworkMonitor()
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue.global(qos: .background)

    /// True when the device has a network path (does not guarantee actual internet access).
    var isConnected: Bool = false

    /// True when the connection is present but considered low-quality:
    /// cellular on Low Data Mode, or a path marked as constrained/expensive
    /// with no Wi-Fi available.
    var isLowConnectivity: Bool = false

    private init() {
        monitor.pathUpdateHandler = { path in
            Task { @MainActor in
                let connected = path.status == .satisfied
                let low = self.evaluateLowConnectivity(path)

                let connectivityChanged = connected != self.isConnected
                let qualityChanged = low != self.isLowConnectivity

                self.isConnected = connected
                self.isLowConnectivity = low

                if connectivityChanged || qualityChanged {
                    NotificationCenter.default.post(
                        name: .networkStatusChanged,
                        object: nil,
                        userInfo: ["isConnected": connected, "isLow": low]
                    )
                }

                if low {
                    NotificationCenter.default.post(name: .lowConnectivityDetected, object: nil)
                }

                #if DEBUG
                if connected {
                    print("Network: connected | low=\(low)")
                } else {
                    print("Network: disconnected")
                }
                #endif
            }
        }
        monitor.start(queue: queue)
    }

    /// Returns true if the path is reachable but considered slow/limited:
    /// - Uses cellular (no Wi-Fi) AND is constrained or expensive
    /// - Low Data Mode is active (isConstrained)
    private func evaluateLowConnectivity(_ path: NWPath) -> Bool {
        guard path.status == .satisfied else { return false }
        let hasWifi = path.usesInterfaceType(.wifi)
        let isCellularOnly = path.usesInterfaceType(.cellular) && !hasWifi
        let isConstrained = path.isConstrained   // Low Data Mode
        let isExpensive = path.isExpensive        // Cellular or personal hotspot
        return isConstrained || (isCellularOnly && isExpensive)
    }

    func checkInternetConnectivity(completion: @escaping (Bool) -> Void) {
        guard let url = URL(string: "https://www.google.com") else {
            completion(false)
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 5

        // URLSession.shared is intentional here: this is a diagnostic reachability
        // ping to a public host and carries no user data. Using the app's hardened
        // NetworkSession (which pins the server's trust evaluator to charlesh199.sg-host.com)
        // would cause every reachability check to fail certificate validation against google.com.
        let task = URLSession.shared.dataTask(with: request) { _, response, error in
            if error != nil {
                completion(false)
            } else if let httpResponse = response as? HTTPURLResponse,
                      httpResponse.statusCode == 200 {
                completion(true)
            } else {
                completion(false)
            }
        }
        task.resume()
    }
}
