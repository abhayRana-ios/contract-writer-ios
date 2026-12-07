//
//  DataManager.swift
//  Heros & Villains
//
//  Created by Dharmani Apps on 25/11/25.
//

import Foundation
import Security

// MARK: - Keychain Keys

enum KeychainKey {
    static let accessToken  = "com.ltlc.access_token"
    static let deviceToken  = "com.ltlc.device_token"
    static let userEmail    = "com.ltlc.credential.email"
    static let userPassword = "com.ltlc.credential.password"
    static let userName     = "com.ltlc.user.username"
    static let name         = "com.ltlc.user.name"
    static let userID       = "com.ltlc.user.id"
}

// MARK: - Keychain

enum Keychain {

    private static let service: String = Bundle.main.bundleIdentifier ?? "com.ltlc.app"

    @discardableResult
    static func save(_ value: String, forKey key: String) -> Bool {
        let data = Data(value.utf8)
        // Delete using a broad query (no kSecAttrSynchronizable filter) so that legacy
        // items saved without this attribute are also removed before the new item is added.
        let deleteQuery: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: key
        ]
        SecItemDelete(deleteQuery as CFDictionary)
        // kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly: accessible after first unlock,
        // device-only (never synced to iCloud Keychain, not included in encrypted backups).
        let addQuery: [CFString: Any] = [
            kSecClass:              kSecClassGenericPassword,
            kSecAttrService:        service,
            kSecAttrAccount:        key,
            kSecValueData:          data,
            kSecAttrAccessible:     kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecAttrSynchronizable: false
        ]
        return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
    }

    static func load(forKey key: String) -> String? {
        let query: [CFString: Any] = [
            kSecClass:        kSecClassGenericPassword,
            kSecAttrService:  service,
            kSecAttrAccount:  key,
            kSecReturnData:   true,
            kSecMatchLimit:   kSecMatchLimitOne
        ]
        var item: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else { return nil }
        return value
    }

    @discardableResult
    static func delete(forKey key: String) -> Bool {
        let query: [CFString: Any] = [
            kSecClass:        kSecClassGenericPassword,
            kSecAttrService:  service,
            kSecAttrAccount:  key
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }
}

// MARK: - DataManager

class DataManager {

    /// Moves sensitive values previously stored in UserDefaults into the Keychain.
    /// Call once from AppDelegate before any UI is presented.
    static func migrateFromUserDefaultsIfNeeded() {
        // v1: token, deviceToken, credentials → Keychain
        let v1Flag = "com.ltlc.keychain_migrated_v1"
        if !UserDefaults.standard.bool(forKey: v1Flag) {
            let v1: [(udKey: String, kcKey: String)] = [
                ("access_token", KeychainKey.accessToken),
                ("deviceToken",  KeychainKey.deviceToken),
                ("userEmail",    KeychainKey.userEmail),
                ("userPassword", KeychainKey.userPassword)
            ]
            for entry in v1 {
                if let old = UserDefaults.standard.string(forKey: entry.udKey), !old.isEmpty {
                    Keychain.save(old, forKey: entry.kcKey)
                    UserDefaults.standard.removeObject(forKey: entry.udKey)
                }
            }
            UserDefaults.standard.set(true, forKey: v1Flag)
        }

        // v2: PII (userName, name, userID) → Keychain; re-save all tokens with
        //     kSecAttrSynchronizable=false so they are no longer iCloud-syncable.
        let v2Flag = "com.ltlc.keychain_migrated_v2"
        if !UserDefaults.standard.bool(forKey: v2Flag) {
            let piiMigrations: [(udKey: String, kcKey: String)] = [
                ("userName", KeychainKey.userName),
                ("name",     KeychainKey.name)
            ]
            for entry in piiMigrations {
                if let old = UserDefaults.standard.string(forKey: entry.udKey), !old.isEmpty {
                    Keychain.save(old, forKey: entry.kcKey)
                    UserDefaults.standard.removeObject(forKey: entry.udKey)
                }
            }
            let uid = UserDefaults.standard.integer(forKey: "userID")
            if uid != 0 {
                Keychain.save("\(uid)", forKey: KeychainKey.userID)
                UserDefaults.standard.removeObject(forKey: "userID")
            }
            // Re-save existing Keychain tokens to apply the new device-only attribute.
            for key in [KeychainKey.accessToken, KeychainKey.deviceToken,
                        KeychainKey.userEmail, KeychainKey.userPassword] {
                if let existing = Keychain.load(forKey: key) {
                    Keychain.save(existing, forKey: key)
                }
            }
            UserDefaults.standard.set(true, forKey: v2Flag)
        }
    }

