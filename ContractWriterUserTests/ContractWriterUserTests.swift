//
//  ContractWriterUserTests.swift
//  ContractWriterUserTests
//
//  Created by Dev Dharmaniapps on 16/12/25.
//
//  Unit tests covering:
//    1. Keychain helper — save / load / delete
//    2. DataManager — token & deviceToken via Keychain
//    3. DataManager migration — UserDefaults → Keychain (one-time)
//    4. Credential storage — storeCredential / removeCredential
//    5. AuthVM validation — invalid inputs short-circuit before hitting the network
//    6. Password regex — isValidPassword
//    7. LTLCViewApiService — URL path construction & search-param percent-encoding
//    8. AuthViewApiService — path correctness & HTTP method mapping

import Testing
import Foundation
@testable import ContractWriterUser

// MARK: - Helpers

private extension String {
    /// Returns the string after percent-decoding (for assertion readability only).
    var decoded: String { removingPercentEncoding ?? self }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 1 — Keychain Tests
// ─────────────────────────────────────────────────────────────────────────────

@Suite("Keychain — secure value storage")
struct KeychainTests {

    // Use unique keys per test so parallel runs cannot interfere.
    @Test("save then load returns the same value")
    func saveAndLoad() {
        let key = "com.ltlc.test.kc.saveLoad"
        defer { Keychain.delete(forKey: key) }

        Keychain.save("hello_keychain", forKey: key)
        #expect(Keychain.load(forKey: key) == "hello_keychain")
    }

    @Test("saving twice overwrites the previous value")
    func overwriteReplaces() {
        let key = "com.ltlc.test.kc.overwrite"
        defer { Keychain.delete(forKey: key) }

        Keychain.save("first", forKey: key)
        Keychain.save("second", forKey: key)
        #expect(Keychain.load(forKey: key) == "second")
    }

    @Test("delete removes the stored value")
    func deleteRemovesValue() {
        let key = "com.ltlc.test.kc.delete"
        Keychain.save("to_delete", forKey: key)
        Keychain.delete(forKey: key)
        #expect(Keychain.load(forKey: key) == nil)
    }

    @Test("loading a key that was never saved returns nil")
    func loadMissingKeyReturnsNil() {
        let key = "com.ltlc.test.kc.missing.9x7z2"
        Keychain.delete(forKey: key)  // ensure clean state
        #expect(Keychain.load(forKey: key) == nil)
    }

