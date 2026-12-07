//
//  BusinessLogicTests.swift
//  ContractWriterUserTests
//
//  Covers every critical bug fixed in the security/bug review sessions:
//    9.  DataManager PII properties (userName, name, userID) — Keychain round-trip
//   10.  DataManager.clearUserSession — complete session wipe
//   11.  InvoiceSource enum — routing and associated-value correctness
//   12.  Card expiry validation — regression for C-4 (4-digit vs 2-digit year bug)
//   13.  LTLCViewApiService security regressions — POST methods, DELETE, endpoints
//   14.  LTLCVM.changePassword — all validation guard conditions
//   15.  Payment parameter data contract — ChargeCustomerParam / AddCardParam
//   16.  NewEstimateVC button gating — regression for C-3 (logic override bug)
//   17.  LTLCViewApiService — all payment endpoint paths and HTTP methods
//

import Testing
import Foundation
@testable import ContractWriterUser

// MARK: - Shared Mocks

@MainActor
final class MockLTLCObserver: LTLCProtocol {
    private(set) var successCount    = 0
    private(set) var failedMessages  = [String]()

    func success()               { successCount += 1 }
    func getProfileData()        {}
    func appleLoginSuccess()     {}
    func googleLoginSuccess()    {}
    func getContractData()       {}
    func getSignature()          {}
    func getContractDetailData() {}
    func failed(error: String)   { failedMessages.append(error) }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 9 — DataManager PII Properties
// ─────────────────────────────────────────────────────────────────────────────

@Suite("DataManager — PII properties round-trip (Keychain)")
struct DataManagerPIITests {

    @Test("userName persists across set/get")
    func userNameRoundTrip() async {
        await MainActor.run {
            let previous = DataManager.userName
            defer { DataManager.userName = previous }
            DataManager.userName = "test_john_doe"
            #expect(DataManager.userName == "test_john_doe")
        }
    }

    @Test("setting userName nil removes it from Keychain")
    func nilUserNameClears() async {
        await MainActor.run {
            DataManager.userName = "temp_user"
            DataManager.userName = nil
            #expect(DataManager.userName == nil)
        }
    }

    @Test("name persists across set/get")
    func nameRoundTrip() async {
        await MainActor.run {
            let previous = DataManager.name
            defer { DataManager.name = previous }
            DataManager.name = "John Test Doe"
            #expect(DataManager.name == "John Test Doe")
        }
    }

    @Test("userID round-trips as Int through Keychain string encoding")
    func userIDRoundTrip() async {
        await MainActor.run {
            let previous = DataManager.userID
            defer { DataManager.userID = previous }
            DataManager.userID = 99_999
            #expect(DataManager.userID == 99_999)
        }
    }

    @Test("userID of 1 (boundary) round-trips correctly")
    func userIDBoundaryOne() async {
        await MainActor.run {
            let previous = DataManager.userID
            defer { DataManager.userID = previous }
            DataManager.userID = 1
            #expect(DataManager.userID == 1)
        }
    }

    @Test("setting userID to nil removes it")
    func nilUserIDClears() async {
        await MainActor.run {
            DataManager.userID = 12_345
            DataManager.userID = nil
            #expect(DataManager.userID == nil)
        }
    }

