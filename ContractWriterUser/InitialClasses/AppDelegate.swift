//
//  AppDelegate.swift
//  ContractWriterUser
//
//  Created by Dev Dharmaniapps on 16/12/25.
//

import UIKit
import IQKeyboardManagerSwift
import SVProgressHUD
import FirebaseCore
import FirebaseAuth
import Firebase
import FirebaseFirestore
import FirebaseAnalytics
import FirebaseCrashlytics


@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Crash reporting is configured first so that a crash in any of the setup
        // below — keychain migration in particular — is still captured.
        FirebaseApp.configure()
        CrashReporter.start()
        clearKeychainOnFreshInstall()
        DataManager.migrateFromUserDefaultsIfNeeded()
        IQKeyboardManager.shared.isEnabled = true
        IQKeyboardManager.shared.resignOnTouchOutside = true
        IQKeyboardManager.shared.enableAutoToolbar = true
//        saveDeviceInfo()
        SVProgressHUD.setDefaultMaskType(.black)
        registerForPushNotifications()
        UIApplication.shared.registerForRemoteNotifications()
        return true
    }
    
    // MARK: Fresh Install Detection

    /// iOS Keychain persists across app deletions. This clears all keychain data
    /// on the very first launch after a fresh install by using a UserDefaults flag
    /// (which IS cleared when the app is deleted) as a sentinel.
    private func clearKeychainOnFreshInstall() {
        let hasLaunchedKey = "com.ltlc.has_launched_before"
        if !UserDefaults.standard.bool(forKey: hasLaunchedKey) {
            // UserDefaults is wiped on app deletion but Keychain is not.
            // On a fresh install we must unconditionally clear all Keychain data.
            Keychain.delete(forKey: KeychainKey.accessToken)
            Keychain.delete(forKey: KeychainKey.userEmail)
            Keychain.delete(forKey: KeychainKey.userPassword)
            Keychain.delete(forKey: KeychainKey.userName)
            Keychain.delete(forKey: KeychainKey.name)
            Keychain.delete(forKey: KeychainKey.userID)
            DataManager.isRememberMe = false
            UserDefaults.standard.set(true, forKey: hasLaunchedKey)
        }
    }
    
//    func saveDeviceInfo() {
//        let db = Firestore.firestore()
//        let device = UIDevice.current
//        let deviceID = device.identifierForVendor?.uuidString ?? "unknown"
//        let docRef = db.collection("devices").document(deviceID)
//        docRef.getDocument { snapshot, error in
//            if let error = error {
//#if DEBUG
//                print("saveDeviceInfo: existence check failed:", error)
//#endif
//                return
//            }
//            if snapshot?.exists == true {
//                // Device already recorded — skip writing again.
//                return
//            }
//            let data: [String: Any] = [
//                "deviceID": deviceID,
//                "bundleID": Bundle.main.bundleIdentifier ?? "unknown",
//                "appName": Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "",
//                "deviceModel": device.model,
//                "systemName": device.systemName,
//                "iosVersion": device.systemVersion,
//                "appVersion": Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "",
//                "firstSeen": FieldValue.serverTimestamp()
//            ]
//            print(data)
//            docRef.setData(data)
//        }
//    }

    // MARK: UISceneSession Lifecycle
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }

}

extension AppDelegate : UNUserNotificationCenterDelegate {
    
    func registerForPushNotifications() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.badge, .alert, .sound]) { _, _ in }
    }
    
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        DataManager.deviceToken = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        #if DEBUG
        print("Failed to register for push notifications:", error)
        #endif
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any], fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        if Auth.auth().canHandleNotification(userInfo) {
            completionHandler(.noData)
            return
        }
        completionHandler(.newData)
    }
}