    @Test("two distinct keys do not collide")
    func distinctKeysAreIsolated() {
        let keyA = "com.ltlc.test.kc.isolationA"
        let keyB = "com.ltlc.test.kc.isolationB"
        defer {
            Keychain.delete(forKey: keyA)
            Keychain.delete(forKey: keyB)
        }

        Keychain.save("alpha", forKey: keyA)
        Keychain.save("beta",  forKey: keyB)
        #expect(Keychain.load(forKey: keyA) == "alpha")
        #expect(Keychain.load(forKey: keyB) == "beta")
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 2 — DataManager Token & DeviceToken Tests
// ─────────────────────────────────────────────────────────────────────────────

@Suite("DataManager — Keychain-backed properties")
struct DataManagerTests {

    @Test("token persists across set/get")
    func tokenRoundTrip() async {
        await MainActor.run {
            let previous = DataManager.token
            defer { DataManager.token = previous }

            DataManager.token = "tok_unit_test_abc"
            #expect(DataManager.token == "tok_unit_test_abc")
        }
    }

    @Test("setting token to nil removes it from Keychain")
    func nilTokenClearsKeychain() async {
        await MainActor.run {
            DataManager.token = "temporary_tok"
            DataManager.token = nil
            #expect(DataManager.token == nil)
        }
    }

    @Test("setting token to empty string is treated as nil")
    func emptyStringTreatedAsNil() async {
        await MainActor.run {
            DataManager.token = "existing_token"
            DataManager.token = ""
            #expect(DataManager.token == nil)
        }
    }

    @Test("deviceToken persists across set/get")
    func deviceTokenRoundTrip() async {
        await MainActor.run {
            let previous = DataManager.deviceToken
            defer { DataManager.deviceToken = previous }

            DataManager.deviceToken = "device_unit_test_xyz"
            #expect(DataManager.deviceToken == "device_unit_test_xyz")
        }
    }

    @Test("setting deviceToken to nil removes it")
    func nilDeviceTokenClears() async {
        await MainActor.run {
            DataManager.deviceToken = "dev_tok"
            DataManager.deviceToken = nil
            #expect(DataManager.deviceToken == nil)
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 3 — DataManager Migration Tests
// ─────────────────────────────────────────────────────────────────────────────

@Suite("DataManager — UserDefaults → Keychain migration")
struct DataManagerMigrationTests {

    private static let flagKey = "com.ltlc.keychain_migrated_v1"

    // Each test resets the migration flag and cleans up afterward.

    @Test("migrates access_token from UserDefaults into Keychain")
    func migratesToken() async {
        await MainActor.run {
            UserDefaults.standard.removeObject(forKey: Self.flagKey)
            defer {
                DataManager.token = nil
                UserDefaults.standard.removeObject(forKey: Self.flagKey)
            }

            UserDefaults.standard.set("old_tok_migrate_test", forKey: "access_token")
            DataManager.migrateFromUserDefaultsIfNeeded()

            #expect(DataManager.token == "old_tok_migrate_test")
            #expect(UserDefaults.standard.string(forKey: "access_token") == nil)
        }
    }

    @Test("migration runs only once — second call is a no-op")
    func migrationRunsOnce() async {
        await MainActor.run {
            UserDefaults.standard.removeObject(forKey: Self.flagKey)
            defer {
                DataManager.token = nil
                UserDefaults.standard.removeObject(forKey: Self.flagKey)
            }

            UserDefaults.standard.set("first_token", forKey: "access_token")
            DataManager.migrateFromUserDefaultsIfNeeded()          // run 1

            // Planting a new value in UserDefaults shouldn't be picked up
            UserDefaults.standard.set("second_token", forKey: "access_token")
            DataManager.migrateFromUserDefaultsIfNeeded()          // run 2 — no-op

            #expect(DataManager.token == "first_token")            // still from run 1
        }
    }

    @Test("migration with no UserDefaults value leaves Keychain empty")
    func migrationSkipsAbsentValues() async {
        await MainActor.run {
            UserDefaults.standard.removeObject(forKey: Self.flagKey)
            UserDefaults.standard.removeObject(forKey: "access_token")
            defer { UserDefaults.standard.removeObject(forKey: Self.flagKey) }

            DataManager.migrateFromUserDefaultsIfNeeded()
            // Token was nil before and after — no crash, no stale value
            #expect(DataManager.token == nil)
        }
    }

    @Test("migrates email credential from UserDefaults")
    func migratesEmail() async {
        await MainActor.run {
            UserDefaults.standard.removeObject(forKey: Self.flagKey)
            defer {
                removeCredential()
                UserDefaults.standard.removeObject(forKey: Self.flagKey)
            }

            UserDefaults.standard.set("migrated@example.com", forKey: "userEmail")
            DataManager.migrateFromUserDefaultsIfNeeded()

            #expect(Keychain.load(forKey: KeychainKey.userEmail) == "migrated@example.com")
            #expect(UserDefaults.standard.string(forKey: "userEmail") == nil)
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 4 — Credential Storage Tests
// ─────────────────────────────────────────────────────────────────────────────

@Suite("storeCredential / removeCredential")
struct CredentialStorageTests {

    @Test("stored credentials are readable back from Keychain")
    func storeAndRetrieve() {
        defer { removeCredential() }

        storeCredential(email: "user@test.com", password: "S3cure!Pass")
        #expect(Keychain.load(forKey: KeychainKey.userEmail)    == "user@test.com")
        #expect(Keychain.load(forKey: KeychainKey.userPassword) == "S3cure!Pass")
    }

    @Test("removeCredential wipes both email and password entries")
    func removeWipesCredentials() {
        storeCredential(email: "a@b.com", password: "p4ssw0rd!")
        removeCredential()
        #expect(Keychain.load(forKey: KeychainKey.userEmail)    == nil)
        #expect(Keychain.load(forKey: KeychainKey.userPassword) == nil)
    }

    @Test("calling storeCredential twice replaces both values")
    func overwriteReplacesOldCredentials() {
        defer { removeCredential() }

        storeCredential(email: "old@example.com", password: "OldPass1!")
        storeCredential(email: "new@example.com", password: "NewPass2@")
        #expect(Keychain.load(forKey: KeychainKey.userEmail)    == "new@example.com")
        #expect(Keychain.load(forKey: KeychainKey.userPassword) == "NewPass2@")
    }

    @Test("email and password are stored independently")
    func emailAndPasswordAreIndependent() {
        defer { removeCredential() }

        storeCredential(email: "check@domain.io", password: "Check99$")
        // Verify neither value bleeds into the other key
        #expect(Keychain.load(forKey: KeychainKey.userEmail)    != "Check99$")
        #expect(Keychain.load(forKey: KeychainKey.userPassword) != "check@domain.io")
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 5 — AuthVM Validation (no network calls triggered)
// ─────────────────────────────────────────────────────────────────────────────

/// Concrete mock that records which protocol callbacks are invoked.
@MainActor
final class MockAuthObserver: AuthProtocol {
    private(set) var successCount = 0
    private(set) var failedCount  = 0
    private(set) var lastError: String?

    func success()             { successCount += 1 }
    func getProfileData()      {}
    func appleLoginSuccess()   {}
    func googleLoginSuccess()  {}
    func failed(error: String) { failedCount += 1; lastError = error }
}

@Suite("AuthVM — input validation short-circuits before any network call")
@MainActor
struct AuthVMValidationTests {

    // Helper: create a minimal AuthParam for login scenarios.
    private func loginParam(email: String, password: String) -> AuthParam {
        AuthParam(email: email, password: password, device_token: "", device_type: "ios")
    }

    @Test("empty email → observer.success() never called")
    func emptyEmailBlocksLogin() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.loginAPi(param: loginParam(email: "", password: "ValidPass1!"), isRememberMe: false)
        #expect(obs.successCount == 0)
        // failed() is also not called — validation short-circuits via early return
        #expect(obs.failedCount == 0)
    }

    @Test("malformed email (no @) → observer.success() never called")
    func malformedEmailBlocksLogin() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.loginAPi(param: loginParam(email: "notanemail", password: "ValidPass1!"), isRememberMe: false)
        #expect(obs.successCount == 0)
    }

    @Test("email without domain (user@) → observer.success() never called")
    func emailNoDomainBlocksLogin() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.loginAPi(param: loginParam(email: "user@", password: "ValidPass1!"), isRememberMe: false)
        #expect(obs.successCount == 0)
    }

    @Test("empty password → observer.success() never called")
    func emptyPasswordBlocksLogin() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.loginAPi(param: loginParam(email: "user@example.com", password: ""), isRememberMe: false)
        #expect(obs.successCount == 0)
    }

    @Test("forgot-password with empty email → observer.success() never called")
    func forgotPasswordEmptyEmail() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.forgot(param: AuthParam(email: ""))
        #expect(obs.successCount == 0)
    }

    @Test("forgot-password with bad email format → observer.success() never called")
    func forgotPasswordBadFormat() {
        let obs = MockAuthObserver()
        let vm  = AuthVM(observer: obs)
        vm.forgot(param: AuthParam(email: "not-valid"))
        #expect(obs.successCount == 0)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 6 — Password Regex (AuthVM.isValidPassword)
// ─────────────────────────────────────────────────────────────────────────────

@Suite("AuthVM — isValidPassword regex")
@MainActor
struct PasswordValidationTests {

    @Test("meets all requirements — passes")
    func validPasswords() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("Secure1!")      == true)
        #expect(vm.isValidPassword("MyP@ssword99")  == true)
        #expect(vm.isValidPassword("Ab1!wxyz")      == true)  // exactly 8 chars
    }

    @Test("fewer than 8 chars — fails")
    func tooShort() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("Ab1!")    == false)   // 4 chars
        #expect(vm.isValidPassword("Ab1!xyz") == false)   // 7 chars
    }

    @Test("missing uppercase letter — fails")
    func missingUppercase() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("password1!") == false)
    }

    @Test("missing lowercase letter — fails")
    func missingLowercase() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("PASSWORD1!") == false)
    }