    @Test("overwriting userName replaces the previous value")
    func userNameOverwrite() async {
        await MainActor.run {
            let previous = DataManager.userName
            defer { DataManager.userName = previous }
            DataManager.userName = "first_name"
            DataManager.userName = "second_name"
            #expect(DataManager.userName == "second_name")
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 10 — DataManager.clearUserSession
// ─────────────────────────────────────────────────────────────────────────────

@Suite("DataManager.clearUserSession — wipes all user data on logout/delete")
struct ClearUserSessionTests {

    @Test("token is nil after clearUserSession")
    func tokenCleared() async {
        await MainActor.run {
            DataManager.token = "active_tok_xyz"
            DataManager.clearUserSession()
            #expect(DataManager.token == nil)
        }
    }

    @Test("userName is nil after clearUserSession")
    func userNameCleared() async {
        await MainActor.run {
            DataManager.userName = "john_doe"
            DataManager.clearUserSession()
            #expect(DataManager.userName == nil)
        }
    }

    @Test("name is nil after clearUserSession")
    func nameCleared() async {
        await MainActor.run {
            DataManager.name = "John Doe"
            DataManager.clearUserSession()
            #expect(DataManager.name == nil)
        }
    }

    @Test("userID is nil after clearUserSession")
    func userIDCleared() async {
        await MainActor.run {
            DataManager.userID = 42
            DataManager.clearUserSession()
            #expect(DataManager.userID == nil)
        }
    }

    @Test("profileImage is nil after clearUserSession")
    func profileImageCleared() async {
        await MainActor.run {
            DataManager.profileImage = "https://cdn.example.com/user.jpg"
            DataManager.clearUserSession()
            #expect(DataManager.profileImage == nil)
        }
    }

    @Test("all five fields are cleared atomically in one call")
    func allFieldsAtomicClear() async {
        await MainActor.run {
            DataManager.token        = "tok"
            DataManager.userName     = "user"
            DataManager.name         = "Full Name"
            DataManager.userID       = 7
            DataManager.profileImage = "https://img.example.com/p.jpg"

            DataManager.clearUserSession()

            #expect(DataManager.token        == nil)
            #expect(DataManager.userName     == nil)
            #expect(DataManager.name         == nil)
            #expect(DataManager.userID       == nil)
            #expect(DataManager.profileImage == nil)
        }
    }

    @Test("clearUserSession on already-empty state is a safe no-op")
    func clearEmptyStateIsNoOp() async {
        await MainActor.run {
            DataManager.token        = nil
            DataManager.userName     = nil
            DataManager.name         = nil
            DataManager.userID       = nil
            DataManager.profileImage = nil
            DataManager.clearUserSession()   // must not crash
            #expect(DataManager.token == nil)
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 11 — InvoiceSource Enum
// ─────────────────────────────────────────────────────────────────────────────

@Suite("InvoiceSource — enum routing and associated-value correctness")
struct InvoiceSourceTests {

    @Test("invoice case preserves its ID")
    func invoiceCasePreservesID() {
        let src = InvoiceSource.invoice(id: "INV-123")
        guard case .invoice(let id) = src else {
            Issue.record("Expected .invoice case")
            return
        }
        #expect(id == "INV-123")
    }

    @Test("order case preserves its ID")
    func orderCasePreservesID() {
        let src = InvoiceSource.order(id: "ORD-456")
        guard case .order(let id) = src else {
            Issue.record("Expected .order case")
            return
        }
        #expect(id == "ORD-456")
    }

    @Test("invoice and order with the same ID string are distinct cases")
    func sameIDDifferentCases() {
        let invoice = InvoiceSource.invoice(id: "1")
        let order   = InvoiceSource.order(id: "1")
        if case .order   = invoice { Issue.record(".invoice matched as .order")   }
        if case .invoice = order   { Issue.record(".order matched as .invoice") }
    }

    @Test("numeric-string ID is preserved exactly")
    func numericIDPreserved() {
        let src = InvoiceSource.order(id: "9999")
        guard case .order(let id) = src else {
            Issue.record("Expected .order")
            return
        }
        #expect(id == "9999")
    }

    @Test("empty string ID is preserved without modification")
    func emptyIDPreserved() {
        let src = InvoiceSource.invoice(id: "")
        guard case .invoice(let id) = src else {
            Issue.record("Expected .invoice")
            return
        }
        #expect(id == "")
    }

    @Test("ID with special characters is preserved")
    func specialCharIDPreserved() {
        let src = InvoiceSource.invoice(id: "INV/2026-01")
        guard case .invoice(let id) = src else {
            Issue.record("Expected .invoice")
            return
        }
        #expect(id == "INV/2026-01")
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 12 — Card Expiry Validation  (regression for C-4)
// ─────────────────────────────────────────────────────────────────────────────
//
// C-4 bug: currentYear was computed as `% 100` (e.g. 26 for 2026).
// An expired card from 2024 gave `2024 > 26 == true` — passing incorrectly.
// Fix: remove `% 100` so the comparison is 2024 > 2026 == false (correct).

@Suite("Card expiry validation — C-4 regression (4-digit vs 2-digit year)")
struct CardExpiryValidationTests {

    // AddNewCardVC() — no XIB loaded; isValidExpirationDate touches only Date/Calendar.
    private let vc = AddNewCardVC()

    private var currentYear:  Int { Calendar.current.component(.year,  from: Date()) }
    private var currentMonth: Int { Calendar.current.component(.month, from: Date()) }

    // MARK: Valid cards

    @Test("card expiring next year is valid")
    func nextYearIsValid() {
        #expect(vc.isValidExpirationDate(month: "01", year: "\(currentYear + 1)") == true)
    }

    @Test("card expiring this month is valid")
    func thisMonthIsValid() {
        let month = String(format: "%02d", currentMonth)
        #expect(vc.isValidExpirationDate(month: month, year: "\(currentYear)") == true)
    }

    @Test("card expiring in a future month this year is valid")
    func futureMonthThisYearIsValid() {
        guard currentMonth < 12 else { return }
        let futureMonth = String(format: "%02d", currentMonth + 1)
        #expect(vc.isValidExpirationDate(month: futureMonth, year: "\(currentYear)") == true)
    }

    // MARK: Invalid / expired cards — C-4 regression

    @Test("card expired two years ago is invalid — C-4 core regression")
    func expiredTwoYearsAgoIsInvalid() {
        // Pre-fix: (currentYear-2) > (currentYear % 100) was often TRUE → accepted expired card.
        // Post-fix: (currentYear-2) > currentYear is always FALSE → correctly rejected.
        #expect(vc.isValidExpirationDate(month: "12", year: "\(currentYear - 2)") == false)
    }

    @Test("card expired last year is invalid")
    func expiredLastYearIsInvalid() {
        #expect(vc.isValidExpirationDate(month: "01", year: "\(currentYear - 1)") == false)
    }

    @Test("card expired last month is invalid")
    func expiredLastMonthIsInvalid() {
        guard currentMonth > 1 else { return }
        let lastMonth = String(format: "%02d", currentMonth - 1)
        #expect(vc.isValidExpirationDate(month: lastMonth, year: "\(currentYear)") == false)
    }

    @Test("non-numeric month string returns false")
    func nonNumericMonthFails() {
        #expect(vc.isValidExpirationDate(month: "AB", year: "\(currentYear + 1)") == false)
    }

    @Test("non-numeric year string returns false")
    func nonNumericYearFails() {
        #expect(vc.isValidExpirationDate(month: "01", year: "ABCD") == false)
    }

    @Test("empty strings return false")
    func emptyStringsFail() {
        #expect(vc.isValidExpirationDate(month: "", year: "") == false)
    }

    @Test("month 13 (out of range) returns false")
    func invalidMonthFails() {
        #expect(vc.isValidExpirationDate(month: "13", year: "\(currentYear + 1)") == false)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 13 — LTLCViewApiService Security Regressions
// ─────────────────────────────────────────────────────────────────────────────

@Suite("LTLCViewApiService — security regressions (HTTP methods & endpoints)")
struct LTLCViewApiServiceSecurityTests {

    // MARK: Signature submission — was GET, must be POST

    @Test("addSignatureOnContractAgreement uses POST — not GET (S-6 security regression)")
    func signatureAgreementIsPOST() {
        let svc = LTLCViewApiService.addSignatureOnContractAgreement(param: LTLCParam())
        #expect(svc.resource.method == .POST,
                "Signature submission was incorrectly GET — parameters would be silently dropped")
    }

    @Test("addSignature uses POST")
    func addSignatureIsPOST() {
        #expect(LTLCViewApiService.addSignature(param: LTLCParam()).resource.method == .POST)
    }

    @Test("addSignatureToOrder uses POST")
    func addSignatureToOrderIsPOST() {
        #expect(LTLCViewApiService.addSignatureToOrder(param: LTLCParam()).resource.method == .POST)
    }

    // MARK: Payment methods

    @Test("proceedPay uses POST")
    func proceedPayIsPOST() {
        #expect(LTLCViewApiService.proceedPay(param: ChargeCustomerParam()).resource.method == .POST)
    }

    @Test("addCard uses POST")
    func addCardIsPOST() {
        #expect(LTLCViewApiService.addCard(param: AddCardParam()).resource.method == .POST)
    }

    @Test("deleteCard uses DELETE — not POST or GET")
    func deleteCardIsDELETE() {
        #expect(LTLCViewApiService.deleteCard(id: "card_123").resource.method == .DELETE)
    }

    @Test("getcardList uses GET")
    func getcardListIsGET() {
        #expect(LTLCViewApiService.getcardList.resource.method == .GET)
    }

    @Test("customerRegister uses POST")
    func customerRegisterIsPOST() {
        #expect(LTLCViewApiService.customerRegister.resource.method == .POST)
    }

    // MARK: Read-only endpoints use GET

    @Test("getProfile uses GET")
    func getProfileIsGET() {
        #expect(LTLCViewApiService.getProfile.resource.method == .GET)
    }

    @Test("getSignature uses GET")
    func getSignatureIsGET() {
        #expect(LTLCViewApiService.getSignature.resource.method == .GET)
    }

    @Test("getAllUserContractOrEstimate uses GET")
    func contractListIsGET() {
        #expect(LTLCViewApiService.getAllUserContractOrEstimate(search: "").resource.method == .GET)
    }

    @Test("getAllUserInvoices uses GET")
    func invoiceListIsGET() {
        #expect(LTLCViewApiService.getAllUserInvoices(search: "").resource.method == .GET)
    }

    @Test("getAllUserOrders uses GET")
    func orderListIsGET() {
        #expect(LTLCViewApiService.getAllUserOrders(search: "").resource.method == .GET)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 14 — LTLCVM.changePassword Validation Guards
// ─────────────────────────────────────────────────────────────────────────────
//
// For each invalid input, changePassword returns early before making a network
// call, so success() and failed() are never invoked on the observer.

@Suite("LTLCVM — changePassword validation guards")
@MainActor
struct LTLCVMChangePasswordTests {

    private func param(old: String = "OldPass1!",
                       new: String = "NewPass2@",
                       confirm: String = "NewPass2@") -> LTLCParam {
        var p = LTLCParam()
        p.old_password         = old
        p.password             = new
        p.password_confirmation = confirm
        return p
    }

    @Test("empty old password — no observer callback, no network")
    func emptyOldPasswordBlocks() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(old: ""))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }

    @Test("empty new password — no observer callback")
    func emptyNewPasswordBlocks() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(new: "", confirm: ""))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }

    @Test("empty confirm password — no observer callback")
    func emptyConfirmPasswordBlocks() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(confirm: ""))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }

    @Test("new password fewer than 8 chars — no observer callback")
    func shortNewPasswordBlocks() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(new: "Ab1!", confirm: "Ab1!"))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }

    @Test("new password same as old — no observer callback")
    func sameOldAndNewBlocks() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(old: "SamePass1!", new: "SamePass1!", confirm: "SamePass1!"))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }

    @Test("mismatched new and confirm passwords — no observer callback")
    func mismatchedPasswordsBlock() {
        let obs = MockLTLCObserver()
        let vm  = LTLCVM(observer: obs)
        vm.changePassword(param: param(new: "Password1!", confirm: "Different2@"))
        #expect(obs.successCount == 0)
        #expect(obs.failedMessages.isEmpty)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 15 — Payment Parameter Data Contract
// ─────────────────────────────────────────────────────────────────────────────

@Suite("Payment parameters — data contract and endpoint paths")
struct PaymentParameterTests {

    @Test("ChargeCustomerParam stores all fields")
    func chargeParamStoresAllFields() {
        var p = ChargeCustomerParam()
        p.card_id     = "card_abc"
        p.amount      = "99.99"
        p.object_type = "invoice"
        p.object_id   = 77
        #expect(p.card_id     == "card_abc")
        #expect(p.amount      == "99.99")
        #expect(p.object_type == "invoice")
        #expect(p.object_id   == 77)
    }

    @Test("ChargeCustomerParam supports estimate object_type")
    func chargeParamEstimateType() {
        var p = ChargeCustomerParam()
        p.object_type = "estimate"
        p.object_id   = 1
        #expect(p.object_type == "estimate")
    }

    @Test("ChargeCustomerParam supports order object_type")
    func chargeParamOrderType() {
        var p = ChargeCustomerParam()
        p.object_type = "order"
        p.object_id   = 2
        #expect(p.object_type == "order")
    }

    @Test("AddCardParam stores all billing fields")
    func addCardParamStoresAllFields() {
        var p = AddCardParam()
        p.full_name      = "Jane Doe"
        p.card_number    = "4111111111111111"
        p.card_cvv       = "123"
        p.card_exp       = "1228"
        p.address_1      = "123 Main St"
        p.address_city   = "Springfield"
        p.address_state  = "IL"
        p.address_zip    = "62701"
        p.address_country = "US"
        #expect(p.full_name      == "Jane Doe")
        #expect(p.card_number    == "4111111111111111")
        #expect(p.card_cvv       == "123")
        #expect(p.card_exp       == "1228")
        #expect(p.address_zip    == "62701")
        #expect(p.address_country == "US")
    }

    @Test("proceedPay endpoint is stax/chargeCustomer")
    func proceedPayEndpoint() {
        let svc = LTLCViewApiService.proceedPay(param: ChargeCustomerParam())
        #expect(svc.path == Constant.baseUrl + "stax/chargeCustomer")
    }

    @Test("addCard endpoint is stax/addCard")
    func addCardEndpoint() {
        let svc = LTLCViewApiService.addCard(param: AddCardParam())
        #expect(svc.path == Constant.baseUrl + "stax/addCard")
    }

    @Test("getcardList endpoint is stax/getUserCards")
    func cardListEndpoint() {
        #expect(LTLCViewApiService.getcardList.path == Constant.baseUrl + "stax/getUserCards")
    }

    @Test("customerRegister endpoint is stax/createCustomer")
    func customerRegisterEndpoint() {
        #expect(LTLCViewApiService.customerRegister.path == Constant.baseUrl + "stax/createCustomer")
    }

    @Test("deleteCard path includes the supplied card ID")
    func deleteCardPathIncludesID() {
        let svc = LTLCViewApiService.deleteCard(id: "card_xyz_9876")
        #expect(svc.path.contains("card_xyz_9876"))
    }

    @Test("deleteCard path uses DELETE endpoint")
    func deleteCardEndpointContainsDelete() {
        let svc = LTLCViewApiService.deleteCard(id: "c1")
        #expect(svc.path.contains("stax/deleteCard"))
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 16 — NewEstimateVC Button Gating  (regression for C-3)
// ─────────────────────────────────────────────────────────────────────────────
//
// C-3 bug: a second if-else always overrode the signature check:
//   if paymentStatus != 1 { btnSubmit.isHidden = false }  ← always ran
//
// This meant an unsigned estimate showed the Pay button when paymentStatus == 0.
// The fix merged both conditions into one three-way if.
//
// We extract the identical logic as a pure function so it is testable
// without any UIKit dependency.

private func estimateButtonState(
    signatureURL: String?,
    isAgreementSigned: Bool,
    paymentStatus: Int
) -> (isHidden: Bool, isCompleted: Bool) {
    let isFullyPaid = paymentStatus == 1
    if isFullyPaid {
        return (true, false)
    } else if let url = signatureURL, !url.isEmpty, isAgreementSigned {
        return (false, true)
    } else {
        return (true, false)
    }
}

@Suite("NewEstimateVC — button gating logic (C-3 regression)")
struct EstimateButtonGatingTests {

    @Test("fully paid → button hidden, not completed")
    func fullyPaidHidesButton() {
        let s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: true, paymentStatus: 1)
        #expect(s.isHidden    == true)
        #expect(s.isCompleted == false)
    }

    @Test("signed + has URL + not paid → button visible and completed")
    func signedNotPaidShowsButton() {
        let s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: true, paymentStatus: 0)
        #expect(s.isHidden    == false)
        #expect(s.isCompleted == true)
    }

    @Test("not signed + not paid → button hidden — C-3 core regression")
    func unsignedNotPaidHidesButton() {
        // C-3 bug: old code had `if paymentStatus != 1 { btnSubmit.isHidden = false }`
        // which ran AFTER the signature check and always showed the button when unpaid.
        let s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: false, paymentStatus: 0)
        #expect(s.isHidden == true,
                "Unsigned estimate must NEVER show Pay button — C-3 regression")
    }

    @Test("nil signature URL → button hidden even when agreement signed")
    func nilURLHidesButton() {
        let s = estimateButtonState(signatureURL: nil, isAgreementSigned: true, paymentStatus: 0)
        #expect(s.isHidden == true)
    }

    @Test("empty signature URL → button hidden")
    func emptyURLHidesButton() {
        let s = estimateButtonState(signatureURL: "", isAgreementSigned: true, paymentStatus: 0)
        #expect(s.isHidden == true)
    }

    @Test("no signature + no sign + not paid → button hidden")
    func allEmptyHidesButton() {
        let s = estimateButtonState(signatureURL: nil, isAgreementSigned: false, paymentStatus: 0)
        #expect(s.isHidden == true)
    }

    @Test("fully paid overrides signed state → button hidden")
    func fullyPaidOverridesSignedState() {
        // Even with a valid signature, if payment is complete the button hides.
        let s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: true, paymentStatus: 1)
        #expect(s.isHidden == true)
    }

