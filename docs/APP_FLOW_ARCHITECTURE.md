# ContractWriterUser — App Flow & Architecture Document

**Scope:** `ContractWriterUser` (iOS, Swift/MVVM) — the **client-facing** app. It lists, views, e-signs, and pays Estimates/Contracts/Invoices/Orders that are created and managed by an admin/organizer on a separate system. This document is grounded in the actual code on branch `dev_qaissues` (file:line references throughout) rather than an idealized spec, so it doubles as a gap analysis against the target feature set (Auth, Contract/Estimate, Invoice, Change Order).

**Legend:**
- 🟢 **As-Built** — confirmed present in code, described exactly as implemented.
- 🟡 **Partial** — a related mechanism exists but doesn't fully satisfy the target capability.
- 🔴 **Gap** — target capability has no implementation in this repo (client-side, and no evidence of it server-side either).

---

## 1. Auth & Onboarding Module

### 1.1 Module Overview & Primary Goals
Authenticate a client user via email/password or social login (Apple/Google), verify phone number by Firebase OTP during signup, persist a single bearer token in the Keychain, and gate the app shell (`HomeVC` vs `LoginVC`) on token presence.

| Capability | Status |
|---|---|
| Email/password login & signup | 🟢 |
| Social auth (Apple, Google) | 🟢 |
| True 2FA (login-time second factor) | 🔴 — phone OTP exists but is a **signup-time phone-verification step**, not a login-time 2FA challenge |
| Token refresh mechanism | 🔴 — one `auth_token`, no refresh token, no silent-refresh interceptor |
| Role-based access control (Admin/Contractor/Client) | 🔴 — a `RoleType` string (`organization` / `client`) is sent to the API but nothing in the client enforces permissions on it |
| Password reset | 🟢 |

### 1.2 Detailed Step-by-Step User Flow (Primary Happy Path)