    @Test("missing digit — fails")
    func missingDigit() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("Password!!") == false)
    }

    @Test("missing special character — fails")
    func missingSpecial() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("Password1") == false)
    }

    @Test("exactly 8 chars with all requirements — passes")
    func exactlyEightPasses() {
        let vm = AuthVM()
        #expect(vm.isValidPassword("Ab1!xyzw") == true)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 7 — LTLCViewApiService URL Construction
// ─────────────────────────────────────────────────────────────────────────────

@Suite("LTLCViewApiService — URL path construction")
struct LTLCViewApiServiceTests {

    // MARK: Base-URL prefix

    @Test("all paths start with Constant.baseUrl")
    func allPathsUseBaseURL() {
        let cases: [LTLCViewApiService] = [
            .getProfile,
            .companySize,
            .getSignature,
            .getAllUserContractOrEstimate(search: ""),
            .getAllUserInvoices(search: ""),
            .getAllUserOrders(search: ""),
            .getAllUserContractDetail(id: 1),
            .getUserEstimateInvoiceDetail(id: 1),
            .getcardList,
            .customerRegister,
        ]
        for svc in cases {
            #expect(svc.path.hasPrefix(Constant.baseUrl), "Expected baseUrl prefix: \(svc.path)")
        }
    }

    // MARK: Endpoint names

    @Test("getProfile path ends with 'getProfile'")
    func getProfilePath() {
        #expect(LTLCViewApiService.getProfile.path == Constant.baseUrl + "getProfile")
    }

    @Test("getAllUserContractDetail path includes the supplied id")
    func contractDetailIncludesId() {
        let svc = LTLCViewApiService.getAllUserContractDetail(id: 42)
        #expect(svc.path.contains("42"))
    }

    @Test("getUserInvoiceDetail path includes the supplied invoiceID")
    func invoiceDetailIncludesId() {
        let svc = LTLCViewApiService.getUserInvoiceDetail(invoiceID: "INV-007")
        #expect(svc.path.contains("INV-007"))
    }

    // MARK: URL encoding — search parameters

    @Test("plain alphanumeric search passes through unmodified")
    func plainSearchPassesThrough() {
        let svc = LTLCViewApiService.getAllUserContractOrEstimate(search: "invoice123")
        #expect(svc.path.contains("invoice123"))
    }

    @Test("space in contract search is percent-encoded as %20")
    func contractSearchSpaceEncoded() {
        let svc = LTLCViewApiService.getAllUserContractOrEstimate(search: "hello world")
        #expect(!svc.path.contains("hello world"),  "Raw space must be encoded")
        #expect(svc.path.contains("hello%20world"), "Space must appear as %20")
    }

    @Test("space in invoice search is percent-encoded")
    func invoiceSearchSpaceEncoded() {
        let svc = LTLCViewApiService.getAllUserInvoices(search: "inv 01")
        #expect(!svc.path.contains("inv 01"))
        #expect(svc.path.contains("inv%2001"))
    }

    @Test("space in orders search is percent-encoded")
    func ordersSearchSpaceEncoded() {
        let svc = LTLCViewApiService.getAllUserOrders(search: "order 42")
        #expect(!svc.path.contains("order 42"))
        #expect(svc.path.contains("order%2042"))
    }

    // MARK: HTTP methods

    @Test("getProfile uses GET")
    func getProfileIsGET() {
        #expect(LTLCViewApiService.getProfile.resource.method == .GET)
    }

    @Test("updateProfile uses POST")
    func updateProfileIsPOST() {
        #expect(LTLCViewApiService.updateProfile(param: LTLCParam()).resource.method == .POST)
    }

    @Test("deleteCard uses DELETE")
    func deleteCardIsDELETE() {
        #expect(LTLCViewApiService.deleteCard(id: "1").resource.method == .DELETE)
    }

    @Test("addSignature uses POST")
    func addSignatureIsPOST() {
        #expect(LTLCViewApiService.addSignature(param: LTLCParam()).resource.method == .POST)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 8 — AuthViewApiService URL Construction
// ─────────────────────────────────────────────────────────────────────────────

@Suite("AuthViewApiService — URL path and HTTP method")
struct AuthViewApiServiceTests {

    @Test("login path is correct")
    func loginPath() {
        #expect(AuthViewApiService.login(param: AuthParam()).path == Constant.baseUrl + "login")
    }

    @Test("signup path is correct")
    func signupPath() {
        #expect(AuthViewApiService.signup(param: AuthParam()).path == Constant.baseUrl + "signup")
    }

    @Test("forgetPassword path is correct")
    func forgotPasswordPath() {
        #expect(AuthViewApiService.forgetPassword(param: AuthParam()).path == Constant.baseUrl + "forgetPassword")
    }

    @Test("logout path is correct")
    func logoutPath() {
        #expect(AuthViewApiService.logout.path == Constant.baseUrl + "logout")
    }

    @Test("login uses POST")
    func loginIsPOST() {
        #expect(AuthViewApiService.login(param: AuthParam()).resource.method == .POST)
    }

    @Test("companySize uses GET")
    func companySizeIsGET() {
        #expect(AuthViewApiService.companySize.resource.method == .GET)
    }

    @Test("deleteAccount uses DELETE")
    func deleteAccountIsDELETE() {
        #expect(AuthViewApiService.deleteAccount.resource.method == .DELETE)
    }

    @Test("all paths start with Constant.baseUrl")
    func allPathsUseBaseURL() {
        let cases: [AuthViewApiService] = [
            .signup(param: AuthParam()),
            .login(param: AuthParam()),
            .appleLogin(param: AuthParam()),
            .googleLogin(param: AuthParam()),
            .forgetPassword(param: AuthParam()),
            .logout,
            .companySize,
        ]
        for svc in cases {
            #expect(svc.path.hasPrefix(Constant.baseUrl), "Missing base URL: \(svc.path)")
        }
    }
}