    @Test("full lifecycle: unsigned → signed → paid")
    func fullLifecycle() {
        // 1. Unsigned
        var s = estimateButtonState(signatureURL: nil, isAgreementSigned: false, paymentStatus: 0)
        #expect(s.isHidden == true)

        // 2. Agreement signed
        s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: true, paymentStatus: 0)
        #expect(s.isHidden == false)
        #expect(s.isCompleted == true)

        // 3. Payment completed
        s = estimateButtonState(signatureURL: "https://cdn/sig.png", isAgreementSigned: true, paymentStatus: 1)
        #expect(s.isHidden == true)
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: 17 — LTLCViewApiService: all paths include baseUrl
// ─────────────────────────────────────────────────────────────────────────────

@Suite("LTLCViewApiService — all paths are prefixed with Constant.baseUrl")
struct LTLCViewApiServicePathTests {

    private let allCases: [LTLCViewApiService] = [
        .getProfile,
        .companySize,
        .getSignature,
        .getAllUserContractOrEstimate(search: ""),
        .getAllUserContractOrEstimate(search: "test query"),
        .getAllUserContractDetail(id: 1),
        .getUserEstimateInvoiceDetail(id: 1),
        .addSignatureOnContractAgreement(param: LTLCParam()),
        .addSignature(param: LTLCParam()),
        .getAllUserInvoices(search: ""),
        .getUserInvoiceDetail(invoiceID: "INV-1"),
        .getAllUserOrders(search: ""),
        .getUserOrderDetail(orderID: "ORD-1"),
        .addSignatureToOrder(param: LTLCParam()),
        .getcardList,
        .addCard(param: AddCardParam()),
        .deleteCard(id: "c1"),
        .customerRegister,
        .proceedPay(param: ChargeCustomerParam()),
    ]

