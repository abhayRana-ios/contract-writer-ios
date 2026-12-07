//
//  ProfileSessionStore.swift
//  LTLC
//

import Foundation

/// In-memory cache of the signed-in user's profile, shared across every screen
/// that fetches or updates it (Profile, Edit Profile, etc.).
///
/// Lets a screen render the last-known profile immediately on appearance —
/// including right after an edit — instead of starting from a placeholder
/// every time, while it refreshes from the network in the background.
/// Cleared on logout/account deletion via `DataManager.clearUserSession()`.
final class ProfileSessionStore {
    static let shared = ProfileSessionStore()
    private init() {}

    private(set) var profile: AuthData?

    func update(_ profile: AuthData?) {
        self.profile = profile
    }

    func clear() {
        profile = nil
    }
}