    static func removeUserDataResponse() {
        UserDefaults.standard.removeObject(forKey: "userData")
    }

    /// Clears all user-specific data from Keychain and UserDefaults on logout or account deletion.
    static var isRememberMe: Bool {
        set { UserDefaults.standard.set(newValue, forKey: "com.ltlc.rememberMe") }
        get { UserDefaults.standard.bool(forKey: "com.ltlc.rememberMe") }
    }

    static func clearUserSession() {
        CrashReporter.log("session cleared (rememberMe: \(isRememberMe))")
        token = nil
        userName = nil
        name = nil
        userID = nil
        profileImage = nil
        ProfileSessionStore.shared.clear()
        // Only wipe saved credentials if the user did NOT choose "Remember Me"
        if !isRememberMe {
            Keychain.delete(forKey: KeychainKey.userEmail)
            Keychain.delete(forKey: KeychainKey.userPassword)
        }
        UserDefaults.standard.removeObject(forKey: "userData")
    }

    static var currentScreenCount: Int? {
        set { UserDefaults.standard.set(newValue, forKey: "currentScreenCount") }
        get { UserDefaults.standard.integer(forKey: "currentScreenCount") }
    }

    static var deviceToken: String? {
        set {
            if let value = newValue, !value.isEmpty {
                Keychain.save(value, forKey: KeychainKey.deviceToken)
            } else {
                Keychain.delete(forKey: KeychainKey.deviceToken)
            }
        }
        get { Keychain.load(forKey: KeychainKey.deviceToken) }
    }

    static var token: String? {
        set {
            if let value = newValue, !value.isEmpty {
                Keychain.save(value, forKey: KeychainKey.accessToken)
            } else {
                Keychain.delete(forKey: KeychainKey.accessToken)
            }
        }
        get { Keychain.load(forKey: KeychainKey.accessToken) }
    }

    static var userName: String? {
        set {
            if let value = newValue, !value.isEmpty { Keychain.save(value, forKey: KeychainKey.userName) }
            else { Keychain.delete(forKey: KeychainKey.userName) }
        }
        get { Keychain.load(forKey: KeychainKey.userName) }
    }
    

    static var name: String? {
        set {
            if let value = newValue, !value.isEmpty { Keychain.save(value, forKey: KeychainKey.name) }
            else { Keychain.delete(forKey: KeychainKey.name) }
        }
        get { Keychain.load(forKey: KeychainKey.name) }
    }

    static var userID: Int? {
        set {
            if let value = newValue { Keychain.save("\(value)", forKey: KeychainKey.userID) }
            else { Keychain.delete(forKey: KeychainKey.userID) }
            // Hooking the setter — rather than each login/logout screen — means every
            // sign-in, sign-out, session expiry and account deletion keeps the crash
            // reports attributed to the right account without any call-site changes.
            CrashReporter.refreshUserIdentity()
        }
        get {
            guard let str = Keychain.load(forKey: KeychainKey.userID) else { return nil }
            return Int(str)
        }
    }

    static var profileImage: String? {
        set { UserDefaults.standard.set(newValue, forKey: "profileImage") }
        get { UserDefaults.standard.string(forKey: "profileImage") }
    }
}