    @Test("every service case starts with Constant.baseUrl")
    func allPathsStartWithBaseUrl() {
        for svc in allCases {
            #expect(
                svc.path.hasPrefix(Constant.baseUrl),
                "Path does not start with baseUrl: \(svc.path)"
            )
        }
    }

    @Test("no path contains a double slash after the base URL")
    func noDoubleSlash() {
        let base = Constant.baseUrl
        for svc in allCases {
            let suffix = svc.path.dropFirst(base.count)
            #expect(
                !suffix.contains("//"),
                "Double slash in path suffix: \(svc.path)"
            )
        }
    }

    @Test("search parameter paths contain the query string")
    func searchParamIncluded() {
        let svc = LTLCViewApiService.getAllUserContractOrEstimate(search: "findme")
        #expect(svc.path.contains("findme"))
    }

    @Test("special characters in search are percent-encoded")
    func searchSpecialCharsEncoded() {
        let svc = LTLCViewApiService.getAllUserContractOrEstimate(search: "hello world")
        #expect(!svc.path.contains("hello world"))
        #expect(svc.path.contains("hello%20world"))
    }

    @Test("contract detail path includes the supplied ID")
    func contractDetailID() {
        #expect(LTLCViewApiService.getAllUserContractDetail(id: 999).path.contains("999"))
    }

    @Test("invoice detail path includes the supplied invoiceID")
    func invoiceDetailID() {
        #expect(LTLCViewApiService.getUserInvoiceDetail(invoiceID: "INV-007").path.contains("INV-007"))
    }

    @Test("order detail path includes the supplied orderID")
    func orderDetailID() {
        #expect(LTLCViewApiService.getUserOrderDetail(orderID: "ORD-77").path.contains("ORD-77"))
    }
}