**A. Email/Password Signup**
1. User opens `SignUpVC`, enters name/email/phone/password.
2. On tapping Sign Up, `SignUpVC.actionSignup(_:)` first **pre-validates** the email/phone via a new call, `AuthVM.checkEmailOrPhoneNumber(param:sendButton:)` → POST `checkPhoneNumber` (`SignUpVC.swift:100-136`, `AuthVM.swift:86-108`, `AuthViewApiService.checkPhoneNumberAndEmail`, `AuthApiService.swift:24`) — the param carries `is_signup: "1"` plus any pending `apple_token`/`google_token` from a social-signup handoff. This step did not exist before; previously the app went straight to Firebase Phone Auth.
3. Only on success (`SignUpVC.success()`, `SignUpVC.swift:145-161`) is Firebase Phone Auth triggered: `AuthManager.startAuth(phoneNumber:)` (`AuthManager.swift:21-41`) → SMS sent → `VerificationCodeVC` pushed.
4. User is routed to `VerificationCodeVC` (6-digit input, 30s resend timer `remainingSeconds = 30`, `VerificationCodeVC.swift:44-93`).
5. `AuthManager.verifyCode(smsCode:)` (`AuthManager.swift:43-64`) confirms the Firebase credential.
6. On success, `VerificationCodeVC` calls `authVM?.signup(...)` to finalize registration server-side (`VerificationCodeVC.swift:126-152`, `.signup` case defined at `AuthApiService.swift:14`).
7. Server returns `AuthData` containing `auth_token`; `AuthVM.signup` persists it via `DataManager.token` to Keychain (`AuthVM.swift:69`, `DataManager.swift:174-183`, key `com.ltlc.access_token`, `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) **before** calling `observer?.success()`.
8. Despite the token already being persisted, `VerificationCodeVC.success()` (`AuthProtocol`, `VerificationCodeVC.swift:219-229`) does **not** route into `HomeVC` — it explicitly rebuilds the root view controller as `LoginVC`. The user lands back on the login screen and must log in again (or relaunch the app) before `SceneDelegate.setInitialVC()` (`SceneDelegate.swift:23-38`) sees the stored token and routes to `HomeVC`. This is pre-existing behavior (unchanged by the recent commits) but contradicts the "auto-enter Home after signup" assumption a token-gate model would suggest.

**B. Social Login (Apple / Google)**
1. `LoginVC` presents Sign in with Apple / Google buttons.
2. **Apple**: `ASAuthorizationAppleIDProvider` delegate (`LoginVC.swift:167-181`) builds `AuthParam(access_token: identityToken, apple_token: appleId, role: RoleType.User)` → `.appleLogin`.
3. **Google**: `GIDSignIn` flow (`LoginVC.swift:117-152`) builds `AuthParam(google_token: idToken, access_token:, role:)` → `.googleLogin`.
4. If `registerData?.is_signup == true`, the user is redirected into `SignUpVC` to complete profile (`LoginVC.swift:199-219`) — social login does not silently create a fully-onboarded account.
5. Otherwise, token is persisted and user lands on `HomeVC`.

**C. Password Reset**
1. `ForgotPasswordVC` validates the email field (`ForgotPasswordVC.swift:39-42`).
2. `AuthVM.forgot` sends `AuthParam(role:, email:)` to `.forgetPassword` (`AuthVM.swift:112-137`).
3. On success, user is popped back to `LoginVC` (reset link/flow completion happens outside the app, e.g. email).

**D. In-App Password Change**
1. Authenticated user opens `ChangePassowordVC.swift`.
2. Submits `old_password` / `password` / `password_confirmation` via `AuthParam` → `.changePassword`.
3. The "Change Password" row on `ProfileVC` is now conditionally hidden: if the profile has a non-empty `google_token` or `apple_token`, `changePassword` (a `UIView` container) is hidden, since a social-only account has no local password to change (`ProfileVC.swift:101-105`).

### 1.3 State Diagram / Status Transitions

```
[Unauthenticated] --signup/login success--> [Token in Keychain] --token present at launch--> [HomeVC]
[Token in Keychain] --401, top VC resolvable (the normal case)--> [Alert banner shown, token NOT cleared, no navigation] --> [stuck: every further request 401s again]
[Token in Keychain] --401, no key-window/topVC resolvable (edge case)--> [DataManager.clearUserSession()] --> [LoginVC]
[Unauthenticated] --forgetPassword success--> [Unauthenticated, awaiting external reset] --> [LoginVC]
[Signup] --email/phone pre-check (checkPhoneNumber) success--> [Firebase OTP sent] --correct code--> [Firebase credential confirmed] --> [signup finalized, token persisted] --> [VerificationCodeVC forces navigation to LoginVC, not HomeVC]
[Signup] --phone entered--> [OTP Sent] --wrong/expired code--> [OTP Sent] (re-enter; "Invalid otp. Please check and try again")
```

There is no `AuthStatus` enum in code — session state is derived implicitly from whether `DataManager.token` is non-empty. Also note a fresh-install safeguard: `AppDelegate.clearKeychainOnFreshInstall()` (`AppDelegate.swift:35-48`) wipes any leftover Keychain token/credentials on the very first launch after install (iOS Keychain otherwise survives app deletion), gated by a `UserDefaults` sentinel flag.

### 1.4 Key Data Inputs & Triggers

| Trigger | System Action |
|---|---|
| App cold launch | `SceneDelegate.setInitialVC()` checks `DataManager.token`; routes to `HomeVC` or `LoginVC` |
| App cold launch, first run after install | `AppDelegate.clearKeychainOnFreshInstall()` (`AppDelegate.swift:35-48`) runs before `setInitialVC()`, deleting any Keychain-persisted token/credentials left over from a previous install |
| Any API response with HTTP 401 | `handle401(data:)` (`NetworkAdapter.swift:205-224`, duplicated in `AFWrapperClass.swift:370-403` for the multipart/`requestPOSTURL` path) decodes the server message and shows it as a banner via `NotificationAlert`. It only calls `DataManager.clearUserSession()` + resets root VC to `LoginVC` in the fallback branch where no key-window top view controller can be resolved — in the normal foreground case it does **neither**, so the session is left logged-in-looking with a dead token. This replaced a prior implementation that unconditionally cleared the session and redirected on every 401. |
| `.login`/`.appleLogin`/`.googleLogin` success (`data.status == 200`) | Persist `auth_token`; route to `HomeVC` |
| `.signup` success (`data.status == 200`, after OTP) | Persist `auth_token`, but `VerificationCodeVC.success()` routes to `LoginVC`, not `HomeVC` (§1.2.A step 8) |
| "Remember Me" toggle on login | Email/password cached in Keychain (`LoginVC.swift:104-111`, `DataManager.isRememberMe`) |
| Every outgoing request | `Authorization: Bearer \(DataManager.token ?? "")` header attached (`NetworkAdapter.swift:39-41, 84-86, 139`) |

### 1.5 Edge Cases & Exception Handling

| Edge Case | Current Behavior | Risk |
|---|---|---|
| Access token expires mid-session | No refresh attempt; next request 401s. As of the current `handle401` implementation this **no longer force-logs-out** in the common (foreground, resolvable top VC) case — it only shows an alert banner and leaves the stale token in place, so every subsequent request keeps silently 401-ing until the user manually logs out or force-quits/relaunches. A hard clear+redirect to `LoginVC` only happens in the edge case where no top view controller can be resolved. | 🔴 High — regressed from "loses in-progress state on hard logout" to "silently stuck in a broken authenticated-looking state with no forced recovery path" |
| OTP code wrong/expired | Static error message shown, resend available after 30s | Low |
| Social login for a brand-new user | Silently redirected into `SignUpVC` to complete profile (`is_signup == true`) — no explicit "account not found" messaging path documented beyond this redirect | Low-Medium |
| Concurrent login on two devices | No client-side session-invalidation or device-list logic found; single token model implies backend likely just overwrites/accepts most-recent token or allows concurrent tokens — **unverified**, server behavior unknown from this repo | Medium — undocumented |
| Network failure during signup/OTP | Not explicitly traced in this pass; standard `LTLCResource`/`NetworkAdapter` error surfacing applies | — |
| Role mismatch (e.g. Organizer account opening the client app) | `RoleType.Organizer` is set on one signup path (`SignUpVC.swift:108`) but no gating logic prevents an organizer-role account from using client-only screens | 🔴 Gap — no enforcement |

### 1.6 Inter-Module Data Updates
- Successful auth is the hard gate for every other module: `Authorization: Bearer <token>` is required on all Contract/Estimate/Invoice/Order calls.
- `role` value is passed to the backend on every auth call but is **not** used client-side to alter navigation, so RBAC (if any) is entirely server-enforced and invisible to this document.
- Logout (`.logout` POST) and account deletion (`.deleteAccount` DELETE) both terminate the session; no cascading local-cache invalidation logic beyond `DataManager.clearUserSession()` was found.

---

## 2. Contract & Estimate Module

### 2.1 Module Overview & Primary Goals
Let a client view Estimates/Contracts issued to them, drill into line-item detail, review multi-section agreement terms, capture a hand-drawn e-signature per section, and pay. **There is no in-app estimate authoring, and no explicit "convert Estimate → Contract" action** — both are fetched through one combined endpoint and distinguished by an `estimate_type` field set by the backend.

| Capability | Status |
|---|---|
| Estimate creation | 🔴 — org/admin-side only, not in this app |
| Line-item / tax / discount display | 🟢 (display + totals only, not editable client-side) |
| Client review | 🟢 |
| Explicit Approve/Reject action | 🔴 — no approve/reject button; "acceptance" is implied by completing signature + payment |
| Digital signature | 🟢 — custom finger-drawn capture (`YPDrawSignatureView`), not a licensed e-sign SDK |
| Estimate → Contract conversion | 🔴 — no explicit transition; type is fixed by backend field |

### 2.2 Detailed Step-by-Step User Flow (Primary Happy Path)
1. `ContractEstimateVC` calls `getAllUserContractOrEstimateAPI(search:, showLoader:)` (GET; a `showLoader` flag was added so search-as-you-type re-fetches skip the spinner, `ContractEstimateVC.swift:40`) and lists items via `ContractTVC` cells, colored by `payment_status` (`ContractTVC.swift:48-59, 84-94`).
2. User taps an item → `getAllUserContractDetail(id:)` loads full detail (`LTLCModel.swift:47-85`): rooms/line items (`rooms`, `room_items`), pricing (`rooms_total`, `discount`, `discount_amount`, `coupon_code`, `sales_tax_included`, `tax_amount`, `grand_total`), and agreement text (`Agreement`: `payment_terms`, `sale_terms`, `preliminary_notice`, `fairness_agreement`, `next_step`).
3. `NewEstimateVC` derives UI state from booleans: `agreement_signed`, `authorized_signed`, `isAgreementSigned`, `isFullyPaid = (payment_status == 1)` (`NewEstimateVC.swift:118-142`) — driving whether the primary button reads **"Submit" → "Mark as Paid" → "Paid."**
4. User opens `PaymentTermsVC`, which iterates `TermsType` sections — `.payment`, `.saleTerms`, `.preliminaryNotice`, `.fairness`, `.nextStep` (`PaymentTermsVC.swift:15-21`) — presenting each section's text for review.
5. For each unsigned section, user draws a signature in `YPDrawSignatureView`; `getCroppedSignature()` → PNG (`PaymentTermsVC.swift:125-131`) is uploaded via multipart form to `addSignatureOnContractAgreement` (`LTLCViewVM.swift:125-144`). A local flag `signatureBool = "Signed"` short-circuits re-prompting once complete.
6. Once agreement sections are signed, user proceeds to payment. As of the latest commit ("Remove the Pay option as it can be dealt with at a later stage") the button reads **"Mark as Paid"** (not "Pay") and tapping it no longer pushes a card-selection screen — it builds `ChargeCustomerParam(amount:, object_type: "estimate", object_id:)` **with no `card_id`** and calls `proceedPay`/`proceedDelePay` directly → POST `stax/chargeCustomer` (`ContractEstimateVC.swift:117-123`, `NewEstimateVC.swift:248-257`, `InvoiceDetailPopUpVC.swift:113-119` for the popup's per-invoice pay button). The previously-documented flow of pushing `PaymentMethodVC` to pick/add a saved card is now commented-out dead code at every call site (see §3.2 for detail — this is a cross-module change, not just Contract/Estimate).
7. Successful charge updates `payment_status`; list/detail re-fetch reflects "Paid," and `NewEstimateVC` hides the button entirely once paid (`NewEstimateVC.swift:131-132`).

### 2.3 State Diagram / Status Transitions
No lifecycle enum exists in code; the following is the **observed** state machine reconstructed from the boolean/int flags actually branched on:

```
[Issued by backend] (estimate_type distinguishes Estimate vs Contract)
        |
        v
[Unsigned] --all TermsType sections signed (agreement_signed / authorized_signed = true)--> [Signed, Unpaid]
        |
        v (isFullyPaid = payment_status == 1)
[Signed, Unpaid] --proceedPay success--> [Paid]

Button label reflects state: "Submit" (unsigned) -> "Mark as Paid" (signed, unpaid) -> "Paid" (terminal)
```

**Gap:** there is no `Pending Approval`, `Approved`, or `Rejected` status distinct from the sign/pay flags — client acceptance is implicit in signing, and there is no rejection action anywhere in this module.

### 2.4 Key Data Inputs & Triggers

| Trigger | System Action |
|---|---|
| List screen appears | `getAllUserContractOrEstimateAPI(search:, showLoader: true)` |
| Row tapped | `getAllUserContractDetail(id:)` |
| Signature pad "Done" per `TermsType` section | POST `addSignatureOnContractAgreement` (multipart PNG) |
| "Mark as Paid" tapped | `ChargeCustomerParam(card_id: nil, object_type:"estimate", object_id:)` → POST `stax/chargeCustomer` directly, no card-selection screen (§2.2 step 6) |
| Contact/project detail edited | `AddContactDetails.swift` flow (detail-only edit, not line items) |

### 2.5 Edge Cases & Exception Handling

| Edge Case | Current Behavior | Risk |
|---|---|---|
| User signs some `TermsType` sections but backgrounds the app | `signatureBool`/`agreement_signed` flags are presumably server-persisted per section (uploaded individually), so partial signing should survive — but there's no client-side "resume where you left off" UX beyond re-reading the booleans on next load | Low-Medium |
| Payment declines at `stax/chargeCustomer` | Not traced in this pass; handled generically by `NetworkAdapter`/error surface, no estimate-specific retry/backoff logic found | Medium — worth explicit verification |
| Concurrent edits (admin updates estimate while client is mid-review) | No versioning/`updated_at` conflict check found; client always reads latest on next fetch, so a signature captured against a stale total is a real risk | 🔴 High — no optimistic-lock or "terms changed, please re-sign" guard |
| Expired session mid-signature | Falls back to Auth Module's 401 behavior (§1.5) — an alert banner is shown but, in the common case, the session is **not** cleared and the user is **not** navigated away, so the in-progress screen is left stuck rather than actively losing state to a forced logout | 🔴 High — different failure mode than previously documented, still unresolved |
| Estimate vs Contract disambiguation failure | Both are fetched by the same endpoint and typed only by `estimate_type`; any backend inconsistency here has no client-side validation/fallback | Medium |

### 2.6 Inter-Module Data Updates
- On `proceedPay` success for an estimate/contract, `payment_status` flips, which the **Invoice module** reads when listing invoices tied to that `contract_id`/`estimate_and_contract_id`.
- Signature completion (`agreement_signed`/`authorized_signed`) is a precondition the UI enforces before allowing payment — but this is a **client-side UI gate only**; no evidence the server independently blocks payment absent signatures.
- No Change Order linkage exists from this module (see §4) — contract totals shown here are not recalculated by any client-visible Change Order/Order flow.

---

## 3. Invoice Module

### 3.1 Module Overview & Primary Goals
List invoices generated against a Contract/Estimate, show per-invoice amounts and pay status, and charge the client through the Stax payment gateway. (As of the current build there is no client-side saved-card selection in this flow — see the Payment gateway integration row below and §3.2.)

| Capability | Status |
|---|---|
| Invoice listing / detail | 🟢 |
| Status tracking (Draft/Sent/Paid/Overdue) | 🟡 — only two observed states: **pending** / **paid**; no Draft, Sent, Overdue, or Partially Paid |
| Milestones, due dates, late fees | 🔴 — no such fields anywhere in the invoice models |
| Payment gateway integration | 🟡 — Stax (formerly Fattmerchant) endpoint is still called server-mediated, no client SDK, **but** the card-selection/add-card screen (`PaymentMethodVC`) that used to precede the charge is now unreachable dead code (see §3.2) — every "Pay" tap fires `stax/chargeCustomer` with no `card_id` at all |
| Receipt / PDF generation | 🔴 — client only detects pre-existing `.pdf` attachments in a `files` array; nothing is generated in-app |
| Push/email triggers on status change | 🔴 — `AppDelegate` has generic APNs registration only, no invoice-specific payload handling |

### 3.2 Detailed Step-by-Step User Flow (Primary Happy Path)
1. `InvoicesVC` (or `InvoiceDetailPopUpVC` from the Contract/Estimate detail screen) calls `getAllUserInvoices(search:)` / `getUserEstimateInvoiceDetail(id:)`.
2. Each row (`InvoicesTVCell`) shows `serialNumberLbl`, `totalAmountLbl`, `statusLbl`, and a `payBtn` gated by `is_pay_button` (`InvoiceDetailPopUpVC.swift:99-107`).
3. **Changed as of the "Remove the Pay option" commit:** tapping an unpaid invoice's pay button no longer routes into a card-selection screen. `PaymentMethodVC` (saved-card list via `getcardList` → GET `stax/getUserCards`, and `addCard` → POST `stax/addCard`) still exists as a file but every call site that used to push it (`InvoicesVC.swift:137`, `InvoicesAnswerVC.swift:95`, `InvoiceDetailPopUpVC` delegate) now has that navigation commented out — it is unreachable dead code.
4. Instead, the pay button builds `ChargeCustomerParam(amount:, object_type:"invoice", object_id:)` **with `card_id` left `nil`** and calls `proceedPay`/`proceedDelePay` directly → POST `stax/chargeCustomer` (`InvoicesVC.swift:127-143`, `InvoicesAnswerVC.swift:94-106`, `InvoiceDetailPopUpVC.swift:113-119`). There is no client-side card selection step at all in the current build.
5. On success, `payment_status` for that invoice flips to `"paid"` (string) / `1` (int, detail model) and the row re-renders green (`ContractTVC.swift:48-59`).
6. Card management (`getcardList`, `addCard`, `deleteCard` DELETE `stax/deleteCard/{id}`) is still implemented in `PaymentMethodVC.swift`, but with no live navigation path into that screen from Invoices/Orders/Estimates, a user currently has **no way to add, view, or delete a saved card from this app**.

### 3.3 State Diagram / Status Transitions

```
[pending] --proceedPay success (stax/chargeCustomer)--> [paid]
```

That is the entire client-observable state machine — confirmed by exhaustive search of the invoice models (`Invoices`, `InVoiceDetailData`, `InvoiceListData`, `InvoiceDetailData` in `LTLCModel.swift:144-226`). No `overdue`, `sent`, `draft`, or `partially_paid` case is read or displayed anywhere in this app.

### 3.4 Key Data Inputs & Triggers

| Trigger | System Action |
|---|---|
| Invoices list appears | `getAllUserInvoices(search:)` |
| Contract/Estimate detail → "Invoices" | `getUserEstimateInvoiceDetail(id:)` |
| Row tapped | `getUserInvoiceDetail(invoiceID:)` |
| "Pay" tapped | `proceedPay(ChargeCustomerParam(card_id: nil, ...))` → `stax/chargeCustomer` directly — no card-selection step (see §3.2) |
| "Add Card" | `addCard` → `stax/addCard` — implemented in `PaymentMethodVC` but **no UI path currently navigates there** |
| Card row swipe/delete | `deleteCard` → `stax/deleteCard/{id}` — same: code exists, screen is unreachable |

### 3.5 Edge Cases & Exception Handling

| Edge Case | Current Behavior | Risk |
|---|---|---|
| Payment declined by Stax | No invoice-specific decline-message handling found; falls through to generic error surfacing | 🔴 Needs explicit verification — a silent/generic decline message on a real charge attempt is a poor client experience |
| Invoice becomes overdue | No concept of "overdue" exists client-side at all — a client would have no in-app signal that a payment is late | 🔴 High — directly contradicts the target spec (Draft/Sent/Paid/Overdue) |
| Partial/milestone payment | Not supported — `amount`/`total_amount` are single scalar fields, no partial-payment or balance-remaining field | 🔴 High gap vs. target spec |
| Duplicate payment (double-tap Pay) | No debounce/idempotency-key logic observed in the traced pay call | Medium — recommend verifying server-side idempotency on `stax/chargeCustomer` |
| Charging with no `card_id` | Every `proceedPay` call site in the current build sends `ChargeCustomerParam` without ever populating `card_id` (the card-selection screen is unreachable, §3.2) | 🔴 High — unverified whether `stax/chargeCustomer` has a server-side default/on-file card fallback; if not, this is effectively the "Pay option removed... to be dealt with later" placeholder described in the commit message, and real payments cannot currently be collected end-to-end from this app |
| Network failure mid-charge | Ambiguous outcome (charged vs. not) not specifically reconciled client-side beyond a standard error/retry surface | Medium-High for a payment flow specifically |
| Receipt access | Only pre-attached `files` (PDF icon detection) — if the backend doesn't generate/attach a receipt, the client has no fallback | 🔴 Gap |

### 3.6 Inter-Module Data Updates
- An invoice is always scoped to a parent Contract/Estimate via `contract_id` — Invoice data is read, never independently created, from this app.
- Payment success updates only the single invoice's `payment_status`; there is **no visible balance-remaining recomputation** at the contract level, because no balance field exists in the model at all (see §3.5).
- The "Orders" screen (see §4) shares this exact payment mechanism (`object_type: "order"` instead of `"invoice"`), so architecturally Invoices and Orders/Change-Orders are the same payment primitive with a different `object_type` tag.
- `PaymentMethodVC` (card list/add-card/delete-card) is now an orphaned screen — its view model and API calls are intact, but no other module constructs or pushes it anymore, so it is effectively dead code as of the current build.

---

## 4. Change Order Module

### 4.1 Module Overview & Primary Goals
**Target:** create a Change Order against an active Contract, adjust cost/timeline/scope, run it through its own approve/reject loop, and propagate the delta into the parent Contract total and outstanding Invoice balance.

**As-built:** 🔴 **This module does not exist as a functioning feature.**

| File | State |
|---|---|
| `AfterAuth/View/InvoicesModule/ChangeOrder/ChangeOrderVC.swift` | 17-line empty `UIViewController` stub |
| `AfterAuth/View/PaymentFlow/ChangeOrder/ChangeOrderPaymntVC.swift` | 23-line stub, only a back button |
| `HomeVC.swift:19` | `menuLabels = ["Contract & Estimate", "Invoices", "Change Orders"]` — the tab exists in the IA, but tapping it does not lead to the stub above; it leads to the "Orders" flow described next |

### 4.2 The Actual Working Analog: "Orders"
What the "Change Orders" tab actually opens is a generically-named **Order** record that reuses the Invoice sign+pay primitive:

1. `OrdersVC` lists orders via `getAllUserOrders(search:)` — cell shows `payment_status` (pending/paid), `order_id`, `total_amount` (`OrdersTVC.swift`).
2. Tapping a row opens `InvoicesAnswerVC` — the **same detail screen used for invoices**, disambiguated by an `InvoiceSource` enum (`.invoice(id:)` vs `.order(id:)`, `InvoicesAnswerVC.swift:10-13`); when `.order`, the screen title is hardcoded to **"Change Orders"** (line 74).
3. Detail load: `getUserOrderDetail(orderID:)`.
4. If unsigned, the same signature capture pattern applies via `addSignatureToOrder(param:)` → POST `addSignatureToOrder`.
5. Payment: same `proceedPay`/`ChargeCustomerParam`, with `object_type: "order"` (confirmed in `ContractWriterUserTests/BusinessLogicTests.swift:531-536`). As with Invoices and Estimates (§2.2, §3.2), this now fires directly with no `card_id` and no card-selection screen — the previous `PaymentMethodVC(paymentType: "order")` push is commented-out dead code in both `OrdersVC.swift:128` and `InvoicesAnswerVC.swift:95` (`.order` case).
6. Data model is the **same struct family** as invoices (`InvoiceListData`/`InvoiceDetailData`, `LTLCModel.swift:184-226`) with `order_id`, `contract_id`, `estimate_and_contract_id` linking it to a parent contract.

### 4.3 State Diagram / Status Transitions
Identical to the Invoice module's two-state machine — there is no separate approve/reject loop:

```
[pending] --sign (if required) + proceedPay(object_type:"order")--> [paid]
```

No `Approved` / `Rejected` / `Pending Approval` states exist for Orders. It is a payable document, not a negotiable change proposal.

### 4.4 Key Data Inputs & Triggers

| Trigger | System Action |
|---|---|
| "Change Orders" tab tapped | `getAllUserOrders(search:)` |
| Order row tapped | `getUserOrderDetail(orderID:)` (via shared `InvoicesAnswerVC`) |
| Signature captured (if required) | `addSignatureToOrder` |
| "Pay" tapped | `proceedPay(ChargeCustomerParam(card_id: nil, object_type: "order", ...))` → `stax/chargeCustomer` directly, no card-selection step |

### 4.5 Edge Cases & Exception Handling
Because this is not a real Change Order workflow, the target edge cases (declined change order, timeline conflict, concurrent scope edits, cost-delta recalculation failure) have **no client-side handling to evaluate** — there is nothing to reject, negotiate, or version. The only edge cases that apply are the generic ones inherited from the Invoice payment/signature flow (§3.5, §2.5).

### 4.6 Inter-Module Data Updates
- An Order links to a parent Contract via `contract_id` / `estimate_and_contract_id`, but **no client-side code recomputes the parent Contract's `grand_total` or any Invoice's outstanding balance from an Order.** If this happens at all, it is entirely server-side and invisible to this repo — there is no evidence either way from the client code alone.
- **Architecturally significant gap:** the target requirement ("When a Change Order is approved, update the contract total from $X to $Y and regenerate the pending invoice balance") has no supporting mechanism client-side: there is no "approve" action, no delta field, and no contract-total field that reacts to anything other than a full re-fetch of `getAllUserContractDetail`.

---

## 5. Cross-Module Dependencies & General Flow

### 5.1 End-to-End Data Flow

```
Auth (token in Keychain)
   │  Authorization: Bearer <token> on every call
   ▼
Contract & Estimate (getAllUserContractOrEstimate)
   │  estimate_type distinguishes Estimate vs Contract (no explicit conversion step)
   │  sign (per TermsType section) → pay (object_type:"estimate") → payment_status flips
   ▼
Invoice (getUserEstimateInvoiceDetail, scoped by contract_id)
   │  pay (object_type:"invoice") → payment_status flips (pending → paid only)
   ▼
"Change Order" / Order (getAllUserOrders, scoped by contract_id)
        sign (optional) → pay (object_type:"order") → payment_status flips
```

Every downstream module (Invoice, Order) is read-scoped to a parent Contract/Estimate via `contract_id`/`estimate_and_contract_id`, but **none of them write back a recomputed total to the parent** on the client side — each screen independently re-fetches its own detail endpoint rather than participating in a shared, reactive total.

Every `pay (object_type: ...)` step above now sends `card_id: nil` — the card-selection screen has been removed from all three call sites as of the "Remove the Pay option" commit (§2.2, §3.2, §4.2).

### 5.2 Push Notifications & Email Triggers
- `AppDelegate.swift:74-89` registers for APNs and has a Firebase `Auth.auth().canHandleNotification` passthrough check — that is the extent of push handling found (line numbers shifted slightly from the fresh-install Keychain-clear addition, §1.3/§1.4).
- 🔴 **Gap:** no status-specific push payload parsing, no deep-linking from a notification into a specific Invoice/Contract/Order, and no email-trigger code exists client-side (expected, since transactional email would normally be server-originated — but there's also no evidence of push-driven UI refresh or badge updates tied to status changes).

### 5.3 Cross-Cutting Architectural Observations
1. **Single source of truth is "re-fetch," not "push state."** Every module reloads its own detail screen from the network on entry rather than subscribing to a shared observable/state store — so if a user has two screens open referencing the same contract, only the one they re-open reflects the latest state.
2. **No optimistic locking anywhere.** A backend-side edit (new terms, price change, admin cancels an order) has no client-visible version/conflict signal — the client will happily let a user sign or pay against stale data next time it re-fetches, or worse, race a stale in-flight request against a fresh one.
3. **`object_type` is the de facto polymorphism mechanism** for the payment/signature subsystem (`"estimate"` / `"invoice"` / `"order"`) — Invoice and "Change Order" are not architecturally distinct modules today; they are the same payable-document primitive with a different tag and a different list endpoint.
4. **Session expiry has no graceful recovery — and, as of the current `handle401`, not even a forced one.** A 401 anywhere now shows an alert banner and, in the normal foreground case, does **not** clear the session or route to `LoginVC` at all — only the fallback branch (no resolvable key-window top VC) does the old hard-logout. So an expired token no longer reliably ejects the user; it can instead leave them stuck on a screen that will keep failing every request until they manually log out or relaunch (§1.5).
5. **The pay/charge flow was stripped of card selection.** As of the "Remove the Pay option ... dealt with at a later stage" commit, every "Pay"/"Mark as Paid" action across Contract & Estimate (§2.2), Invoice (§3.2), and Order (§4.2) now calls `stax/chargeCustomer` directly with no `card_id`, and the shared `PaymentMethodVC` card-selection/add-card/delete-card screen is orphaned dead code. Whether this still results in a successful charge (e.g. via a server-side default card) is unverified from the client alone — as documented, this looks like an intentional placeholder pending a later payment-flow pass, not a finished feature.

---

## 6. Executive Summary Matrix

| Module | Primary Inputs | Primary Outputs | Key Endpoints | System Triggers | Status Model | Biggest Gap |
|---|---|---|---|---|---|---|
| **Auth & Onboarding** | Email/password, Apple/Google token, phone OTP | `auth_token` in Keychain | `.signup`, `.login`, `.appleLogin`, `.googleLogin`, `checkPhoneNumber`, `.forgetPassword`, `.changePassword`, `.logout`, `.deleteAccount` | App launch (incl. fresh-install Keychain wipe), 401 response | Implicit (token present/absent) | No refresh token; 401 handling now shows an alert but usually neither clears the session nor logs the user out; no client-enforced RBAC |
| **Contract & Estimate** | Contract/Estimate ID, hand-drawn signature (per `TermsType`), charge amount | `agreement_signed`/`authorized_signed` flags, `payment_status` | `getAllUserContractOrEstimate`, `getAllUserContractDetail`, `addSignatureOnContractAgreement`, `proceedPay` | List load, row tap, signature submit, "Mark as Paid" tap | Unsigned → Signed,Unpaid → Paid (booleans, not an enum) | No explicit Approve/Reject; no Estimate→Contract conversion action; no conflict detection on stale terms; pay now fires with no `card_id` (see Invoice row) |
| **Invoice** | Invoice ID, charge amount (no card selection) | `payment_status` (pending/paid) | `getAllUserInvoices`, `getUserInvoiceDetail`, `stax/chargeCustomer` (card_id-less); `stax/getUserCards`/`stax/addCard`/`stax/deleteCard` still exist but are unreachable | List load, pay tap | pending → paid (2 states only) | No Draft/Sent/Overdue/Partial states; no due dates, late fees, or balance field; no receipt generation; card-selection UI (`PaymentMethodVC`) is now orphaned/dead code |
| **Change Order** | Order ID, optional signature, charge amount (no card selection) | `payment_status` (pending/paid) | `getAllUserOrders`, `getUserOrderDetail`, `addSignatureToOrder`, `proceedPay(object_type:"order")` (card_id-less) | List load, sign, pay tap | pending → paid (identical to Invoice) | Not a real module — dedicated VCs are unimplemented stubs; no approve/reject loop; no contract-total/invoice-balance propagation logic client-side |
| **Cross-Module** | `contract_id` linkage across all documents | Re-fetched detail on each screen entry | (all of the above) | Screen `viewWillAppear`/load | No shared reactive state | No push/email-triggered refresh; no optimistic locking; every screen is an independent re-fetch |

---

## 7. Architectural Risks & Recommendations (Prioritized)

1. **🔴 Build the token-refresh mechanism, and reconcile the 401 handler.** A single non-expiring-feeling `auth_token` with no refresh flow is compounded by the current `handle401` (`NetworkAdapter.swift:205-224`), which now shows an alert but usually does **not** log the user out or clear the stale token — so a session-timeout policy on the backend produces a silently-stuck app rather than either a clean re-login or preserved state. Recommend a refresh-token pair + silent-refresh interceptor, and in the interim, make the 401 handler consistently clear the session and redirect (as it did before this change) so users get *some* deterministic recovery path.
2. **🔴 Reinstate a real payment-method-selection step, or confirm the server-side default-card behavior.** Every "Pay"/"Mark as Paid" action (Estimate/Contract, Invoice, Order) now calls `stax/chargeCustomer` with no `card_id`, and `PaymentMethodVC` (add/select/delete card) is unreachable dead code. Per the commit message this was an intentional deferral ("dealt with at a later stage, once this version is approved"), but as shipped there is no verified way for a client to choose — or even add — a card from this app. This should be tracked as a known blocker before this build is treated as payment-complete.
3. **🔴 Implement the real Change Order workflow.** Today "Change Orders" is a relabeled Invoice/Order screen with no approve/reject loop and no total-propagation logic. If the product requirement (cost/timeline/scope delta → contract total update → invoice balance regeneration) is real, this needs a genuine data model (delta fields, approval state, linkage back to a *specific* contract line/version), not the `object_type:"order"` tag reuse.
4. **🟠 Add Invoice lifecycle richness.** Two-state (`pending`/`paid`) status with no due date, no overdue detection, and no partial/milestone payment support is a significant gap against typical contractor-invoicing expectations. This likely requires backend model changes first.
5. **🟠 Add conflict detection for signature/payment against stale terms.** No optimistic locking exists anywhere; an admin-side edit mid-review is invisible to the client. Minimum viable fix: an `updated_at`/version stamp checked before signature/payment submission, with a "terms changed, please re-review" interrupt.
6. **🟡 Formalize RBAC.** `RoleType` is currently just a string passed through, unused for any client-side gating. If Admin/Contractor/Client are meant to be enforced (even partially) client-side for UX purposes, introduce a real `enum Role` and gate navigation/menu items on it.
7. **🟡 Wire up push/email-triggered refresh.** APNs registration exists but nothing deep-links or refreshes state on receipt — a payment made on web/another device won't visually update this app until the user manually re-opens the affected screen.

---

*Document generated by tracing the actual `ContractWriterUser` codebase (branch `dev_qaissues`) rather than the target spec in isolation, so gaps are stated with file:line evidence and can be re-verified directly against source. Last re-verified against commit `b522066` ("Worked on feedback" — Pay-flow simplification, checkPhoneNumber pre-check, `handle401` rework) and the four commits preceding it (`24b514a`, `a6e59db`, `9b27751`, `c71635f`).*
