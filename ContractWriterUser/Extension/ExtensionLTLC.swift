//
//  ExtensionLTLC.swift
//  ContractWriterUser
//
//  Created by Dharmani Apps on 06/01/26.
//

import Foundation
import UIKit

// MARK: - UIViewController + Network Monitoring

extension UIViewController {

    /// Call in `viewWillAppear` to start receiving low-connectivity alerts.
    /// Call the paired `stopObservingNetworkQuality()` in `viewWillDisappear`.
    func startObservingNetworkQuality() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleNetworkStatusChanged(_:)),
            name: .networkStatusChanged,
            object: nil
        )
    }

    /// Call in `viewWillDisappear` to stop receiving low-connectivity alerts.
    func stopObservingNetworkQuality() {
        NotificationCenter.default.removeObserver(self, name: .networkStatusChanged, object: nil)
    }

    @objc private func handleNetworkStatusChanged(_ notification: Notification) {
        guard let info = notification.userInfo else { return }
        let isConnected = info["isConnected"] as? Bool ?? true
        let isLow      = info["isLow"]       as? Bool ?? false

        if !isConnected {
            showNetworkAlert(message: ConstantStringMsg.internetConnection)
        } else if isLow {
            showNetworkAlert(message: ConstantStringMsg.slowConnection)
        }
    }

    private func showNetworkAlert(message: String) {
        // Avoid stacking multiple alerts of the same type
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(
            title: "Connection Issue",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: ConstantStringMsg.OkTitle, style: .default))
        present(alert, animated: true)
    }
}

extension Encodable {
    var convertToDict: [String:AnyObject]? {
        let jsonEncoder = JSONEncoder()
        jsonEncoder.outputFormatting = .prettyPrinted
        do {
            let jsonData = try jsonEncoder.encode(self)
            let dictonary =  try JSONSerialization.jsonObject(with: jsonData, options: .topLevelDictionaryAssumed)
            return dictonary as? [String : AnyObject]
        } catch {
            return nil
        }
    }
    
    var convertToString: String? {
        let jsonEncoder = JSONEncoder()
        jsonEncoder.outputFormatting = .prettyPrinted
        do {
            let jsonData = try jsonEncoder.encode(self)
            return String(data: jsonData, encoding: .utf8)
        } catch {
            return nil
        }
    }
}
