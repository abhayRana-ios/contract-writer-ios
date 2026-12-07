# LTLC Client — API Integration & Screen Mapping Specification

**Audience:** Android development team
**Source of truth:** the existing iOS app (`ContractWriterUser`, Swift/UIKit)
**Generated from commit:** `30556fb` (branch `main`)
**Date:** 2026-09-15

> Everything in this document was extracted from the actual iOS implementation — endpoint strings, parameter names, encodings, headers and screen triggers are verbatim from the Swift source. File/line references are given so any detail can be traced back.

---

## Table of Contents

1. [Architecture & Networking Conventions](#1-architecture--networking-conventions)
2. [Complete API Inventory](#2-complete-api-inventory)
3. [API Request Details (per endpoint)](#3-api-request-details-per-endpoint)
4. [Response Envelope & Response Handling](#4-response-envelope--response-handling)
5. [Data Models / Response Schemas](#5-data-models--response-schemas)
   - [5.0 — **API → Parsing Model Map**](#50-api--parsing-model-map-master-table)
6. [Screen-by-Screen Mapping](#6-screen-by-screen-mapping)
7. [Client-Side Validation Rules](#7-client-side-validation-rules)
8. [Session, Token & Storage Behaviour](#8-session-token--storage-behaviour)
9. [Third-Party / Non-REST Integrations](#9-third-party--non-rest-integrations)
10. [Known Dead Code & Unreachable Endpoints](#10-known-dead-code--unreachable-endpoints)
11. [Android Implementation Checklist](#11-android-implementation-checklist)
- Appendix A — [Endpoint Quick Reference](#appendix-a--endpoint-quick-reference)
- Appendix B — [Source File Index](#appendix-b--source-file-index)
- Appendix C — [**Per-API Model Contract — verbatim Swift structs + sample JSON**](#appendix-c--per-api-model-contract-verbatim-swift-structs)
- Appendix D — [**Complete Swift Model Reference — all 44 types**](#appendix-d--complete-swift-model-reference)

---

## 1. Architecture & Networking Conventions

### 1.1 Base configuration

| Item | Value | Source |
|---|---|---|
| Base URL | `https://charlesh199.sg-host.com/api/` | `HelperClass/ConstantFile + Message.swift:12` |
| Web base (Terms / Privacy) | `https://charlesh199.sg-host.com/` | `ProfileVC.swift:59,65` |
| Role sent by this app | `client` (`RoleType.User`) | `ConstantFile + Message.swift:30` |
| Device type sent at login/signup | `"ios"` → Android should send `"android"` | `LoginVC.swift:80` |
| TLS pinning host | `charlesh199.sg-host.com` — `DisabledEvaluator` in DEBUG, `DefaultTrustEvaluator` in RELEASE | `Extension/NetworkAdapter.swift:246-257` |

> ⚠️ **Note the trailing slash.** Every path in this document is appended directly to `https://charlesh199.sg-host.com/api/`, e.g. `login` → `https://charlesh199.sg-host.com/api/login`.

### 1.2 The app has **two** independent networking stacks

This is the single most important thing to get right. The same logical API can be sent as **JSON** or as **multipart/form-data** depending on which helper the ViewModel calls. Section 3 states the exact transport for every endpoint.

#### Stack A — `APIService` protocol (`Extension/NetworkAdapter.swift`)

Used by `AuthViewApiService` and `LTLCViewApiService`. Three transport functions:

| Function | HTTP method | Body encoding | Headers sent | HTTP validation |
|---|---|---|---|---|
| `request(t:showLoader:)` | taken from `resource.method` (GET / POST / DELETE) | GET → query string; everything else → **JSON body** | `Authorization: Bearer <token>` **only** | `.validate()` — non-2xx becomes a transport error |
| `delete(t:showLoader:)` | DELETE | query string | `Authorization: Bearer <token>` | `.validate()` |
| `FormDataRequest(t:showLoader:imageData:imageParam:)` | **always POST**, regardless of `resource.method` | **multipart/form-data** | `Authorization: Bearer <token>` | **no** `.validate()` — body is always decoded |

Multipart field encoding rules (`NetworkAdapter.swift:146-168`):
- `String` → appended as-is, UTF-8
- `Int` → appended as its decimal string
- `[String]` → appended as `key[0]`, `key[1]`, …
- **any other type is silently dropped**
- image → `multiPart.append(imageData, withName: imageParam, fileName: "<UUID>.jpg", mimeType: "image/jpeg")`

#### Stack B — `AFWrapperClass` (`HelperClass/AFWrapperClass.swift`)

| Function | HTTP method | Body encoding | Headers sent |
|---|---|---|---|
| `requestPOSTURL(_:params:headers:)` | POST | JSON body | caller-supplied (`Authorization`, `Accept: application/json`) |
| `requestGET(_:params:responseType:)` | GET | query string | `Content-Type: application/json` + `Authorization: Bearer <token>` |

`requestGET` decodes the **raw model** (e.g. `NewEstimateModel`) — **not** the `APIResponse<T>` envelope — and only when the HTTP status is exactly `200`.

### 1.3 Authentication

- All endpoints except the auth entry points send `Authorization: Bearer <auth_token>`.
- The header is attached unconditionally by every helper; on unauthenticated screens it is simply `Bearer ` (empty).
- **Public endpoints (no valid token required):** `login`, `signup`, `appleLogin`, `googleLogin`, `forgetPassword`, `checkPhoneNumber`.
- **Everything else requires a valid token.**

### 1.4 Parameter serialisation

All request parameter structs (`AuthParam`, `LTLCParam`, `AddCardParam`, `ChargeCustomerParam`) are `Codable` with **all-optional properties**, converted via:

```swift
// Extension/ExtensionLTLC.swift:57
var convertToDict: [String:AnyObject]? { /* JSONEncoder → JSONSerialization */ }
```

**Consequence for Android:** `JSONEncoder` **omits `nil` fields entirely**. A field that is not set is *not sent* — it is not sent as `null` and not sent as `""`. Android must replicate this by omitting unset fields from the request body/form.

---

## 2. Complete API Inventory

**24 distinct endpoints.** "Reachable" = an actual user action in the shipped UI can trigger it (see §10 for the unreachable ones).

| # | API Name | Method | Endpoint (append to base URL) | Screen | Trigger / Action | Purpose | Reachable |
|---|---|---|---|---|---|---|---|
| 1 | Login | POST (multipart) | `login` | LoginVC | Tap **Sign In** | Email/password authentication | ✅ |
| 2 | Sign Up | POST (multipart) | `signup` | VerificationCodeVC | Tap **Submit** after Firebase OTP verifies | Create account | ✅ |
| 3 | Apple Login | POST (multipart) | `appleLogin` | LoginVC | Tap **Sign in with Apple** → Apple auth callback | Apple SSO | ✅ |
| 4 | Google Login | POST (multipart) | `googleLogin` | LoginVC | Tap **Sign in with Google** → GIDSignIn callback | Google SSO | ✅ |
| 5 | Check Phone/Email | POST (multipart) | `checkPhoneNumber` | SignUpVC | Tap **Sign Up** (after local validation) | Pre-flight uniqueness check before sending OTP | ✅ |
| 6 | Forgot Password | POST (multipart) | `forgetPassword` | ForgotPasswordVC | Tap **Submit** | Send password-reset email | ✅ |
| 7 | Logout | POST (JSON) | `logout` | DeletePopUpVC (`action = .logout`) | Profile → **Logout** → **Yes** | Invalidate server session | ✅ |
| 8 | Delete Account | DELETE (JSON) | `deleteAccount` | DeletePopUpVC (`action = .deleteAccount`) | Profile → **Delete Account** → **Yes** | Permanently delete account | ✅ |
| 9 | Get Profile | GET | `getProfile` | HomeVC, ProfileVC | `viewWillAppear` / `viewDidLoad` | Load user profile + avatar | ✅ |
| 10 | Update Profile | POST (multipart) | `updateProfile` | EditProfileVC | Tap **Save** | Update username / phone / avatar | ✅ |
| 11 | Change Password | POST (JSON) | `changePassword` | ChangePassowordVC | Tap **Save** | Change account password | ✅ |
| 12 | Company Size List | GET | `companySize` | — | — | Lookup list | ❌ dead |
| 13 | Contract/Estimate List | GET | `getAllUserContractOrEstimate?search=` | ContractEstimateVC | `viewWillAppear`; search typing (0.6 s debounce); search Return key | List all contracts & estimates | ✅ |
| 14 | Contract/Estimate Detail | GET | `getAllUserContractOrEstimateDetail/{id}` | NewEstimateVC | Row tap in ContractEstimateVC → `viewDidLoad`/`viewWillAppear` | Full contract detail | ✅ |
| 15 | Estimate Invoice Detail | GET | `getUserEstimateOrContractInvoiceDetail/{id}` | InvoiceDetailPopUpVC | Tap **invoice count** button on a contract row | Invoice breakdown for a contract | ✅ |
| 16 | Get Signature | GET | `getSignature` | SignatureVC, SignaturePopUpVC, PaymentTermsVC | `viewDidLoad` | Fetch the user's saved signature | ✅ |
| 17 | Add Signature | POST (multipart) | `addSignature` | SignaturePopUpVC | Tap **Done** after drawing | Save/replace the user's signature image | ✅ |
| 18 | Sign Contract Agreement | POST (multipart) | `addSignatureOnContractAgreement` | PaymentTermsVC | Tap **Done** on any of the 5 agreement sheets | Attach signature to a contract agreement | ✅ |
| 19 | Add Signature to Order | POST (multipart) | `addSignatureToOrder` | SignaturePopUpVC | — (call site commented out) | Attach signature to a change order | ❌ dead |
| 20 | Invoice List | GET | `getAllUserInvoices?search=` | InvoicesVC | `viewDidLoad`; search typing (debounced); Return key | List invoices | ✅ |
| 21 | Invoice Detail | GET | `getUserInvoiceDetail/{id}` | InvoicesAnswerVC | Row tap in InvoicesVC | Single invoice detail | ✅ |
| 22 | Order List | GET | `getAllUserOrders?search=` | OrdersVC | `viewDidLoad`; search typing (debounced); Return key | List change orders | ✅ |
| 23 | Order Detail | GET | `getUserOrderDetail/{id}` | InvoicesAnswerVC | Row tap in OrdersVC | Single change-order detail | ✅ |
| 24 | Charge Customer (Pay) | POST (multipart) | `stax/chargeCustomer` | ContractEstimateVC, NewEstimateVC, InvoicesVC, OrdersVC, InvoicesAnswerVC, InvoiceDetailPopUpVC | Tap **Pay** / **Mark as Paid** | Take payment for estimate / invoice / order | ✅ |
| 25 | Card List | GET | `stax/getUserCards` | PaymentMethodVC | `viewWillAppear` | List saved cards | ⚠️ screen unreachable |
| 26 | Add Card | POST (multipart) | `stax/addCard` | AddNewCardVC | Tap **Save** | Save a new payment card | ⚠️ screen unreachable |
| 27 | Delete Card | DELETE | `stax/deleteCard/{card_id}` | PaymentMethodVC | Swipe row → **Delete** | Remove a saved card | ⚠️ screen unreachable |
| 28 | Create Stax Customer | POST (JSON) | `stax/createCustomer` | PaymentMethodVC | Tap **Add Card** (empty state) | Register user with the Stax gateway | ⚠️ screen unreachable |
| 29 | Room / Estimate Item List | GET | `getAllItems/{unique_code}/{service_id}` | EstimateListUserVC | Tap a project-type row in NewEstimateVC | Items grouped by service for a contract | ✅ |
| 30 | Room Detail | GET | `getUserContractOrEstimateRoomDetail/{room_id}` | CombineDataVC | Tap a room row in EstimateListUserVC | Full room breakdown | ✅ |
| 31 | Service Category Type List | GET | `serviceCategoryTypeList/{service_category_id}` | AddDemolitionVC | Sheet presented from CombineDataVC inner cell | Category type lookup for a service | ✅ |
| 32 | Draft Estimate Data | GET | `getDraftEstimateData` | — | — | Draft estimate | ❌ dead |

> Numbering is by endpoint, not by row — #12, #19, #32 are declared but never invoked; #25–#28 are invoked only from screens that no live navigation path reaches.

> 📌 **Response models:** [§5.0 — API → Parsing Model Map](#50-api--parsing-model-map-master-table) gives the decode type, envelope, storage property and callback for every call in one table. **[Appendix C](#appendix-c--per-api-model-contract-verbatim-swift-structs) gives the full struct definition, a Kotlin data class and a sample JSON payload for each endpoint individually.**

### 2.1 Declared-but-never-called route constants

`ApiName` (`ConstantFile + Message.swift:17-26`) declares four more names with no call sites anywhere:

| Constant | Path |
|---|---|
| `serviceListApi` | `serviceList` |
| `saveSelectedProjectTypeApi` | `saveSelectedProjectType` |
| `removeSelectedProjectTypeApi` | `removeSelectedProjectType` |
| `roomListApi` | `getRooms` |
| `getRoomDetailApi` | `getRoomDetail` (call site commented out at `RoomDetailViewModel.swift:19`) |

**Do not implement these on Android** unless the backend team confirms they are needed.

---

## 3. API Request Details (per endpoint)

Legend for the **Req.** column: **R** = always sent by iOS; **O** = sent only when the user supplied it (omitted when `nil`); **C** = conditional, see notes.

---

### 3.1 Login

```
POST https://charlesh199.sg-host.com/api/login
Content-Type: multipart/form-data
Authorization: Bearer            (empty at this point)
```

`AuthVM.loginAPi` → `FormDataRequest` (`AuthVM.swift:27-57`) · param built at `LoginVC.swift:80`

| Parameter | Type | Req. | Default / Value | Notes |
|---|---|---|---|---|
| `role` | String | R | `"client"` | `RoleType.User` |
| `email` | String | R | user input | Validated client-side first |
| `password` | String | R | user input | Validated non-empty client-side |
| `device_token` | String | R | APNs token, `""` if unavailable | Android: FCM token |
| `device_type` | String | R | `"ios"` | Android: `"android"` |

Fields present in `AuthParam` but **not** sent here (nil → omitted): `username`, `access_token`, `old_password`, `password_confirmation`, `country_code`, `phone_number`, `is_signup`, `company_name`, `companySize`, `company_registration_number`, `company_size_id`, `apple_token`, `google_token`.

**Example (form fields):**
```
role=client
email=john@example.com
password=Passw0rd!
device_token=fd8a3c91b2...
device_type=ios
```

**Client-side pre-checks (block the request):** email non-empty → email regex → password non-empty (`AuthVM.swift:28-39`).

**Parsed as:** `APIResponse<AuthData>` (§5.1).

**Success handling:** `status == 200` → store `data.auth_token` in Keychain, notify `observer.success()`; LoginVC persists Remember-Me credentials and pushes `HomeVC`.

---

### 3.2 Sign Up

```
POST .../signup
Content-Type: multipart/form-data
```

`AuthVM.signup` (`AuthVM.swift:61-82`) · param built at `VerificationCodeVC.swift:135-143`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `role` | String | R | `"client"` |
| `username` | String | R | from signup form |
| `email` | String | R | from signup form |
| `password` | String | R | from signup form |
| `password_confirmation` | String | R | from signup form |
| `country_code` | String | R | e.g. `"+1"` (default US) |
| `phone_number` | String | R | digits only, no country code |
| `device_token` | String | R | push token, `""` if none |
| `device_type` | String | R | `"ios"` → `"android"` |

> `apple_token`, `google_token`, `company_size_id` and the terms-accepted flag are collected into the local `SignUpAuthData` object (`SignUpVC.swift:108-119`) but are **not** forwarded to `signup` — only the nine fields above are sent.

**Ordering constraint:** `signup` is only called **after** Firebase phone OTP verification succeeds (`AuthManager.verifyCode`). See §9.1.

**Parsed as:** `APIResponse<AuthData>` (§5.1).

**Response handling:** `200` → store token, show `message` banner, reset root to LoginVC after 0.8 s. `404` → banner `"User not found"`. Other → banner with `message`.

---

### 3.3 Apple Login

```
POST .../appleLogin
Content-Type: multipart/form-data
```
`AuthVM.appleLogin` (`AuthVM.swift:205-228`) · param at `LoginVC.swift:177-182`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `role` | String | R | `"client"` |
| `email` | String | R | `ASAuthorizationAppleIDCredential.email` — **`""` on repeat sign-ins** (Apple only returns it once) |
| `access_token` | String | O | `identityToken` decoded as UTF-8 |
| `apple_token` | String | R | `ASAuthorizationAppleIDCredential.user` (stable Apple user id) |
| `device_token` | String | R | push token |
| `device_type` | String | R | `"ios"` |

**Parsed as:** `APIResponse<AuthData>` (§5.1).

**Branch on success:** if `data.is_signup == true` the user is new → push SignUpVC pre-filled with the returned `AuthData`; otherwise → HomeVC.

> Apple Sign-In is iOS-only. Android can skip #3 entirely unless the product requires it.

---

### 3.4 Google Login

```
POST .../googleLogin
Content-Type: multipart/form-data
```
`AuthVM.googleLogin` (`AuthVM.swift:232-254`) · param at `LoginVC.swift:145-153`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `role` | String | R | `"client"` |
| `username` | String | R | `user.profile.name` |
| `email` | String | R | `user.profile.email` |
| `access_token` | String | R | `user.accessToken.tokenString` (OAuth access token) |
| `google_token` | String | R | `user.userID` — **the Google user id, not the ID token** |
| `device_token` | String | R | push token |
| `device_type` | String | R | `"ios"` |

> ⚠️ `google_token` carries `GIDGoogleUser.userID`. Android must send the equivalent stable Google account id (`GoogleSignInAccount.getId()`), **not** the JWT ID token, or the server-side account match will fail.

**Parsed as:** `APIResponse<AuthData>` (§5.1).

**Branch on success:** identical `is_signup` branch as Apple login. Also caches `profile_photo_url` and `username` locally.

---

### 3.5 Check Phone Number / Email

```
POST .../checkPhoneNumber
Content-Type: multipart/form-data
```
`AuthVM.checkEmailOrPhoneNumber` (`AuthVM.swift:86-108`), `showLoader: false` · params at `SignUpVC.swift:124-134`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `role` | String | R | `"client"` |
| `email` | String | R | signup form email |
| `country_code` | String | R | e.g. `"+1"` |
| `phone_number` | String | R | signup form phone |
| `is_signup` | String | R | `"1"` (string, not boolean/int) |
| `apple_token` | String | C | only when arriving from Apple SSO |
| `google_token` | String | C | only when arriving from Google SSO |

Exactly one of `apple_token` / `google_token` is present, or neither (plain email signup). The three branches are mutually exclusive.

**Parsed as:** `APIResponse<AuthData>` — but **nothing is read from `data`**; only `status` and `message` are used. Android should use a no-payload type (§5.0.2).

**On `200`:** the app starts Firebase phone verification and navigates to the OTP screen. **On `404` or any other status:** shows `message` and stays put. In every case the Sign Up button is re-enabled.

---

### 3.6 Forgot Password

```
POST .../forgetPassword
Content-Type: multipart/form-data
```
`AuthVM.forgot` (`AuthVM.swift:112-137`) · param at `ForgotPasswordVC.swift:40`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `role` | String | R | `"client"` |
| `email` | String | R | user input |

**Client-side pre-checks:** email non-empty, then email regex.
**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).
**On `200`:** show `message`, pop back to Login after 0.3 s.

---

### 3.7 Logout

```
POST .../logout
Content-Type: application/json
Authorization: Bearer <token>

{}
```
`AuthVM.logoutApi` (`AuthVM.swift:162-181`) — `request()`, `resource.parameter = [:]` → empty JSON object body.

No parameters.
**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).
**On `200`:** clear `token`, `userName`, `profileImage`; reset window root to LoginVC.

---

### 3.8 Delete Account

```
DELETE .../deleteAccount
Content-Type: application/json
Authorization: Bearer <token>

{}
```
`AuthVM.deleteAccount` (`AuthVM.swift:185-202`) — `request()` with `resource.method = .DELETE`; params `[:]`.

No parameters.
**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).
**On `200`:** `DataManager.clearUserSession()` then reset root to LoginVC.

> Note: iOS routes this through `request()`, not `delete()`, so the body is JSON-encoded rather than query-encoded. With empty params the two are indistinguishable on the wire.

---

### 3.9 Get Profile

```
GET .../getProfile
Authorization: Bearer <token>
```
`LTLCVM.getProfile` (`LTLCViewVM.swift:363-381`). No query or path parameters.

**Response:** `APIResponse<AuthData>` — see §5.1.
**Consumed fields:** `profile_photo_url`, `username`, `email`, `google_token`, `apple_token`.
`ProfileVC` hides the **Change Password** row when `google_token` or `apple_token` is non-empty (`ProfileVC.swift:107-111`) — SSO accounts have no local password.

---

### 3.10 Update Profile

```
POST .../updateProfile
Content-Type: multipart/form-data
Authorization: Bearer <token>
```
`LTLCVM.updateProfileDetail` (`LTLCViewVM.swift:383-400`) · param at `EditProfileVC.swift:191-193`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `username` | String | R | text field |
| `country_code` | String | R | e.g. `"+1"` |
| `phone_number` | String | R | digits |
| `role` | String | R | `"client"` |
| `profile_image` | File (binary) | O | JPEG, `compressionQuality: 0.5`, filename `<UUID>.jpg`, mime `image/jpeg` |

The image part name is passed as `imageParam: "profile_image"`. The image part is appended **only when `imageData != nil`**; iOS always renders the current avatar into `userImage`, so in practice a JPEG is sent on every save.

**Parsed as:** `APIResponse<AuthData>` (§5.1) → stored in `LTLCVM.profileData`, replacing the cached profile.

**On `200`:** pop back to ProfileVC and re-fire `getProfile` through the `updateSetProfile` closure.

---

### 3.11 Change Password

```
POST .../changePassword
Content-Type: application/json
Authorization: Bearer <token>
Accept: application/json

{ "old_password": "...", "password": "...", "password_confirmation": "..." }
```

**This endpoint does NOT go through `APIService`.** It uses `AFWrapperClass.requestPOSTURL` with a raw dictionary (`LTLCViewVM.swift:447-476`) — so it is **JSON**, not multipart, and it sends an extra `Accept` header.

| Parameter | Type | Req. |
|---|---|---|
| `old_password` | String | R |
| `password` | String | R |
| `password_confirmation` | String | R |

**Client-side pre-checks, in order (`LTLCViewVM.swift:422-445`):**
1. `old_password` non-empty → *"Please enter current password"*
2. `password` non-empty → *"Please enter new password"*
3. `password_confirmation` non-empty → *"Please confirm your new password"*
4. `password.count >= 8` → *"Password must be at least 8 characters"*
5. `password != old_password` → *"New password must be different from current password"*
6. `password == password_confirmation` → *"Passwords do not match"*

**Parsed as: no model at all.** This is the only endpoint in the app with no `Codable` type. `requestPOSTURL` returns a raw `[String: Any]` from `JSONSerialization`, and the ViewModel reads `response["status"] as? Int ?? 0` and `response["message"] as? String ?? "Something went wrong"` (`LTLCViewVM.swift:463-464`).

**Response handling:** `200` → pop back; otherwise → banner with `message`. Any transport failure → *"Something went wrong. Please try again."* (the server's message is discarded on the failure path).

Android can safely use the standard `ApiResponse<Unit?>` here — nothing beyond `status`/`message` is consumed.

**Input restriction:** the space character is blocked in all three fields (`ChangePassowordVC.swift:42-48`).

---

### 3.12 Company Size *(declared, never called)*

```
GET .../companySize
```
Declared in both `AuthViewApiService` and `LTLCViewApiService`; the VM wrappers `AuthVM.companySize()` and `LTLCVM.companySize()` exist but have **zero call sites**. Response type would be `APIResponse<[ServiceCategory]>`. Skip on Android.

---

### 3.13 Contract / Estimate List

```
GET .../getAllUserContractOrEstimate?search=<urlencoded>
Authorization: Bearer <token>
```
`LTLCVM.getAllUserContractOrEstimateAPI` (`LTLCViewVM.swift:481-498`)

| Parameter | In | Type | Req. | Default |
|---|---|---|---|---|
| `search` | query | String | R | `""` (always present, empty when not searching) |

`search` is percent-encoded with `.urlQueryAllowed` and interpolated **directly into the path string** (`LTLCApiService.swift:52-54`); the `resource.parameter` dictionary is empty.

**Response:** `APIResponse<[getAllUserContractOrEstimateData]>`.

**Trigger detail (ContractEstimateVC):**
- `viewWillAppear` → `showLoader: true`
- each keystroke → 0.6 s debounce timer → `showLoader: false`
- Return key → immediate call, `showLoader: false`
- `getSignature()` callback (fired after a successful payment) → silent refresh

**Empty state:** when the list is empty, show *"No data found"* and hide the table.

---

### 3.14 Contract / Estimate Detail

```
GET .../getAllUserContractOrEstimateDetail/{id}
Authorization: Bearer <token>
```
`LTLCVM.getAllUserContractDetailAPI` (`LTLCViewVM.swift:500-517`)

| Parameter | In | Type | Req. |
|---|---|---|---|
| `id` | path | Int | R — the `id` from the list row |

**Response:** `APIResponse<getAllUserContractDetailData>` (§5.3).
Called from `NewEstimateVC.setViewModel()`, which runs in **both** `viewDidLoad` and `viewWillAppear` — so it re-fires whenever the screen returns to the foreground (e.g. after signing an agreement sheet).

---

### 3.15 Estimate / Contract Invoice Detail

```
GET .../getUserEstimateOrContractInvoiceDetail/{id}
Authorization: Bearer <token>
```
`LTLCVM.getAllUserContractInvoiceDetailAPI` (`LTLCViewVM.swift:519-536`)

| Parameter | In | Type | Req. |
|---|---|---|---|
| `id` | path | Int | R — contract/estimate id |

**Response:** `APIResponse<InVoiceDetailData>` (§5.4) — note the capital `V`; this is a different type from `InvoiceDetailData`.

---

### 3.16 Get Signature

```
GET .../getSignature
Authorization: Bearer <token>
```

Two VM wrappers hit the same endpoint but decode **different shapes**:

| Wrapper | Decodes as | Used by |
|---|---|---|
| `LTLCVM.getSignature()` (`:87`) | `APIResponse<AuthData>` — reads `file_url` | SignatureVC, SignaturePopUpVC |
| `LTLCVM.getSignatureAPI()` (`:149`) | `APIResponse<SignatureData>` — reads `id`, `file_url` | PaymentTermsVC |

`SignatureData` is `{ id, user_id, file_path, file_url }`, all optional — a strict subset of the fields `AuthData` also declares, so a single Android model covering `id`, `user_id`, `file_path`, `file_url` serves both.

**`404` is treated as a non-error empty state** in both wrappers (`LTLCViewVM.swift:96-98`, `:158-160`) — no banner is shown, the screen simply renders with no signature. Android must replicate this, otherwise first-time users see a spurious error.

---

### 3.17 Add Signature

```
POST .../addSignature
Content-Type: multipart/form-data
Authorization: Bearer <token>
```
`LTLCVM.addSignature` (`LTLCViewVM.swift:108-126`) · call site `SignaturePopUpVC.swift:43-50`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `signature` | File (binary) | R | JPEG, `compressionQuality: 0.5`, filename `<UUID>.jpg`, mime `image/jpeg` |

**No text fields are sent** — the call site passes an empty `LTLCParam()`, and `convertToDict` omits every nil field, so the form body contains only the image part.

**Response:** `APIResponse<AuthData>` → `data.id` is captured as `signatureID`, `data` as `newprofileData`; then `observer.getContractData()` fires, which dismisses the popup and notifies its delegate.

---

### 3.18 Sign Contract Agreement

```
POST .../addSignatureOnContractAgreement
Content-Type: multipart/form-data
Authorization: Bearer <token>
```
`LTLCVM.addSignatureOnContractAgreementApi` (`LTLCViewVM.swift:128-147`) · params at `PaymentTermsVC.swift:122-137`

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `signature_id` | Int | R | `id` from the prior `getSignature` call |
| `contract_agreement_id` | Int | R | `contractDetail.contract_agreement_id` |
| `estimate_and_contract_id` | Int | R | `contractDetail.id` |
| `signature` | File (binary) | R | **PNG bytes** sent with `fileName: "<UUID>.jpg"` / `mimeType: "image/jpeg"` |

> ⚠️ Deliberate quirk to mirror: `PaymentTermsVC` produces the signature via `pngData()`, but the multipart helper hard-codes the `.jpg` filename and `image/jpeg` MIME type for every image. The server currently accepts this. Android should send the same combination (PNG bytes declared as `image/jpeg`) unless the backend team confirms it sniffs content rather than trusting the MIME type.

**Image source order (`PaymentTermsVC.swift:125-135`):**
1. `signatureView.getCroppedSignature()` — a freshly drawn signature
2. else the pre-loaded existing signature image (subview tagged `999`)
3. else abort with *"Signature is required"*

**Response:** `APIResponse<SignatureData>`. `200` → banner (`message`, default *"Signature uploaded successfully"*) → dismiss sheet → parent `NewEstimateVC` re-fires the contract detail API.

---

### 3.19 Add Signature to Order *(dead)*

```
POST .../addSignatureToOrder
```
`LTLCVM.addSignaturebyOrder` (`LTLCViewVM.swift:68-85`) exists; its only call site is commented out (`SignaturePopUpVC.swift:59-60`). Intended parameters were `order_id` (String) and `signature_id` (Int). **Not implemented on iOS — do not implement on Android** without backend confirmation.

---

### 3.20 Invoice List

```
GET .../getAllUserInvoices?search=<urlencoded>
Authorization: Bearer <token>
```
`LTLCVM.getInvoiceListing` (`LTLCViewVM.swift:172-189`)

| Parameter | In | Type | Req. | Default |
|---|---|---|---|---|
| `search` | query | String | R | `""` |

**Response:** `APIResponse<[InvoiceListData]>` (§5.5).
**Triggers:** `viewDidLoad`; keystroke with 0.6 s debounce; Return key; post-payment refresh via `getSignature()`.

---

### 3.21 Invoice Detail

```
GET .../getUserInvoiceDetail/{invoice_id}
Authorization: Bearer <token>
```
`LTLCVM.getInvoiceDetail` (`LTLCViewVM.swift:191-208`)

| Parameter | In | Type | Req. |
|---|---|---|---|
| `invoice_id` | path | String | R — percent-encoded with `.urlPathAllowed` |

**Response:** `APIResponse<InvoiceDetailData>` (§5.6).

---

### 3.22 Order List

```
GET .../getAllUserOrders?search=<urlencoded>
Authorization: Bearer <token>
```
`LTLCVM.getOrderListing` (`LTLCViewVM.swift:212-229`)

| Parameter | In | Type | Req. | Default |
|---|---|---|---|---|
| `search` | query | String | R | `""` |

**Response:** `APIResponse<[InvoiceListData]>` — the **same element type as the invoice list**, but the Orders UI reads a different subset of fields (`order_id`, `order_date`, `client_contact_number`, `organization_company_name`, `is_pay_button`) where Invoices reads (`contract_id`, `date`, `phone_number`, `client_user_type`).

---

### 3.23 Order Detail

```
GET .../getUserOrderDetail/{order_id}
Authorization: Bearer <token>
```
`LTLCVM.getOrderDetail` (`LTLCViewVM.swift:231-248`)

| Parameter | In | Type | Req. |
|---|---|---|---|
| `order_id` | path | String | R — percent-encoded with `.urlPathAllowed` |

**Response:** `APIResponse<InvoiceDetailData>` — note the success callback is `getContractDetailData()`, **not** `success()`, which is how `InvoicesAnswerVC` distinguishes order data from invoice data.

---

### 3.24 Charge Customer (Pay)

```
POST .../stax/chargeCustomer
Content-Type: multipart/form-data
Authorization: Bearer <token>
```
`LTLCVM.proceedPay` (`LTLCViewVM.swift:289-305`) and the byte-identical `LTLCVM.proceedDelePay` (`:307-323`).

| Parameter | Type | Req. | Value |
|---|---|---|---|
| `card_id` | String | C | **Only sent from PaymentMethodVC** (currently unreachable). All six live call sites omit it. |
| `amount` | String | R | Amount as a string, e.g. `"1250.00"` — **no currency symbol** |
| `object_type` | String | R | One of `"estimate"`, `"invoice"`, `"order"` |
| `object_id` | Int | R | Id of the estimate / invoice / order |

**All six live call sites, verbatim:**

| Screen | Trigger | `object_type` | `amount` source | `object_id` source |
|---|---|---|---|---|
| ContractEstimateVC (`:122`) | **Pay** on a contract row | `estimate` | `contractOrEstimateList[i].total_amount` | `contractOrEstimateList[i].id` |
| NewEstimateVC (`:256`) | **Submit / Mark as Paid** | `estimate` | `contractDetailData.grand_total` | `contractDetailData.id` |
| InvoicesVC (`:142`) | **Pay** on an invoice row | `invoice` | `invoiceList[i].total_amount` | `invoiceList[i].id` |
| InvoiceDetailPopUpVC (`:116`) | **Pay** on an invoice line | `invoice` | `invoices[i].amount` | `invoices[i].invoice_id` |
| InvoicesAnswerVC (`:98`) | **Pay** (invoice mode) | `invoice` | `invoiceDetail.amount` | `invoiceDetail.id` |
| InvoicesAnswerVC (`:104`) | **Pay** (order mode) | `order` | `orderDetail.total_price` | `orderDetail.id` |
| OrdersVC (`:134`) | **Pay** on an order row | `order` | `orderList[i].total_amount` | `orderList[i].id` |

> ⚠️ **Behavioural note worth flagging to product:** because `card_id` is omitted, every live payment path charges without the user selecting a card — the server must pick the default card. There is no confirmation dialog on any of these paths. Android should confirm the intended UX with the backend/product owner before shipping; implementing it identically reproduces iOS exactly.

**Response:** `APIResponse<AuthData>`; `200` → `observer.getSignature()`, which each screen implements as "refresh my list/detail". Non-200 → banner with `message`.

---

### 3.25 Card List

```
GET .../stax/getUserCards
Authorization: Bearer <token>
```
`LTLCVM.cardListing` (`LTLCViewVM.swift:252-269`). No parameters.
**Response:** `APIResponse<[cardArrData]>` → `{ card_id, nickname, person_name, card_type, card_last_four, card_exp, is_default }`.

`card_type` drives the brand icon: `amex` / `visa` / `mastercard` / anything else → discover.
`card_exp` is a 6-character string; the UI renders `Expires MM/YY` from `prefix(2)` + `suffix(2)`, and falls back to `"Expires --/--"` when the length isn't exactly 6 (`PaymentMethodTableCell.swift:34-41`).

---

### 3.26 Add Card

```
POST .../stax/addCard
Content-Type: multipart/form-data
Authorization: Bearer <token>
```
`LTLCVM.addCard` (`LTLCViewVM.swift:271-287`) · param at `AddNewCardVC.swift:46`

| Parameter | Type | Req. | Format |
|---|---|---|---|
| `full_name` | String | R | cardholder name |
| `card_number` | String | R | 16 digits — sent **with** any spaces the formatter inserted; validation strips spaces only for the length check |
| `card_cvv` | String | R | exactly 3 digits |
| `card_exp` | String | R | **`MMYY`**, e.g. `"0428"` — derived as `month + (year % 100)` |
| `address_1` | String | R | street |
| `address_city` | String | R | |
| `address_state` | String | R | |
| `address_zip` | String | R | ≥ 5 digits, numeric only |
| `address_country` | String | R | |

**Validation order (`AddNewCardVC.swift:88-176`)** — first failure shows a banner and aborts:
name non-empty → card number exactly 16 digits after removing spaces → expiry parses as `MM/YYYY` and is not in the past → CVV exactly 3 → street → city → state → ZIP (≥5, all numeric) → country.

**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).

**On `200`:** pop back to PaymentMethodVC.

---

### 3.27 Delete Card

```
DELETE .../stax/deleteCard/{card_id}
Authorization: Bearer <token>
```
`LTLCVM.deleteCard` (`LTLCViewVM.swift:325-341`)

| Parameter | In | Type | Req. |
|---|---|---|---|
| `card_id` | path | String | R — percent-encoded with `.urlPathAllowed` |

**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).

**On `200`:** `observer.getContractDetailData()` → PaymentMethodVC re-fetches the card list.

---

### 3.28 Create Stax Customer

```
POST .../stax/createCustomer
Content-Type: application/json
Authorization: Bearer <token>

{}
```
`LTLCVM.customerRegister` (`LTLCViewVM.swift:343-359`). No parameters.
**Parsed as:** `APIResponse<AuthData>` — **nothing is read from `data`**; only `status` and `message`. Use a no-payload type (§5.0.2).
**On `200`:** `observer.getContractData()` → PaymentMethodVC pushes AddNewCardVC.

---

### 3.29 Room / Estimate Item List

```
GET .../getAllItems/{unique_code}/{service_id}
Content-Type: application/json
Authorization: Bearer <token>
```

**Stack B** — `AFWrapperClass.requestGET` (`EstimateModel.swift:34-52`). Note this stack sends an explicit `Content-Type: application/json` header even on GET.

| Parameter | In | Type | Req. | Notes |
|---|---|---|---|---|
| `unique_code` | path | String | R | percent-encoded `.urlPathAllowed`; contract's `unique_code` |
| `service_id` | path | String | R | percent-encoded `.urlPathAllowed` |
| *(query)* | query | — | O | a `param` dictionary is threaded through the signature but every call site passes `[:]` |

**Response:** decoded as the **raw** `EstimatedListModel` — `{ success, status, message, data: [EstimatedListData] }` — **not** the generic envelope.
`EstimatedListData` = `{ service_id, name, count, rooms: [RoomData] }`, and `RoomData` = `{ id, room_name, description, amount, other }`.

The screen renders `estimateList.first` only: header = `estimateList.first?.name`, rows = `estimateList.first?.rooms`.

> ⚠️ Bug to be aware of (do **not** replicate): the row-tap handler reads `estimateList[indexPath.section].rooms?[indexPath.row]` (`EstimateListUserVC.swift:61`) while the data source reads `estimateList.first?.rooms`. The table has a single section, so `section == 0` always and the two agree today — but Android should consistently use index `0` / `first`.

---

### 3.30 Room Detail

```
GET .../getUserContractOrEstimateRoomDetail/{room_id}
Content-Type: application/json
Authorization: Bearer <token>
```
**Stack B** — `RoomDetailViewModel.getUserContractOrEstimateRoomDetail` (`RoomDetailViewModel.swift:30-42`)

| Parameter | In | Type | Req. | Notes |
|---|---|---|---|---|
| `room_id` | path | Int | R | `id` of the selected room; `?? 0` when nil |

**Response:** raw `UserContractOrEstimateRoomDetailModel` = `{ success, status, data: UserContractOrEstimateRoomDetail }` (§5.7).

---

### 3.31 Service Category Type List

```
GET .../serviceCategoryTypeList/{service_category_id}
Content-Type: application/json
Authorization: Bearer <token>
```
**Stack B** — `ServiceCategoryTypeModel.getServiceListApi` (`ServiceCategoryTypeModel.swift:14-26`)

| Parameter | In | Type | Req. | Notes |
|---|---|---|---|---|
| `service_category_id` | path | Int | R | from `RoomServiceDetail.service_category_id`; `?? 0` when nil |

**Response:** raw `ServiceCategoryModel` = `{ success: Bool, status: Int, message: String, data: [ServiceCategory] }`.

> ⚠️ `ServiceCategoryModel` and `ServiceCategory` are the **only non-optional models in the codebase** (`ServiceCategoryModel.swift`). If the server omits any of `success`, `status`, `message`, `data`, or any of `ServiceCategory.{id,name,price}`, iOS decoding fails outright and the screen silently shows nothing. Android should decode these defensively.

The response is fetched into `viewModel.serviceCategoryData` but the AddDemolition UI renders entirely from the data passed in through navigation — see §6.20.

---

### 3.32 Draft Estimate Data *(dead)*

```
GET .../getDraftEstimateData
```
`DraftEstimateDataModel.getDraftEstimateDataApi` (`EstimateModel.swift:18-32`) has no call sites. Response type `NewEstimateModel` = `{ success, status, message, data: EstimateData }`. Skip on Android.

---

## 4. Response Envelope & Response Handling

### 4.1 The generic envelope (Stack A)

```swift
// Extension/APIResponse.swift:9-18
struct APIResponse<T: Codable>: Codable{
    var responseCode:Int?
    var status: Int?
    var success:Bool?
    var total:String?
    var message: String?
    var responseMessage:String?
    var responseData: T?
    var data: T?
}
```

Kotlin equivalent:

```kotlin
data class ApiResponse<T>(
    val responseCode: Int? = null,
    val status: Int? = null,
    val success: Boolean? = null,
    val total: String? = null,          // note: String, not Int
    val message: String? = null,
    val responseMessage: String? = null,
    val responseData: T? = null,
    val data: T? = null
)
```

**Only `status`, `message` and `data` are ever read by the app.** `responseCode`, `success`, `total`, `responseMessage` and `responseData` are declared for tolerance but unused. Every field is optional — the decoder must not fail on a missing key.

### 4.2 Success determination

```
if (body.status == 200) { success path } else { showBanner(body.message) }
```

**The HTTP status code is not what gates success — the `status` field inside the JSON body is.** This is uniform across every Stack A call site.

Special cases:
- `status == 404` on `getSignature` / `getSignatureAPI` → **silent**, render the empty state (§3.16).
- `status == 404` on `signup` → banner *"User not found"* (`AuthVM.swift:72-73`).
- `status == 404` on `checkPhoneNumber` → banner with server `message`, button re-enabled.

### 4.3 Transport-level error handling — **differs by helper**

| Helper | `.validate()`? | Consequence for a non-2xx HTTP response |
|---|---|---|
| `request()` / `delete()` | **yes** | Alamofire fails before decoding → the server's `message` is **lost**; the user sees a generic error string instead |
| `FormDataRequest()` | **no** | The body is decoded regardless of HTTP status → the server's `message` reaches the user |

So a 422 validation error is surfaced meaningfully on `login`/`signup`/`updateProfile` (multipart), but is reduced to a generic message on the GET endpoints. **Recommendation for Android: always decode the body and prefer `body.message` when present, on every endpoint.** That is strictly better than iOS and matches iOS behaviour wherever iOS shows anything useful.

### 4.4 `401 Unauthorized` — global session-expiry handling

Implemented identically in all four transport paths (`NetworkAdapter.swift:64-69, 109-113, 180-186`; `AFWrapperClass.swift:30-38, 329-336`):

1. Clear the stored token (`DataManager.token = nil` / `clearUserSession()`).
2. Reset the window root to the Login screen.
3. Show a banner with the server's `message`, defaulting to **"Session expired. Please log in again."**

**Android equivalent:** an OkHttp `Authenticator`/`Interceptor` that clears the token, finishes the activity stack and launches Login with `CLEAR_TASK | NEW_TASK`, then surfaces the message.

> Note: `clearUserSession()` preserves the saved email/password when **Remember Me** is on (`DataManager.swift:144-156`).

### 4.5 Error-message sanitisation

Both ViewModels pass failures through `friendlyMessage(_:)` (`AuthVM.swift:260-269`, `LTLCViewVM.swift:45-54`). If the raw string contains any of `URLSessionTask failed`, `DecodingError`, `AFError`, `keyNotFound`, `typeMismatch`, it is replaced with **"Something went wrong"**. Raw framework errors must never reach the UI.

`LTLCVM.handleFailure` (`LTLCViewVM.swift:56-64`) adds two more rules:
- contains `"Response could not be decoded"` → *"Something went wrong with server. Please try again later or with a different internet connection."*
- contains `"Response status code was unacceptable: 404."` → **show nothing at all** (silently swallowed)
- otherwise → banner with the error text

### 4.6 Offline handling

`AFWrapperClass` checks `NetworkReachabilityManager.isReachable` before every request and fails fast with code `-2` / *"No Internet Connection"*. `APIService` (Stack A) does **not** pre-check reachability.

`NetworkMonitor` broadcasts a `.networkStatusChanged` notification; any screen that opts in via `startObservingNetworkQuality()` shows a *"Connection Issue"* alert — either *"No internet connection. Please check your network and try again."* or, on a slow link, *"Your connection is too slow. Please check your network signal and try again."* **Only `NewEstimateVC` currently opts in** (`NewEstimateVC.swift:70,75`).

### 4.7 Loading indicator

Stack A shows a blocking `SVProgressHUD` (black mask) for the duration of the request when `showLoader: true` (the default). Calls made with `showLoader: false`:
- `checkPhoneNumber` (§3.5)
- debounced search on `getAllUserContractOrEstimate`
- the post-payment silent refresh in ContractEstimateVC

Stack B uses `ActivityIndicator.shared` instead. Android: a blocking modal progress overlay by default; no overlay for debounced search or background refreshes.

---

## 5. Data Models / Response Schemas

All fields are optional unless explicitly marked. iOS uses exact snake_case key matching — **no** `convertFromSnakeCase` strategy is configured, so Android must use `@SerializedName`/`@Json` with these exact keys.

---

### 5.0 API → Parsing Model Map (master table)

Every network call in the app and the exact type it is decoded into. `T` is the generic argument passed at the call site; the **wire shape** column shows what the parser actually sees.

> For the **full struct body, Kotlin data class and a sample JSON response** of each endpoint, see [Appendix C](#appendix-c--per-api-model-contract-verbatim-swift-structs). This table is the index; Appendix C is the detail.

**Envelope column:** `✔` = wrapped in `APIResponse<T>` (§4.1), so the payload is at `data`. `✖ raw` = decoded as a standalone top-level model with its own `success`/`status`/`message`/`data` keys — **no** `APIResponse` wrapper.

| # | Endpoint | Transport | Decode type at call site | Wire shape parsed | Env. | Stored in | Callback fired | Call site |
|---|---|---|---|---|---|---|---|---|
| 1 | `login` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `AuthVM.registerData`; `auth_token` → Keychain | `success()` | `AuthVM.swift:40` |
| 2 | `signup` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `AuthVM.registerData`; `auth_token` → Keychain | `success()` | `AuthVM.swift:62` |
| 3 | `appleLogin` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `registerData`, token, `profileImage`, `userName` | `appleLoginSuccess()` | `AuthVM.swift:206` |
| 4 | `googleLogin` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `registerData`, token, `profileImage`, `userName` | `googleLoginSuccess()` | `AuthVM.swift:233` |
| 5 | `checkPhoneNumber` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status` is read* | `success()` | `AuthVM.swift:87` |
| 6 | `forgetPassword` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status`/`message`* | `success()` | `AuthVM.swift:121` |
| 7 | `logout` | JSON | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — clears local session* | `success()` | `AuthVM.swift:163` |
| 8 | `deleteAccount` | JSON DELETE | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — clears local session* | `success()` | `AuthVM.swift:186` |
| 9 | `companySize` *(dead)* | GET | `[ServiceCategory].self` | `APIResponse<[ServiceCategory]>` | ✔ | `AuthVM.serviceCategoryData` | `getProfileData()` | `AuthVM.swift:142` |
| 10 | `getProfile` | GET | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `LTLCVM.profileData` | `success()` | `LTLCViewVM.swift:364` |
| 11 | `updateProfile` | multipart + file | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `LTLCVM.profileData` | `success()` | `LTLCViewVM.swift:384` |
| 12 | `companySize` *(dead)* | GET | `[ServiceCategory].self` | `APIResponse<[ServiceCategory]>` | ✔ | `LTLCVM.serviceCategoryData` | `getProfileData()` | `LTLCViewVM.swift:403` |
| 13 | `changePassword` | JSON | **none — no model at all** | `[String: Any]` dictionary | ✖ | *nothing* — reads `["status"]`, `["message"]` | `success()` | `LTLCViewVM.swift:459` |
| 14 | `getAllUserContractOrEstimate` | GET | `[getAllUserContractOrEstimateData].self` | `APIResponse<[getAllUserContractOrEstimateData]>` | ✔ | `contractOrEstimateList` | `getContractData()` | `LTLCViewVM.swift:482` |
| 15 | `getAllUserContractOrEstimateDetail/{id}` | GET | `getAllUserContractDetailData.self` | `APIResponse<getAllUserContractDetailData>` | ✔ | `contractDetailData` | `getContractDetailData()` | `LTLCViewVM.swift:501` |
| 16 | `getUserEstimateOrContractInvoiceDetail/{id}` | GET | `InVoiceDetailData.self` | `APIResponse<InVoiceDetailData>` | ✔ | `contractInvoiceDetailData` | `success()` | `LTLCViewVM.swift:520` |
| 17a | `getSignature` | GET | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `LTLCVM.profileData` (reads `file_url`) | `success()` | `LTLCViewVM.swift:88` |
| 17b | `getSignature` | GET | `SignatureData.self` | `APIResponse<SignatureData>` | ✔ | `LTLCVM.signatureData` (reads `id`, `file_url`) | `success()` | `LTLCViewVM.swift:150` |
| 18 | `addSignature` | multipart + file | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `signatureID` = `data.id`; `newprofileData` | `getContractData()` | `LTLCViewVM.swift:109` |
| 19 | `addSignatureOnContractAgreement` | multipart + file | `SignatureData.self` | `APIResponse<SignatureData>` | ✔ | *nothing — only `message`* | `getSignature()` | `LTLCViewVM.swift:131` |
| 20 | `addSignatureToOrder` *(dead)* | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | `signatureID` = `data.id` | `getSignature()` | `LTLCViewVM.swift:69` |
| 21 | `getAllUserInvoices` | GET | `[InvoiceListData].self` | `APIResponse<[InvoiceListData]>` | ✔ | `invoiceList` | `success()` | `LTLCViewVM.swift:173` |
| 22 | `getUserInvoiceDetail/{id}` | GET | `InvoiceDetailData.self` | `APIResponse<InvoiceDetailData>` | ✔ | `invoiceDetail` | `success()` | `LTLCViewVM.swift:192` |
| 23 | `getAllUserOrders` | GET | `[InvoiceListData].self` | `APIResponse<[InvoiceListData]>` | ✔ | `orderList` | `success()` | `LTLCViewVM.swift:213` |
| 24 | `getUserOrderDetail/{id}` | GET | `InvoiceDetailData.self` | `APIResponse<InvoiceDetailData>` | ✔ | `orderDetail` | **`getContractDetailData()`** | `LTLCViewVM.swift:232` |
| 25 | `stax/chargeCustomer` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status`* | `getSignature()` | `LTLCViewVM.swift:290`, `:308` |
| 26 | `stax/getUserCards` | GET | `[cardArrData].self` | `APIResponse<[cardArrData]>` | ✔ | `cardList` | `success()` | `LTLCViewVM.swift:253` |
| 27 | `stax/addCard` | multipart | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status`* | `success()` | `LTLCViewVM.swift:272` |
| 28 | `stax/deleteCard/{id}` | DELETE | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status`* | `getContractDetailData()` | `LTLCViewVM.swift:326` |
| 29 | `stax/createCustomer` | JSON | `AuthData.self` | `APIResponse<AuthData>` | ✔ | *nothing — only `status`* | `getContractData()` | `LTLCViewVM.swift:344` |
| 30 | `getAllItems/{code}/{svc}` | GET (Stack B) | `EstimatedListModel.self` | `EstimatedListModel` | ✖ raw | `DraftEstimateDataModel.estimateList` | completion closure | `EstimateModel.swift:41` |
| 31 | `getUserContractOrEstimateRoomDetail/{id}` | GET (Stack B) | `UserContractOrEstimateRoomDetailModel.self` | `UserContractOrEstimateRoomDetailModel` | ✖ raw | `userContractOrEstimateRoomDetailData` | completion closure | `RoomDetailViewModel.swift:32` |
| 32 | `serviceCategoryTypeList/{id}` | GET (Stack B) | `ServiceCategoryModel.self` | `ServiceCategoryModel` | ✖ raw | `ServiceCategoryTypeModel.serviceCategoryData` | completion closure | `ServiceCategoryTypeModel.swift:16` |
| 33 | `getDraftEstimateData` *(dead)* | GET (Stack B) | `NewEstimateModel.self` | `NewEstimateModel` | ✖ raw | `roomData`, `roomListData`, `uniqueCode`, `estimateData` | completion closure | `EstimateModel.swift:19` |

#### 5.0.1 Model → endpoints (reverse index)

| Model | Used to parse |
|---|---|
| `AuthData` | **17 endpoints** — #1–8, 10, 11, 17a, 18, 20, 25, 27, 28, 29 |
| `SignatureData` | #17b, #19 |
| `ServiceCategory` (as `[ServiceCategory]`) | #9, #12 *(both dead)* |
| `getAllUserContractOrEstimateData` (as array) | #14 |
| `getAllUserContractDetailData` | #15 |
| `InVoiceDetailData` | #16 |
| `InvoiceListData` (as array) | #21, #23 — **one model, two endpoints** |
| `InvoiceDetailData` | #22, #24 — **one model, two endpoints** |
| `cardArrData` (as array) | #26 |
| `EstimatedListModel` | #30 (raw) |
| `UserContractOrEstimateRoomDetailModel` | #31 (raw) |
| `ServiceCategoryModel` | #32 (raw) |
| `NewEstimateModel` | #33 (raw, dead) |
| *(no model)* | #13 `changePassword` — raw dictionary |

#### 5.0.2 ⚠️ `AuthData` is used as a catch-all decode type

**17 of the 33 calls decode into `AuthData`**, but for 10 of them the server almost certainly does not return a user object — `logout`, `deleteAccount`, `forgetPassword`, `checkPhoneNumber`, `chargeCustomer`, `addCard`, `deleteCard`, `createCustomer`, and both `companySize` variants read **nothing** from `data`; only `status` and `message` are used.

This works on iOS only because **every property of `AuthData` is optional**, so `JSONDecoder` succeeds no matter what `data` actually contains (including `null`, `[]`, or an unrelated object).

**Recommendation for Android:** do **not** copy this. Use a dedicated no-payload type for those calls:

```kotlin
// For endpoints where only status/message matter (#5, 6, 7, 8, 25, 27, 28, 29)
suspend fun logout(): ApiResponse<Unit?>
```

Gson/Moshi are stricter than `JSONDecoder` about type mismatches — declaring `ApiResponse<AuthData>` for an endpoint that returns `"data": []` will throw on Gson where Swift silently yields `nil`. Using `Unit?`/`JsonElement?` avoids a class of crashes iOS never sees.

#### 5.0.3 Same endpoint, two decode types

`getSignature` (#17a / #17b) is parsed as `AuthData` on some screens and `SignatureData` on others. `SignatureData` is `{ id, user_id, file_path, file_url }` — a strict subset of fields `AuthData` also declares. **Android needs only one model** covering those four fields; both call sites read only `id` and `file_url`.

#### 5.0.4 Raw vs. enveloped — the four Stack B endpoints

Endpoints #30–#33 are **not** wrapped in `APIResponse<T>`. Their models declare their own top-level keys:

```swift
struct EstimatedListModel:Codable{
    var success:Bool?
    var status:Int?
    var message:String?
    var data:[EstimatedListData]?
}

struct ServiceCategoryModel: Codable {
    let success: Bool
    let status: Int
    let message: String
    let data: [ServiceCategory]
}

struct UserContractOrEstimateRoomDetailModel: Codable{
    let success: Bool?
    let status: Int?
//    let message: String
    let data: UserContractOrEstimateRoomDetail?
}

struct NewEstimateModel: Codable {
    let success: Bool?
    let status: Int?
    let message: String?
    let data: EstimateData?
}
```

The shape is effectively identical to `APIResponse<T>`, so on Android you can reuse the same generic `ApiResponse<T>` for all four — just note that `UserContractOrEstimateRoomDetailModel` has **no `message` field** (it is commented out at `RoomDetailModel.swift:13`), and `ServiceCategoryModel` is the one place iOS uses non-optionals (§3.31).

Also note Stack B does **not** check the body's `status` — `AFWrapperClass.handleResponse` decodes on HTTP `200` and hands the model straight to the success closure (`AFWrapperClass.swift:315-327`). So for #30–#33 the gate is the **HTTP** status, not `body.status`. This is the one place where §4.2's rule does not apply.

---

### 5.1 `AuthData` — returned by login, signup, SSO, getProfile, addSignature, and most POST responses

| Field | Type | Notes |
|---|---|---|
| `id` | Int | |
| `organization_id` | Int | |
| `role` | String | `client` / `organization` |
| `username` | String | |
| `first_name`, `last_name` | String | |
| `email` | String | |
| `email_verified_at` | String | |
| `country_code`, `phone_number` | String | |
| `company_name` | String | |
| `company_registration_number` | String | |
| `company_size_id` | Int | |
| `apple_token`, `google_token` | String | non-empty ⇒ SSO account ⇒ hide Change Password |
| `mobile_verified` | Bool | |
| `verification_link` | String | |
| `status` | Bool | |
| `auth_token` | String | **Bearer token — persisted to Keychain** |
| `company_size` | String | |
| `is_signup` | Bool | `true` ⇒ SSO user must complete signup |
| `profile_photo_url` | String | avatar URL |
| `file_path`, `file_url` | String | used as the signature URL by `getSignature` |

### 5.2 `ServiceCategory` — `companySize`, `serviceCategoryTypeList`

| Field | Type | Optional? |
|---|---|---|
| `id` | Int | **required** |
| `name` | String | **required** |
| `price` | String | **required** |

### 5.3 `getAllUserContractOrEstimateData` (list) / `getAllUserContractDetailData` (detail)

**List element:**
`id`(Int), `unique_code`, `organization_name`, `phone_number`, `client_user_type`, `company_name`, `company_registration_number`, `name`, `job_name`, `estimate_date`, `estimate_type`, `estimate_type_id`(Int), `total_amount`, `invoice_count`(Int), `is_pay_button`(Bool), `payment_status`(String)

**Detail object:**
`id`, `unique_code`, `user_id`, `estimate_type_id`, `contact_id`, `authorized_signature_id`, `contract_agreement_id`, `coupon_code_id`, `contract_signature_id` (all Int); `coupon_code`, `coupon_code_price`, `discount`, `tax_amount`, `notes`, `grand_total`, `job_name`, `company_name`, `alt_company_name`, `phone_number`, `email`, `project_address`, `project_city_state`, `zip_code`, `rooms_total`, `discount_amount`, `coupon_amount` (all String); `sales_tax_included` (Int, `1` = yes); `status`, `payment_status` (Int, `1` = fully paid); `agreement_signed`, `authorized_signed` (Bool); plus nested:

- `estimate_type`: `{ id, name }`
- `authorized_signature`: `{ id, user_id, file_path, file_url }`
- `contact`: `ContactData` — `id`, `date`, `user_type_id`, `first_name`, `last_name`, `contact_number`, `country_code`, `alt_contact_number`, `alt_country_code`, `email`, `alt_email`, `user_type`, `project_address`, `project_city_state`, `zip_code`, `additional_address`(Int), `alt_project_address`, `alt_project_city_state`, `alt_zip_code`, `status_id`, `notes`, `status`, `files: [filesArrData]`
- `agreement`: `{ id, name, payment_terms, sale_terms, preliminary_notice, fairness_agreement, next_step }` — **the five text fields contain HTML** and are rendered as attributed text (§6.15)
- `rooms`: `[{ id, service_id, name }]`
- `room_items`: `[{ service_id, name, items }]`

### 5.4 `InVoiceDetailData` — `getUserEstimateOrContractInvoiceDetail`

`id`, `unique_code`, `organization_name`, `company_name`, `company_registration_number`, `name`, `job_name`, `estimate_date`, `estimate_type`, `estimate_type_id`, `invoice_date`, `invoice_count`, `total_amount`, `phone_number`, and
`invoices: [{ invoice_no: Int, invoice_id: Int, amount: String, payment_status: String, is_pay_button: Bool }]`

### 5.5 `InvoiceListData` — used by **both** `getAllUserInvoices` and `getAllUserOrders`

`id`(Int), `contract_id`, `order_id`, `client_name`, `client_job_name`, `order_date`, `phone_number`, `client_contact_number`, `organization_company_name`, `organization_company_contact_number`, `date`, `client_user_type`, `total_amount`, `is_pay_button`(Bool), `payment_status`(String)

### 5.6 `InvoiceDetailData` — `getUserInvoiceDetail` and `getUserOrderDetail`

`id`, `contract_id`, `order_id`, `name`, `country_code`, `phone_number`, `company_name`, `full_phone`, `address`, `job_name`, `amount`, `total_price`, `notes` (String unless noted); `payment_status`(Int), `status`(Int), `is_paid`(Int), `user_id`(Int), `contact_id`(Int), `estimate_and_contract_id`(Int);
`signature`: `{ id, user_id, file_path, file_url }`; `contact`: `FullDetailData` (same shape as `ContactData` plus `job_name`); `files: [filesArrData]`

**Paid-state flags differ between the two variants:**
- Invoice mode → `is_paid == 0` ⇒ show Pay button
- Order mode → `payment_status != 1` ⇒ show Pay button

### 5.7 `UserContractOrEstimateRoomDetail` — `getUserContractOrEstimateRoomDetail`

`id`, `room_id`, `estimate_and_contract_id`, `service_id` (Int); `code`, `coupon_code`, `description`, `other`, `room_name`, `service_name`, `grand_total`, `subtotal`, `code_discount`, `coupon_discount`, `total` (String);
`room_service_categories: [RoomServiceDetail]`

**`RoomServiceDetail`:** `id`, `estimate_and_contract_id`, `estimate_and_contract_room_id`, `service_id`, `service_category_id` (Int); `service_name`, `category_name` (String); `formFields: FormData`; `room_service_category_details: [RoomServiceCategoryDetails]`

**`FormData`** (drives dynamic form rendering — note these keys are **camelCase**, unlike the rest of the API):
`mainTitle`, `mainPrice`, `mainQuantity`, `mainTotalPrice`, `mainNotes`, `mainDropdown` (String labels); `hasDependent`, `isDropdown`, `hasMultiple` (Bool); `dropdown_value` (String — snake_case, mixed convention); `hasDependentTitle` (String); `extraFields: [ExtraField]`; `multipleFieldsTitle: [ExtraField]`

**`ExtraField`:** `{ fieldName, id, name }`

**`RoomServiceCategoryDetails`:** `id`, `estimate_and_contract_room_service_category_id`, `service_category_id`, `service_category_type_id`, `has_dependent_title_id`, `quantity` (Int); `has_dependent_title`, `unit_of_measure`, `base_price`, `dropdown_value`, `total_price`, `notes`, `price`, `category_name`, `category_type` (String); `has_multiple` (Bool); `files: [Files]`; `picture_catalog: { id, file_path, url }`; `extra_field_data: [ExtraField]`; `multiple_fields: [MultipleFieldData]`

**`MultipleFieldData`:** `{ id, name, field_id, field_name, field_value_id, field_value, unit_of_measure }`
**`Files`:** `{ id, file_path, file_type, file_url }`
**`filesArrData`:** `{ id, type, object_id, file_url, file_path, file_type, user_id, date, time, description }`

### 5.8 `cardArrData` — `stax/getUserCards`

`card_id`, `nickname`, `person_name`, `card_type`, `card_last_four`, `card_exp` (String); `is_default` (Int)

### 5.9 Models declared but never used for parsing

These `Codable` types exist in the iOS source but no API response is ever decoded into them. **Do not create Android equivalents.**

| Model | File | Why it exists |
|---|---|---|
| `GetSignatureModel` | `LTLCModel.swift:171` | A hand-rolled `{ success, status, message, data: SignatureData }` envelope, superseded by `APIResponse<SignatureData>`. Zero references. |
| `SignUpAuthData` | `AuthModel.swift:38` | **Not a response model** — a local form-state carrier passed from SignUpVC to VerificationCodeVC (`SignUpVC.swift:108-119`). Never decoded from or encoded to the network. |
| `EstimateData`, `RoomData`, `RoomListData` | `NewEstimateModel.swift:15-61` | Reachable only through `NewEstimateModel` (#33, dead) — except `RoomData`, which **is** live as `EstimatedListData.rooms` in #30. |
| `NewEstimateModel` | `NewEstimateModel.swift:8` | Response type of the dead `getDraftEstimateData` (#33). |
| `LoginRequest` | `AFWrapperClass.swift:427` | An `Encodable` login struct (`email`, `device_token`, `password`, `time_zone`, `device_type: Int`) that is **never instantiated**. The live login uses `AuthParam` with `device_type` as a **String** — do not follow `LoginRequest`'s `Int`. |
| `RoomDetailModel` | *does not exist* | Referenced at `RoomDetailViewModel.swift:19` inside commented-out code; no such type is declared anywhere, which is why that call is commented out. |

> ⚠️ `LoginRequest` is a trap: it declares `device_type: Int` and a `time_zone` field. Neither matches the actual `login` request (§3.1), which sends `device_type` as the **string** `"ios"` and no `time_zone` at all.

---

## 6. Screen-by-Screen Mapping

27 screens. Each entry lists the APIs it fires, the exact trigger, and the resulting UI behaviour.

### 6.1 LoginVC — `AuthModule/View/Login/LoginVC.swift`
**Entry point** when no token is stored (`SceneDelegate.setInitialVC`).

| API | Trigger |
|---|---|
| `login` | Tap **Sign In** |
| `googleLogin` | Tap Google button → GIDSignIn completes |
| `appleLogin` | Tap Apple button → `ASAuthorizationController` completes |

**Behaviour**
- On appear, restores saved email/password from Keychain **only if Remember Me was previously on**.
- Remember Me checkbox toggles `checked`/`uncheckIcon` images; the value is persisted on successful login.
- `login` success → persist or clear credentials → push HomeVC.
- SSO success → `is_signup == true` ? push SignUpVC pre-filled with the returned `AuthData` : push HomeVC.
- On failure the Sign In button is re-enabled.

### 6.2 SignUpVC — `AuthModule/View/SignUp/SignUpVC.swift`

| API | Trigger |
|---|---|
| `checkPhoneNumber` | Tap **Sign Up**, after all local validation passes and the terms checkbox is checked |

**Behaviour**
- Country picker (SKCountryPicker) defaults to **US / +1**; changing the country clears the phone field.
- The Sign Up button is disabled for the duration of the request and re-enabled in every response branch.
- If `appleData`/`googleData` were passed in, email is pre-filled and the matching token is added to the request.
- **`checkPhoneNumber` returning 200 does not create the account** — it starts Firebase phone verification (`AuthManager.startAuth`) and pushes VerificationCodeVC carrying `signupData`.
- The terms label is tappable: *"Terms of conditions"* and *"Privacy Policy"* open the corresponding web URLs.

### 6.3 VerificationCodeVC — `AuthModule/View/VerificationCode/VerificationCodeVC.swift`

| API | Trigger |
|---|---|
| `signup` | Tap **Submit** → Firebase `verifyCode` succeeds |

**Behaviour**
- Six single-character OTP fields with auto-advance and backspace-retreat.
- 30-second resend countdown (`MM:SS`); **Resend** is disabled until it expires, then clears all fields and re-sends via Firebase.
- All six fields must be non-empty or → *"Please Fill OTP"*.
- Firebase failure → *"Invalid otp. Please check and try again"*; the `signup` API is **not** called.
- Success → after 0.8 s, reset the window root to LoginVC (the user logs in manually).

### 6.4 ForgotPasswordVC

| API | Trigger |
|---|---|
| `forgetPassword` | Tap **Submit** |

Success → banner with server message → pop back after 0.3 s.

### 6.5 HomeVC — `AfterAuth/View/Home/View/HomeVC.swift`
**Entry point** when a token is stored.

| API | Trigger |
|---|---|
| `getProfile` | `viewWillAppear` (every appearance) |

**Behaviour**
- Avatar loaded from `profile_photo_url` (SDWebImage, `placeholder` fallback), circular-cropped. Tapping it pushes ProfileVC.
- Greeting: `"Hi, {username} 👋🏻"` plus a time-based line — *Good Morning* (05:00–11:59), *Good Afternoon* (12:00–16:59), *Good Evening* (17:00–21:59), *Good Night* (otherwise), suffixed with *" Welcome Back!"*.
- Static 3-row menu: **Contract & Estimate** → ContractEstimateVC, **Invoices** → InvoicesVC, **Change Orders** → OrdersVC.
- The interactive back-swipe is disabled while this screen is visible.
- The ViewModel is created once in `viewDidLoad` (deliberately, to avoid duplicate requests).

### 6.6 ProfileVC

| API | Trigger |
|---|---|
| `getProfile` | `viewDidLoad`, and again via the global `updateSetProfile` closure after EditProfileVC saves |

**Behaviour**
- Shows avatar, username, email.
- **Change Password row is hidden when `google_token` or `apple_token` is non-empty.**
- Navigation: Edit Profile (passes the loaded `AuthData`), Add Signature → SignatureVC, About App, Change Password, Terms (web), Privacy Policy (web), Delete Account → DeletePopUpVC(`.deleteAccount`), Logout → DeletePopUpVC(`.logout`).

### 6.7 EditProfileVC

| API | Trigger |
|---|---|
| `updateProfile` | Tap **Save**, after username validation |

**Behaviour**
- Pre-filled from the `AuthData` passed in; the country flag is resolved from `country_code`.
- Avatar: action sheet → **Camera** (with `AVCaptureDevice` permission flow and a *"Camera Permission Required"* → Open Settings alert on denial) or **Gallery**. `allowsEditing = true`.
- Changing the country clears the phone field.
- Success → pop back, then fire `updateSetProfile?()` so ProfileVC refreshes.

### 6.8 ChangePassowordVC

| API | Trigger |
|---|---|
| `changePassword` | Tap **Save** |

Spaces are blocked in all three fields. Validation runs in the ViewModel (§3.11). Success → pop back.

### 6.9 DeletePopUpVC (modal)

| API | Trigger |
|---|---|
| `logout` | `action == .logout` → **Yes** |
| `deleteAccount` | `action == .deleteAccount` → **Yes** |

Title/description/icon switch on `action`. Either success resets the window root to LoginVC. **No** — dismiss only.

### 6.10 SignatureVC

| API | Trigger |
|---|---|
| `getSignature` | `viewDidLoad` |

The image view starts hidden and is revealed once a signature loads (downloaded from `file_url` via `URLSession`). **Add Your Signature** presents SignaturePopUpVC; **Done** pops back.

### 6.11 SignaturePopUpVC (full-screen overlay)

| API | Trigger |
|---|---|
| `getSignature` | `viewDidLoad` — pre-loads any existing signature into the canvas |
| `addSignature` | Tap **Done**, only if the canvas is non-empty |

`YPDrawSignatureView` canvas. On success the popup dismisses and notifies its delegate with the new signature id. ✕ dismisses without saving.

### 6.12 AboutAppVC
Static screen. **No API calls.**

### 6.13 ContractEstimateVC

| API | Trigger |
|---|---|
| `getAllUserContractOrEstimate` | `viewWillAppear` (loader); keystroke, 0.6 s debounce (no loader); Return key (no loader); post-payment refresh (no loader) |
| `stax/chargeCustomer` | Tap **Pay** on a row |
| `getUserEstimateOrContractInvoiceDetail` | Tap the **invoice count** button → InvoiceDetailPopUpVC |

**Behaviour**
- Collapsible search: tapping search hides the header (height → 0) and shows the search bar pinned above the keyboard; dismissing the keyboard restores the header and **clears the search text**.
- The search timer is invalidated in `viewWillDisappear`.
- Empty list → *"No data found"*, table hidden.
- Row cell (`ContractTVC.contractDataUpdate`): `#{unique_code}`, `${total_amount}` (`"$0"` when nil), `payment_status` coloured orange for *Pending* / green for *Paid* / dark grey otherwise; Pay hidden only when *Paid*; invoice count pluralised (*"1 Invoice"* / *"N Invoices"*, and the row + button are hidden when the count is 0); `"Phone Number:{phone_number}"`.
- Row tap → NewEstimateVC with the row `id`.
- `IQKeyboardManager` is disabled while this screen is visible.

### 6.14 NewEstimateVC (Contract / Estimate detail)

| API | Trigger |
|---|---|
| `getAllUserContractOrEstimateDetail/{id}` | `viewDidLoad` **and** `viewWillAppear` |
| `stax/chargeCustomer` | Tap **Submit / Mark as Paid** |

**Behaviour**
- Populates ~15 read-only fields; currency fields are prefixed `$` with a `"0"` fallback; `sales_tax_included == 1` renders as *"Yes"*, else *"No"*.
- The signature field shows the authorised-signature image loaded from `authorized_signature.file_url`.
- **Submit button state (`NewEstimateVC.swift:129-142`):**
  - `payment_status == 1` → button **hidden**
  - signature URL non-empty **and** `agreement_signed` → visible, title *"Mark as Paid"*
  - otherwise → visible, title *"Mark as Paid"*
- The five "Signed" badges are shown only when `agreement_signed == true`.
- The project-type table auto-sizes via a KVO observation on `contentSize`; row tap → EstimateListUserVC with `service_id` + `unique_code`.
- The five agreement buttons each present PaymentTermsVC with the corresponding `TermsType` and a `signatureBool` of `"Signed"` / `""`; the sheet's `signatureUpdate` closure re-fires the detail API on dismiss.
- **Add Contact Details** pushes AddContactDetails with the loaded detail object.
- This is the **only** screen that subscribes to network-quality alerts.

### 6.15 PaymentTermsVC (bottom sheet — 5 variants)

| API | Trigger |
|---|---|
| `getSignature` (as `SignatureData`) | `viewDidLoad` |
| `addSignatureOnContractAgreement` | Tap **Done**, when `signatureBool != "Signed"` |

**Behaviour**
- One screen, five `TermsType` modes, each mapping a title to an HTML field of `agreement`:

| `type` | Title | HTML field |
|---|---|---|
| `.payment` | Payment Terms | `payment_terms` |
| `.saleTerms` | Terms and Conditions of Sale | `sale_terms` |
| `.preliminaryNotice` | 20-Day Preliminary Notice | `preliminary_notice` |
| `.fairness` | Fairness Agreement | `fairness_agreement` |
| `.nextStep` | Next Steps | `next_step` |

- The body is parsed as **HTML** into attributed text, falling back to the raw string if parsing fails. Android: `HtmlCompat.fromHtml(...)`.
- If a signature already exists it is downloaded from `file_url`, drawn into the canvas, and the canvas is made **non-editable**.
- **Done** when already signed → dismiss without any API call.
- No signature available → *"Signature is required"*.
- Success → dismiss → parent re-fetches the contract detail.

### 6.16 AddContactDetails
Read-only form populated from the `getAllUserContractDetailData` passed in. **No API calls.**

### 6.17 InvoiceDetailPopUpVC (modal, pan-to-dismiss)

| API | Trigger |
|---|---|
| `getUserEstimateOrContractInvoiceDetail/{id}` | `viewDidLoad` |
| `stax/chargeCustomer` | Tap **Pay** on an invoice line |

**Behaviour**
- Header: `#{unique_code}`, `company_name`, `invoice_date`, `estimate_type`, `${total_amount}`, `phone_number`.
- Each line: serial `invoice_no` (falling back to row index + 1), `${amount}`; `payment_status == "paid"` (case-insensitive) → green *"Paid"* and Pay hidden; otherwise the status label is hidden and Pay visibility follows `is_pay_button`.
- Table height auto-sizes via KVO on `contentSize`.
- Payment success → dismiss the popup.

### 6.18 EstimateListUserVC

| API | Trigger |
|---|---|
| `getAllItems/{unique_code}/{service_id}` | `viewDidLoad` |

Header = `estimateList.first?.name`. Rows render `room_name`, `amount`, `"Description: {description}"` (with `"N/A"` fallback), `other`. Row tap → CombineDataVC with the room `id`.

### 6.19 CombineDataVC (Room detail)

| API | Trigger |
|---|---|
| `getUserContractOrEstimateRoomDetail/{room_id}` | `viewDidLoad` |

**Behaviour**
- Title = `service_name`; fields = `code`, `room_name`, `description`, `other`, `coupon_code`, `${grand_total}`.
- **Description** and **Other** are tap-to-expand: they open NoteVC as a read-only sheet.
- Nested tables: outer = `room_service_categories`; rows whose `room_service_category_details` is empty get **height 0** (hidden). Both table heights are recomputed dynamically.
- Inner-cell tap → AddDemolitionVC sheet, passing `categoryData`, `roomserviceCategoryData` and `service_category_id`.

### 6.20 AddDemolitionVC (dynamic form sheet)

| API | Trigger |
|---|---|
| `serviceCategoryTypeList/{service_category_id}` | `viewDidLoad` |

> The API result is stored but **not rendered** — the form is built entirely from the `categoryData` / `roomserviceCategoryData` objects passed in through navigation. Treat this call as a no-op fetch; Android may omit it, but keeping it preserves parity.

**Dynamic form rules (`formFields`):**
- Field **labels** come from `mainTitle`, `mainPrice`, `mainQuantity`, `mainTotalPrice`, `mainNotes`, `mainDropdown`.
- `isDropdown == true` → show the dropdown row.
- `hasMultiple == true` → hide the single-entry container and show the `multiple_fields` table instead.
- `hasDependent == true` → show the dependent field labelled `hasDependentTitle`, valued `has_dependent_title`.
- `extraFields` non-empty → show the comment field labelled `extraFields.first.fieldName` (default *"Comment"*).

**Value rules (`roomserviceCategoryData`):**
- Quantity = `"{quantity} ({unit_of_measure})"`, or just `"{quantity}"` when the unit is empty.
- Price / total are `$`-prefixed.
- `dropdown_value == "no"` → dropdown shows *"No"* and the notes, price, quantity, total and table sections are **all hidden**. Otherwise *"Yes"* and they are shown (the single-entry container still respects `has_multiple`).

**Attachments:** `files` are downloaded concurrently with `withTaskGroup` and re-sorted to preserve API order; `.pdf` URLs are not downloaded and use the `pdf` placeholder (aspect-fit, red tint). Collection height is 160 when there is at least one file, 0 otherwise.

### 6.21 NoteVC
Read-only text sheet. **No API calls.**

### 6.22 InvoicesVC

| API | Trigger |
|---|---|
| `getAllUserInvoices` | `viewDidLoad`; keystroke (0.6 s debounce); Return key; post-payment refresh |
| `stax/chargeCustomer` | Tap **Pay** on a row |

Same collapsible-search pattern as ContractEstimateVC. Reuses `ContractTVC` with `invoicesStackView` shown and the invoice-count controls hidden. Row tap → InvoicesAnswerVC in `.invoice(id:)` mode. Empty → *no data* label, table hidden.

### 6.23 OrdersVC

| API | Trigger |
|---|---|
| `getAllUserOrders` | `viewDidLoad`; keystroke (0.6 s debounce); Return key; post-payment refresh |
| `stax/chargeCustomer` | Tap **Pay** on a row |

Uses `OrdersTVC`: `#{order_id}`, `client_name`, `payment_status` (orange *pending* / green *paid* / dark grey), `organization_company_name`, `order_date`, `"Phone Number: {client_contact_number}"`, `"$ {total_amount}"`. **Pay visibility is driven by `is_pay_button`** (unlike the contract/invoice cell, which drives it from `payment_status`). Row tap → InvoicesAnswerVC in `.order(id:)` mode.

### 6.24 InvoicesAnswerVC (dual-mode detail)

| API | Trigger |
|---|---|
| `getUserInvoiceDetail/{id}` | `viewDidLoad` when `source == .invoice` |
| `getUserOrderDetail/{id}` | `viewDidLoad` when `source == .order` |
| `addSignature` | via the SignaturePopUpVC it presents |
| `stax/chargeCustomer` | Tap **Pay** |

**Mode differences:**

| | `.invoice` | `.order` |
|---|---|---|
| Title | *"Invoice"* | *"Change Orders"* |
| Hidden sections | "I understand", signature, change-order, total-cost, share | "in relation to", share, amount |
| Visible sections | amount | "I understand", signature |
| Populated by callback | `success()` | `getContractDetailData()` |
| Pay button shown when | `is_paid == 0` | `payment_status != 1` |
| Extra field | `contract_id` → "in relation to" | `order_id`, `total_price` |

**Signature:** when `signature != nil` the signature field shows the remote image and both the button and field become non-interactive; otherwise tapping opens SignaturePopUpVC, and on completion the detail API is re-fetched.

**Attachments:** horizontal collection of `files`; `.pdf` URLs render the `pdf` asset (aspect-fit), others load via SDWebImage (aspect-fill). Height 160 when non-empty, 0 otherwise. Cell size 110 × 160.

### 6.25 PaymentMethodVC ⚠️ *no live navigation path*

| API | Trigger |
|---|---|
| `stax/getUserCards` | `viewWillAppear` |
| `stax/createCustomer` | Tap **Add Card** in the empty state |
| `stax/deleteCard/{card_id}` | Swipe row → **Delete** |
| `stax/chargeCustomer` | Tap **Proceed to Pay** (this is the only path that sends `card_id`) |

**Behaviour**
- Cards present → show the list + Add Card button; empty → show the empty-state view.
- Single-select radio behaviour; `card_id` is captured on selection.
- **Proceed to Pay** validates that a card is selected (*"Please select card"*) and that `paymentId` parses as an `Int` (*"Invalid payment reference. Please go back and try again."*).
- Button title: `"Proceed to Pay ${payAmount}"`.
- Swipe-to-delete does **not** perform a full-swipe action (confirmation tap required).
- Delete success → re-fetch the list. Payment success → pop back.

### 6.26 AddNewCardVC ⚠️ *reachable only from PaymentMethodVC*

| API | Trigger |
|---|---|
| `stax/addCard` | Tap **Save**, after full validation (§3.26) |

Expiry uses a custom month/year picker; the display format is `MM/YYYY` while the API value is `MMYY`. Card number, CVV and ZIP use the phone keypad and dedicated formatters. Success → pop back.

### 6.27 ChangeOrderVC / ChangeOrderPaymntVC
Empty stubs — no outlets beyond a back button, no API calls, and **never instantiated**. Skip on Android.

---

## 7. Client-Side Validation Rules

These run **before** the request and block it. Each shows a top banner (`NotificationAlert`, 2 s, tap to dismiss).

### 7.1 Email
```
[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}
```
Empty → *"Please enter your email address."* · Invalid → *"Please enter a valid email address."*

### 7.2 Password
```
^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[!@#$&*()_+=|<>?{}\[\]~-]).{8,}$
```
Minimum 8 characters, ≥1 uppercase, ≥1 lowercase, ≥1 digit, ≥1 special character.
Signup message: *"Password must be at least 8 characters long and include uppercase, lowercase, number, and special character"*.
Change Password enforces only the ≥8 rule plus the differs/matches checks (§3.11).

### 7.3 Username
```
^[A-Za-z0-9_]{6,}$      // signup
^[A-Za-z0-9_]+$         // edit profile (length checked separately)
```
| Condition | Message |
|---|---|
| empty | Please enter username |
| < 6 chars | Username must be minimum 6 characters long |
| contains a space | Username should not contain spaces |
| fails regex | Username can contain only alphabets, numbers, and underscore |

### 7.4 Signup order of checks (`ExtensionSignup.swift:13-64`)
username → phone (non-empty) → email → password → confirm password → passwords match → terms accepted (*"Please agree to Terms & Conditions"*). First failure wins.

### 7.5 Card (AddNewCardVC)
See §3.26 for the full ordered list and exact messages.

### 7.6 Payment-terms signature
No drawn or existing signature → *"Signature is required"*.

### 7.7 OTP
Any of the six boxes empty → *"Please Fill OTP"*. Firebase rejection → *"Invalid otp. Please check and try again"*.

> A dedicated, more granular validation spec already exists in the repo at `iOS_Input_Validation_Spec.md` — use it alongside this section for field-level keyboard, length and character-filter rules.

---

## 8. Session, Token & Storage Behaviour

### 8.1 What is stored where

| Key | Store | Notes |
|---|---|---|
| `access_token` | **Keychain** `com.ltlc.access_token` | Bearer token |
| `device_token` | **Keychain** `com.ltlc.device_token` | APNs token |
| `userEmail`, `userPassword` | **Keychain** | Remember-Me credentials only |
| `userName`, `name`, `userID` | **Keychain** | PII |
| `profileImage` | UserDefaults | avatar URL |
| `com.ltlc.rememberMe` | UserDefaults | Bool |
| `currentScreenCount` | UserDefaults | |

Keychain items use `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` with `kSecAttrSynchronizable = false` — device-only, never synced to iCloud, excluded from encrypted backups.

**Android equivalent:** `EncryptedSharedPreferences` (or the Keystore-backed DataStore) for the token, device token and credentials; ordinary `SharedPreferences` for the avatar URL and flags.

### 8.2 Launch routing
`SceneDelegate.setInitialVC()` — token present and non-empty → HomeVC; otherwise LoginVC. Called on scene connect **and** on every 401.

### 8.3 Fresh-install keychain wipe
iOS Keychain survives app deletion, so `AppDelegate.clearKeychainOnFreshInstall()` uses a UserDefaults sentinel (`com.ltlc.has_launched_before`) to clear all Keychain entries on the first launch after a reinstall. **Android has no equivalent problem** — `EncryptedSharedPreferences` is removed with the app. Skip this.

### 8.4 Logout vs. Remember Me
`clearUserSession()` clears token, username, name, userID and avatar, and wipes the saved email/password **only when Remember Me is off**.

---

## 9. Third-Party / Non-REST Integrations

### 9.1 Firebase Phone Auth — **required for signup**

`HelperClass/AuthManager.swift`. The signup flow is:

```
SignUpVC: validate → POST checkPhoneNumber
   → 200 → PhoneAuthProvider.verifyPhoneNumber(countryCode + phoneNumber)
      → push VerificationCodeVC
VerificationCodeVC: enter 6-digit code → Auth.signIn(with: credential)
   → success → POST signup
```

The phone number is `country_code + phone_number` concatenated (e.g. `"+1" + "5551234567"`).
Error mapping: `TOO_SHORT`, `TOO_LONG`, `Invalid format.` → *"Please enter a valid mobile number"*; anything else → the raw description, or *"Something went wrong"* when empty.

**Android:** the Firebase Auth SDK provides the same `PhoneAuthProvider` flow, plus SMS auto-retrieval, which iOS does not have.

### 9.2 Google Sign-In
`GoogleSignIn` SDK; `CLIENT_ID` read from `GoogleService-Info.plist`. See §3.4 for the critical `google_token` semantics.

### 9.3 Sign in with Apple
`AuthenticationServices`, scopes `[.fullName, .email]`. iOS-only.

### 9.4 Push notifications
APNs registration in `AppDelegate`; the hex device token is stored and sent as `device_token` on login/signup. **Incoming notifications are not handled** beyond letting Firebase Auth consume its own silent pushes. Android: send the FCM token in the same field.

### 9.5 Pod dependencies relevant to parity

| Pod | Purpose | Android counterpart |
|---|---|---|
| Alamofire | HTTP | Retrofit + OkHttp |
| SDWebImage | Remote images | Coil / Glide |
| SVProgressHUD | Blocking loader | custom progress dialog |
| BRYXBanner | Top banner alerts | Snackbar / custom top banner |
| IQKeyboardManagerSwift | Keyboard avoidance | `adjustResize` |
| SKCountryPicker | Country/dial-code picker | `libphonenumber` + custom picker |
| CCValidator | Card validation | custom / Luhn |
| Firebase (Core, Auth, Firestore, Analytics) | Phone OTP | same SDK |
| GoogleSignIn | Google SSO | Google Sign-In / Credential Manager |

---

## 10. Known Dead Code & Unreachable Endpoints

Documented so Android does not waste effort reproducing them.

### 10.1 Declared but never invoked

| Item | Location |
|---|---|
| `companySize` (both services) + `AuthVM.companySize()` + `LTLCVM.companySize()` | `AuthApiService.swift:47`, `LTLCApiService.swift:48` |
| `AuthViewApiService.updateProfile` | `AuthApiService.swift:37` — the live one is `LTLCViewApiService.updateProfile` |
| `AuthViewApiService.changePassword` | `AuthApiService.swift:41` — the live path uses `AFWrapperClass` |
| `addSignatureToOrder` + `LTLCVM.addSignaturebyOrder` | call site commented out at `SignaturePopUpVC.swift:59-60` |
| `getDraftEstimateData` + `DraftEstimateDataModel.getDraftEstimateDataApi` | `EstimateModel.swift:18` |
| `getRoomDetail` | commented out at `RoomDetailViewModel.swift:19` |
| `serviceList`, `saveSelectedProjectType`, `removeSelectedProjectType`, `getRooms` | `ConstantFile + Message.swift:18-25` — constants only |
| `AFWrapperClass.uploadImage`, `.requestPOST`, `.requestDELETE` | unused helper methods |

### 10.2 Unreachable screens

**PaymentMethodVC** and **AddNewCardVC** have no live navigation path — every `PaymentMethodVC()` instantiation is commented out (6 sites). The six Pay buttons were changed to call `stax/chargeCustomer` directly instead.

**Consequence:** `stax/getUserCards`, `stax/addCard`, `stax/deleteCard` and `stax/createCustomer` are implemented but **currently unusable in the shipped iOS app**, and no live payment sends `card_id`.

**ChangeOrderVC** and **ChangeOrderPaymntVC** are empty stubs, never instantiated.

**Decision needed from the product owner:** should Android ship the card-management flow (making these four endpoints live) or match iOS and charge the default card silently? This materially changes the payment UX. Until that is answered, implementing the direct-charge flow reproduces iOS exactly.

### 10.3 `AFWrapperClass.requestPOST` multipart branch is a no-op
`AFWrapperClass.swift:93-111` builds a multipart request whose body-appending closure is **empty** (`// your multipart params append logic`), so it would upload nothing. It is never called. Do not port it.

---

## 11. Android Implementation Checklist

### 11.1 Must-match behaviours

- [ ] **Success is `body.status == 200`**, not the HTTP status code (§4.2).
- [ ] **Omit null fields** from every request body — never send `null` or `""` for unset optionals (§1.4).
- [ ] Respect the per-endpoint transport in §3: multipart vs. JSON is **not** uniform.
- [ ] `changePassword` is JSON with an extra `Accept: application/json` header — the only endpoint using that stack for a POST.
- [ ] `search` is a **query string interpolated into the path**, always present (empty string when not searching).
- [ ] Path parameters are URL-encoded (`.urlPathAllowed` equivalent).
- [ ] `getSignature` returning `status == 404` is an **empty state, not an error** (§3.16).
- [ ] Global 401 handler: clear token → reset to Login → show the server message (§4.4).
- [ ] Never surface raw framework errors — map to *"Something went wrong"* (§4.5).
- [ ] Search debounce is **0.6 s**; debounced calls show **no** loading indicator.
- [ ] Send `device_type = "android"` and the FCM token as `device_token`.
- [ ] `google_token` must be the Google **account id**, not the ID token (§3.4).
- [ ] `card_exp` is `MMYY` on the wire, `MM/YYYY` in the UI (§3.26).
- [ ] Agreement bodies are **HTML** — render with `HtmlCompat.fromHtml` (§6.15).
- [ ] `FormData` uses **camelCase** keys while everything else is snake_case (§5.7).
- [ ] Pay-button visibility rules differ per screen — contracts/invoices use `payment_status`, orders use `is_pay_button` (§6.23).
- [ ] Use the parse model from **§5.0** for every endpoint — and **do not** copy iOS's `AuthData` catch-all on the 10 no-payload endpoints; Gson/Moshi will throw where Swift silently yields `nil` (§5.0.2).
- [ ] The 4 Stack B endpoints (#30–#33) are **not** enveloped and are gated on the **HTTP** status, not `body.status` (§5.0.4).
- [ ] Skip the 6 models in **§5.9** — they are declared in iOS but never parse anything. In particular ignore `LoginRequest` (`device_type: Int`, `time_zone`); the real login sends `device_type` as a **String**.

### 11.2 Suggested Retrofit shape

```kotlin
interface LtlcApi {
    // ---- Auth (multipart) ----
    @Multipart @POST("login")
    suspend fun login(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<AuthData>

    @Multipart @POST("signup")
    suspend fun signup(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<AuthData>

    @Multipart @POST("googleLogin")
    suspend fun googleLogin(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<AuthData>

    // These two read only status/message — no payload (§5.0.2)
    @Multipart @POST("checkPhoneNumber")
    suspend fun checkPhoneNumber(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<Unit?>

    @Multipart @POST("forgetPassword")
    suspend fun forgotPassword(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<Unit?>

    // ---- Session (JSON) ----
    // iOS decodes these as AuthData but reads nothing from `data` — use Unit? (see §5.0.2)
    @POST("logout")           suspend fun logout(): ApiResponse<Unit?>
    @HTTP(method = "DELETE", path = "deleteAccount", hasBody = true)
    suspend fun deleteAccount(@Body body: Map<String, String> = emptyMap()): ApiResponse<Unit?>

    // ---- Profile ----
    @GET("getProfile")        suspend fun getProfile(): ApiResponse<AuthData>

    @Multipart @POST("updateProfile")
    suspend fun updateProfile(
        @PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>,
        @Part profileImage: MultipartBody.Part?          // name = "profile_image"
    ): ApiResponse<AuthData>

    @POST("changePassword")   // iOS parses no model here at all — §3.11
    suspend fun changePassword(@Body body: ChangePasswordRequest): ApiResponse<Unit?>

    // ---- Contracts / Estimates ----
    @GET("getAllUserContractOrEstimate")
    suspend fun contracts(@Query("search") search: String = ""): ApiResponse<List<ContractListItem>>

    @GET("getAllUserContractOrEstimateDetail/{id}")
    suspend fun contractDetail(@Path("id") id: Int): ApiResponse<ContractDetail>

    @GET("getUserEstimateOrContractInvoiceDetail/{id}")
    suspend fun contractInvoiceDetail(@Path("id") id: Int): ApiResponse<ContractInvoiceDetail>

    // ---- Signature ----
    @GET("getSignature")      suspend fun getSignature(): ApiResponse<SignatureData>

    @Multipart @POST("addSignature")
    suspend fun addSignature(@Part signature: MultipartBody.Part): ApiResponse<AuthData>

    @Multipart @POST("addSignatureOnContractAgreement")
    suspend fun signAgreement(
        @PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>,
        @Part signature: MultipartBody.Part
    ): ApiResponse<SignatureData>

    // ---- Invoices / Orders ----
    @GET("getAllUserInvoices")
    suspend fun invoices(@Query("search") search: String = ""): ApiResponse<List<InvoiceListItem>>
    @GET("getUserInvoiceDetail/{id}")
    suspend fun invoiceDetail(@Path("id") id: String): ApiResponse<InvoiceDetail>
    @GET("getAllUserOrders")
    suspend fun orders(@Query("search") search: String = ""): ApiResponse<List<InvoiceListItem>>
    @GET("getUserOrderDetail/{id}")
    suspend fun orderDetail(@Path("id") id: String): ApiResponse<InvoiceDetail>

    // ---- Payment ---- (all no-payload except the card list — §5.0.2)
    @Multipart @POST("stax/chargeCustomer")
    suspend fun charge(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<Unit?>
    @GET("stax/getUserCards")        suspend fun cards(): ApiResponse<List<CardItem>>
    @Multipart @POST("stax/addCard")
    suspend fun addCard(@PartMap parts: Map<String, @JvmSuppressWildcards RequestBody>): ApiResponse<Unit?>
    @DELETE("stax/deleteCard/{id}")  suspend fun deleteCard(@Path("id") id: String): ApiResponse<Unit?>
    @POST("stax/createCustomer")     suspend fun createCustomer(): ApiResponse<Unit?>

    // ---- Estimate drill-down (raw envelopes, not ApiResponse<T>) ----
    @GET("getAllItems/{uniqueCode}/{serviceId}")
    suspend fun estimateItems(
        @Path("uniqueCode") uniqueCode: String,
        @Path("serviceId") serviceId: String
    ): EstimatedListModel

    @GET("getUserContractOrEstimateRoomDetail/{roomId}")
    suspend fun roomDetail(@Path("roomId") roomId: Int): UserContractOrEstimateRoomDetailModel

    @GET("serviceCategoryTypeList/{categoryId}")
    suspend fun serviceCategoryTypes(@Path("categoryId") categoryId: Int): ServiceCategoryModel
}
```

Attach a single `Interceptor` that adds `Authorization: Bearer <token>` to every request, and an `Authenticator`/response interceptor for the 401 flow.

### 11.3 Open questions for the backend / product team

1. **Card selection:** should Android ship PaymentMethodVC's flow (and therefore send `card_id`), or match iOS and let the server charge the default card?
2. **Payment confirmation:** iOS charges immediately on tap with no confirmation dialog. Intended?
3. **`addSignatureOnContractAgreement` MIME:** PNG bytes are declared as `image/jpeg`. Does the server sniff content, or should Android send true JPEG bytes?
4. **`signup` dropped fields:** `apple_token`, `google_token`, `company_size_id` and the terms flag are collected but never sent. Does the server need them?
5. **The 9 declared-but-unused endpoints** (§10.1): still supported, or removed?
6. **`getAllItems` response:** iOS renders only `data.first`. Can this array ever have more than one element?

---

## Appendix A — Endpoint Quick Reference

`Payload` = the type Android should put inside `ApiResponse<…>`. `—` in that column means no payload is consumed (§5.0.2). `raw` means the model is top-level, not enveloped (§5.0.4).

| Method | Path | Transport | Auth | Payload model | Live |
|---|---|---|---|---|---|
| POST | `login` | multipart | — | `AuthData` | ✅ |
| POST | `signup` | multipart | — | `AuthData` | ✅ |
| POST | `appleLogin` | multipart | — | `AuthData` | ✅ |
| POST | `googleLogin` | multipart | — | `AuthData` | ✅ |
| POST | `checkPhoneNumber` | multipart | — | — | ✅ |
| POST | `forgetPassword` | multipart | — | — | ✅ |
| POST | `logout` | JSON `{}` | ✔ | — | ✅ |
| DELETE | `deleteAccount` | JSON `{}` | ✔ | — | ✅ |
| GET | `getProfile` | — | ✔ | `AuthData` | ✅ |
| POST | `updateProfile` | multipart + file | ✔ | `AuthData` | ✅ |
| POST | `changePassword` | JSON | ✔ | — *(no model on iOS)* | ✅ |
| GET | `companySize` | — | ✔ | `List<ServiceCategory>` | ❌ |
| GET | `getAllUserContractOrEstimate?search=` | — | ✔ | `List<ContractListItem>` | ✅ |
| GET | `getAllUserContractOrEstimateDetail/{id}` | — | ✔ | `ContractDetail` | ✅ |
| GET | `getUserEstimateOrContractInvoiceDetail/{id}` | — | ✔ | `ContractInvoiceDetail` | ✅ |
| GET | `getSignature` | — | ✔ | `SignatureData` | ✅ |
| POST | `addSignature` | multipart + file | ✔ | `AuthData` *(reads `id`)* | ✅ |
| POST | `addSignatureOnContractAgreement` | multipart + file | ✔ | `SignatureData` | ✅ |
| POST | `addSignatureToOrder` | multipart | ✔ | `AuthData` | ❌ |
| GET | `getAllUserInvoices?search=` | — | ✔ | `List<InvoiceListItem>` | ✅ |
| GET | `getUserInvoiceDetail/{id}` | — | ✔ | `InvoiceDetail` | ✅ |
| GET | `getAllUserOrders?search=` | — | ✔ | `List<InvoiceListItem>` | ✅ |
| GET | `getUserOrderDetail/{id}` | — | ✔ | `InvoiceDetail` | ✅ |
| POST | `stax/chargeCustomer` | multipart | ✔ | — | ✅ |
| GET | `stax/getUserCards` | — | ✔ | `List<CardItem>` | ⚠️ |
| POST | `stax/addCard` | multipart | ✔ | — | ⚠️ |
| DELETE | `stax/deleteCard/{id}` | — | ✔ | — | ⚠️ |
| POST | `stax/createCustomer` | JSON `{}` | ✔ | — | ⚠️ |
| GET | `getAllItems/{unique_code}/{service_id}` | — | ✔ | `EstimatedListModel` (raw) | ✅ |
| GET | `getUserContractOrEstimateRoomDetail/{id}` | — | ✔ | `UserContractOrEstimateRoomDetailModel` (raw) | ✅ |
| GET | `serviceCategoryTypeList/{id}` | — | ✔ | `ServiceCategoryModel` (raw) | ✅ |
| GET | `getDraftEstimateData` | — | ✔ | `NewEstimateModel` (raw) | ❌ |

## Appendix B — Source File Index

| Concern | File |
|---|---|
| Base URL, route constants, all user-facing strings | `HelperClass/ConstantFile + Message.swift` |
| Stack A transport (`request` / `delete` / `FormDataRequest`), TLS | `Extension/NetworkAdapter.swift` |
| Stack B transport (`requestPOSTURL` / `requestGET`) | `HelperClass/AFWrapperClass.swift` |
| Response envelope | `Extension/APIResponse.swift` |
| Auth route definitions | `AuthModule/AuthApiService/AuthApiService.swift` |
| Main route definitions | `AfterAuth/LTLCApiService/LTLCApiService.swift` |
| Auth request/response models | `AuthModule/AuthModels/AuthModel.swift` |
| Main request/response models | `AfterAuth/LTLCModels/LTLCModel.swift` |
| Room/estimate models | `.../NewCabinets/Model/RoomDetailModel.swift`, `.../Estimate/Model/NewEstimateModel.swift` |
| Auth business logic | `AuthModule/AuthViewVM/AuthVM.swift` |
| Main business logic | `AfterAuth/LTLCViewVM/LTLCViewVM.swift` |
| Token & credential storage | `HelperClass/DataManager.swift` |
| Firebase phone OTP | `HelperClass/AuthManager.swift` |
| Launch routing | `InitialClasses/SceneDelegate.swift` |
| Push registration, fresh-install wipe | `InitialClasses/AppDelegate.swift` |
| Banner alerts | `Extension/NotificationAdapterAlert.swift` |
| Connectivity monitoring | `HelperClass/NetworkMonitor.swift`, `Extension/ExtensionLTLC.swift` |
| Signup validation | `AuthModule/View/SignUp/ExtensionSignup.swift` |
| Field-level input rules | `iOS_Input_Validation_Spec.md` (repo root) |

---

# Appendix C — Per-API Model Contract (verbatim Swift structs)

Every endpoint with the **request struct** it sends, a **sample JSON response**, and the **response struct(s)** it decodes into — all Swift code copied **verbatim from the iOS source**, original formatting and spacing preserved, so you can diff it against the repo.

Each block is self-contained. Structs reused by several endpoints are repeated in full, annotated with the fields that particular screen reads.

---

## C.0 Types used by every endpoint

**The response envelope** — `Extension/APIResponse.swift:9-18`

```swift
struct APIResponse<T: Codable>: Codable{
    var responseCode:Int?
    var status: Int?
    var success:Bool?
    var total:String?
    var message: String?
    var responseMessage:String?
    var responseData: T?
    var data: T?
}
```

**The four request-parameter structs.** Every field is optional and `convertToDict` (JSONEncoder) **omits nils**, so only the fields a screen actually sets are transmitted.

`AuthModule/AuthModels/AuthModel.swift:67-86`
```swift
struct AuthParam:Codable {
    var role:String?
    var username:String?
    var email:String?
    var access_token:String?
    var old_password:String?
    var password:String?
    var password_confirmation:String?
    var country_code:String?
    var phone_number:String?
    var is_signup:String?
    var company_name:String?
    var companySize:String?
    var company_registration_number:String?
    var company_size_id:String?
    var apple_token:String?
    var google_token:String?
    var device_token:String?
    var device_type:String?
}
```

`AfterAuth/LTLCModels/LTLCModel.swift:10-27`
```swift
struct LTLCParam:Codable{
    var order_id:String?
    var username:String?
    var country_code:String?
    var old_password:String?
    var password:String?
    var password_confirmation:String?
    var phone_number:String?
    var role:String?
    var company_name:String?
    var company_size_id:String?
    var company_registration_number:String?
    var search: String?
    var signature_id: Int?
    var contract_agreement_id: Int?
    var estimate_and_contract_id: Int?
    var signature: String?
}
```

`AuthModule/AuthModels/AuthModel.swift:89-100`
```swift
struct AddCardParam:Codable {
    var full_name:String?
    var card_number:String?
    var card_cvv:String?
    var card_exp:String?
    var address_1:String?
    var address_city:String?
    var address_state:String?
    var address_zip:String?
    var address_country:String?
  
}
```

`AuthModule/AuthModels/AuthModel.swift:102-109`
```swift
struct ChargeCustomerParam:Codable {
    var card_id:String?
    var amount:String?
    var object_type:String?
    var object_id:Int?
   
  
}
```

---

## C.1 `POST login` — multipart

**Request:** `AuthParam` (see C.0). Fields actually set — `role`, `email`, `password`, `device_token`, `device_type`. The other 13 stay nil and are **not sent**.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Login successful",
  "data": {
    "id": 42,
    "organization_id": 7,
    "role": "client",
    "username": "john_doe",
    "first_name": "John",
    "last_name": "Doe",
    "email": "john@example.com",
    "email_verified_at": "2026-01-15 10:22:31",
    "country_code": "+1",
    "phone_number": "5551234567",
    "company_name": "Doe Renovations",
    "company_registration_number": "REG-99812",
    "company_size_id": 3,
    "apple_token": null,
    "google_token": null,
    "mobile_verified": true,
    "verification_link": null,
    "status": true,
    "auth_token": "17|kQ9vZ2mX8pLr...",
    "company_size": "11-50",
    "is_signup": false,
    "profile_photo_url": "https://charlesh199.sg-host.com/storage/avatars/42.jpg",
    "file_path": null,
    "file_url": null
  }
}
```

**Response type:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by this screen:** `auth_token` → Keychain. Whole object cached in `AuthVM.registerData`.

> `status` exists twice with different types — `APIResponse.status` is `Int` (200), `AuthData.status` is `Bool`. Keep them on separate classes.

---

## C.2 `POST signup` — multipart

**Request:** `AuthParam`. Fields set — `role`, `username`, `email`, `password`, `password_confirmation`, `country_code`, `phone_number`, `device_token`, `device_type`.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Account created successfully",
  "data": {
    "id": 118,
    "role": "client",
    "username": "jane_doe",
    "email": "jane@example.com",
    "country_code": "+1",
    "phone_number": "5559876543",
    "mobile_verified": true,
    "status": true,
    "auth_token": "24|bR7wQ1nY...",
    "is_signup": false,
    "profile_photo_url": null
  }
}
```

**Response type:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by this screen:** `auth_token`. `status == 404` → banner *"User not found"*.

**Also relevant — the local form-state carrier** that SignUpVC fills and hands to VerificationCodeVC. **Not a response model**, never decoded from the network — `AuthModule/AuthModels/AuthModel.swift:38-64`

```swift
struct SignUpAuthData:Codable {
    var id: Int?
    var organization_id:String?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var password:String?
    var password_confirmation:String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var status: Bool?
    var apple_token:String?
    var google_token:String?
    var verification_link: String?
    var company_size: String?
    var profile_photo_url: String?
    var is_signup:Bool?
    var mobile_verified: Bool?
    var auth_token: String?
    var isAgree:Bool?
}
```

> Note `organization_id` is a **String** here but an **Int** on `AuthData`. Android needs no equivalent of this struct — model it as plain UI state.

---

## C.3 `POST appleLogin` — multipart
## C.4 `POST googleLogin` — multipart

**Request:** `AuthParam`.
- Apple sets — `role`, `email`, `access_token`, `apple_token`, `device_token`, `device_type`
- Google sets — `role`, `username`, `email`, `access_token`, `google_token`, `device_token`, `device_type`

**Sample response — existing user**
```json
{
  "success": true,
  "status": 200,
  "message": "Login successful",
  "data": {
    "id": 42,
    "role": "client",
    "username": "john_doe",
    "email": "john@example.com",
    "google_token": "109384756102938475610",
    "apple_token": null,
    "auth_token": "31|xM4kP9...",
    "is_signup": false,
    "profile_photo_url": "https://charlesh199.sg-host.com/storage/avatars/42.jpg"
  }
}
```

**Sample response — new user, must finish signup**
```json
{
  "success": true,
  "status": 200,
  "message": "Please complete your profile",
  "data": {
    "email": "newuser@gmail.com",
    "username": "New User",
    "google_token": "11223344556677889900",
    "is_signup": true,
    "auth_token": null,
    "profile_photo_url": null
  }
}
```

**Response type:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by these screens:** `is_signup` (routes to SignUpVC vs HomeVC), `auth_token`, `profile_photo_url`, `username`. When `is_signup == true` the object is carried into SignUpVC to pre-fill `email` and the matching token.

---

## C.5 `POST checkPhoneNumber` — multipart
## C.6 `POST forgetPassword` — multipart
## C.7 `POST logout` — JSON `{}`
## C.8 `DELETE deleteAccount` — JSON `{}`

**Request:**
- C.5 — `AuthParam` with `role`, `email`, `country_code`, `phone_number`, `is_signup: "1"`, and optionally `apple_token` **or** `google_token`
- C.6 — `AuthParam` with `role`, `email`
- C.7 / C.8 — no parameters, empty dictionary

**Sample success**
```json
{ "success": true, "status": 200, "message": "OTP sent successfully" }
```

**Sample failure (C.5, duplicate account)**
```json
{ "success": false, "status": 404, "message": "This phone number is already registered" }
```

**Response type on iOS:** `APIResponse<AuthData>` (struct as in C.1) — but **nothing is read from `data`**, only `status` and `message`.

**Android:** declare `ApiResponse<Unit?>`. Gson/Moshi will throw on a `"data": []` where Swift silently yields nil (§5.0.2).

---

## C.9 / C.12 `GET companySize` *(declared, never called)*

**Request:** none.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    { "id": 1, "name": "1-10",  "price": "0.00" },
    { "id": 2, "name": "11-50", "price": "0.00" }
  ]
}
```

**Response type:** `APIResponse<[ServiceCategory]>` — `AfterAuth/View/ContractEstimate/AddDemolitionVC/Model/ServiceCategoryModel.swift:16-20`

```swift
struct ServiceCategory: Codable {
    let id: Int
    let name: String
    let price: String
}
```

> **Non-optional fields** — the only such model in the codebase. See C.31.

---

## C.10 `GET getProfile`

**Request:** none.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Profile fetched",
  "data": {
    "id": 42,
    "organization_id": 7,
    "role": "client",
    "username": "john_doe",
    "first_name": "John",
    "last_name": "Doe",
    "email": "john@example.com",
    "email_verified_at": "2026-01-15 10:22:31",
    "country_code": "+1",
    "phone_number": "5551234567",
    "company_name": "Doe Renovations",
    "company_size_id": 3,
    "company_size": "11-50",
    "apple_token": null,
    "google_token": null,
    "mobile_verified": true,
    "status": true,
    "auth_token": null,
    "profile_photo_url": "https://charlesh199.sg-host.com/storage/avatars/42.jpg"
  }
}
```

**Response type:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by these screens:**

| Screen | Fields |
|---|---|
| HomeVC | `profile_photo_url`, `username` |
| ProfileVC | `profile_photo_url`, `username`, `email`, **`google_token` / `apple_token`** |

> ProfileVC hides the Change Password row when `google_token` **or** `apple_token` is non-empty — SSO accounts have no local password.

---

## C.11 `POST updateProfile` — multipart + file

**Request:** `LTLCParam` (C.0) with `username`, `country_code`, `phone_number`, `role` — plus a binary part named `profile_image`.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Profile updated successfully",
  "data": {
    "id": 42,
    "role": "client",
    "username": "john_doe_2",
    "email": "john@example.com",
    "country_code": "+1",
    "phone_number": "5550001111",
    "profile_photo_url": "https://charlesh199.sg-host.com/storage/avatars/42_v2.jpg"
  }
}
```

**Response type:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by this screen:** the whole object **replaces** `LTLCVM.profileData` — write the new `profile_photo_url` into your profile cache.

---

## C.12 `POST changePassword` — JSON

**Request:** a raw dictionary, not a struct (`LTLCViewVM.swift:452-456`)

```swift
let params: [String: Any] = [
    "old_password": currentPassword,
    "password": newPassword,
    "password_confirmation": confirmPassword
]
```

**Sample success**
```json
{ "success": true, "status": 200, "message": "Password changed successfully" }
```

**Sample failure**
```json
{ "success": false, "status": 422, "message": "Current password is incorrect" }
```

**Response type: none.** The only endpoint with no `Codable` model — `requestPOSTURL` returns `[String: Any]` and the ViewModel reads `response["status"] as? Int` and `response["message"] as? String`.

**Android:** `ApiResponse<Unit?>` is safe.

---

## C.13 `GET getAllUserContractOrEstimate?search=`

**Request:** `search` in the query string. `resource.parameter` is empty.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "total": "2",
  "data": [
    {
      "id": 501,
      "unique_code": "EST-2026-0501",
      "organization_name": "Doe Renovations",
      "phone_number": "5551234567",
      "client_user_type": "Home Owner",
      "company_name": "Doe Renovations LLC",
      "company_registration_number": "REG-99812",
      "name": "Sarah Miller",
      "job_name": "Kitchen Remodel",
      "estimate_date": "12 Jan 2026",
      "estimate_type": "Estimate",
      "estimate_type_id": 1,
      "total_amount": "12500.00",
      "invoice_count": 3,
      "is_pay_button": true,
      "payment_status": "Pending"
    },
    {
      "id": 502,
      "unique_code": "CON-2026-0502",
      "organization_name": "Doe Renovations",
      "phone_number": "5557778888",
      "client_user_type": "Contractor",
      "company_name": "Doe Renovations LLC",
      "company_registration_number": "REG-99812",
      "name": "Mark Chen",
      "job_name": "Bathroom Refit",
      "estimate_date": "20 Jan 2026",
      "estimate_type": "Contract",
      "estimate_type_id": 2,
      "total_amount": "8400.00",
      "invoice_count": 0,
      "is_pay_button": false,
      "payment_status": "Paid"
    }
  ]
}
```

**Response type:** `APIResponse<[getAllUserContractOrEstimateData]>` — `AfterAuth/LTLCModels/LTLCModel.swift:29-46`

```swift
struct getAllUserContractOrEstimateData: Codable{
    let id : Int?
    let unique_code : String?
    let organization_name : String?
    let phone_number : String?
    let client_user_type:String?
    let company_name : String?
    let company_registration_number : String?
    let name : String?
    let job_name : String?
    let estimate_date : String?
    let estimate_type : String?
    let estimate_type_id : Int?
    let total_amount : String?
    let invoice_count : Int?
    let is_pay_button : Bool?
    let payment_status : String?
}
```

**Read by the cell** (`ContractTVC.contractDataUpdate`):

| UI element | Source | Rule |
|---|---|---|
| Code | `unique_code` | prefixed `#` |
| Amount | `total_amount` | `"$" + value`, `"$0"` when null |
| Status | `payment_status` | orange `"Pending"`, green `"Paid"`, dark grey otherwise |
| Pay button | `payment_status` | hidden **only** when `"Paid"` — **`is_pay_button` is ignored here** |
| Invoice row | `invoice_count` | `"1 Invoice"` / `"N Invoices"`; hidden when `0` |
| Type | `estimate_type` | overwrites `client_user_type`, which is set then discarded |
| Phone | `phone_number` | `"Phone Number:{value}"` |

> `total_amount` is a **String**. Do not declare it numeric.

---

## C.14 `GET getAllUserContractOrEstimateDetail/{id}`

The largest response in the app — six nested types.

**Request:** `id` in the path. No body.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": {
    "id": 501,
    "unique_code": "EST-2026-0501",
    "user_id": 42,
    "estimate_type_id": 1,
    "contact_id": 88,
    "authorized_signature_id": 17,
    "contract_agreement_id": 5,
    "coupon_code_id": null,
    "contract_signature_id": 21,
    "coupon_code": "SPRING10",
    "coupon_code_price": "100.00",
    "discount": "250.00",
    "sales_tax_included": 1,
    "tax_amount": "980.00",
    "notes": "Client requested premium fixtures.",
    "grand_total": "12500.00",
    "status": 1,
    "payment_status": 0,
    "job_name": "Kitchen Remodel",
    "company_name": "Doe Renovations LLC",
    "alt_company_name": null,
    "phone_number": "5551234567",
    "email": "sarah@example.com",
    "project_address": "12 Oak Street",
    "project_city_state": "Austin, TX",
    "zip_code": "78701",
    "rooms_total": "11770.00",
    "discount_amount": "250.00",
    "coupon_amount": "100.00",
    "agreement_signed": true,
    "authorized_signed": true,
    "estimate_type": { "id": 1, "name": "Estimate" },
    "authorized_signature": {
      "id": 17,
      "user_id": 42,
      "file_path": "signatures/42.png",
      "file_url": "https://charlesh199.sg-host.com/storage/signatures/42.png"
    },
    "contact": {
      "id": 88,
      "date": "12 Jan 2026",
      "user_type_id": 2,
      "first_name": "Sarah",
      "last_name": "Miller",
      "contact_number": "5551234567",
      "country_code": "+1",
      "alt_contact_number": null,
      "alt_country_code": null,
      "email": "sarah@example.com",
      "alt_email": null,
      "user_type": "Home Owner",
      "project_address": "12 Oak Street",
      "project_city_state": "Austin, TX",
      "zip_code": "78701",
      "additional_address": 0,
      "alt_project_address": null,
      "alt_project_city_state": null,
      "alt_zip_code": null,
      "status_id": 1,
      "notes": null,
      "status": "Active",
      "files": []
    },
    "agreement": {
      "id": 5,
      "name": "Standard Residential Agreement",
      "payment_terms": "<p>50% deposit due on signing.</p>",
      "sale_terms": "<p>All sales are final after 30 days.</p>",
      "preliminary_notice": "<p>This is a 20-day preliminary notice.</p>",
      "fairness_agreement": "<p>Both parties agree to fair dealing.</p>",
      "next_step": "<p>Schedule your site visit.</p>"
    },
    "rooms": [
      { "id": 900, "service_id": 3, "name": "Kitchen" },
      { "id": 901, "service_id": 4, "name": "Pantry" }
    ],
    "room_items": [
      { "service_id": 3, "name": "Cabinetry", "items": 6 },
      { "service_id": 4, "name": "Demolition", "items": 2 }
    ]
  }
}
```

**Response type:** `APIResponse<getAllUserContractDetailData>` — `AfterAuth/LTLCModels/LTLCModel.swift:48-143`

```swift
struct getAllUserContractDetailData: Codable{
    let id : Int?
    let unique_code : String?
    let user_id : Int?
    let estimate_type_id : Int?
    let contact_id : Int?
    let authorized_signature_id : Int?
    let contract_agreement_id : Int?
    let coupon_code_id : Int?
    let contract_signature_id : Int?
    let coupon_code : String?
    let coupon_code_price : String?
    let discount : String?
    let sales_tax_included : Int?
    let tax_amount : String?
    let notes : String?
    let grand_total : String?
    let status : Int?
    let job_name: String?
    let company_name: String?
    let alt_company_name: String?
    let phone_number: String?
    let email: String?
    let project_address: String?
    let project_city_state: String?
    let zip_code: String?
    let estimate_type : Estimate_type?
    let authorized_signature : Authorized_signature?
    let contact : ContactData?
    let agreement : Agreement?
    let rooms : [Rooms]?
    let room_items : [RoomItems]?
    let rooms_total : String?
    let discount_amount : String?
    let coupon_amount : String?
    let agreement_signed: Bool?
    let authorized_signed: Bool?
    let payment_status:Int?
}
struct Estimate_type : Codable {
    let id : Int?
    let name : String?
}
struct Authorized_signature : Codable {
    let id : Int?
    let user_id : Int?
    let file_path : String?
    let file_url : String?
}
struct ContactData : Codable {
    let id : Int?
    let date : String?
    let user_type_id : Int?
    let first_name : String?
    let last_name : String?
    let contact_number : String?
    let country_code : String?
    let alt_contact_number : String?
    let alt_country_code : String?
    let email : String?
    let alt_email : String?
    let user_type : String?
    let project_address : String?
    let project_city_state : String?
    let zip_code : String?
    let additional_address : Int?
    let alt_project_address : String?
    let alt_project_city_state : String?
    let alt_zip_code : String?
    let status_id : Int?
    let notes : String?
    let status : String?
    let files : [filesArrData]?
}

struct Agreement : Codable {
    let id : Int?
    let name : String?
    let payment_terms : String?
    let sale_terms : String?
    let preliminary_notice : String?
    let fairness_agreement : String?
    let next_step : String?
}

struct Rooms : Codable {
    let id : Int?
    let service_id : Int?
    let name : String?
}

struct RoomItems : Codable {
    let service_id : Int?
    let name : String?
    let items : Int?
}
```

`ContactData.files` uses — `AfterAuth/LTLCModels/LTLCModel.swift:262-273`

```swift
struct filesArrData:Codable{
    var id:Int?
    var type:Int?
    var object_id:String?
    var file_url:String?
    var file_path:String?
    var file_type:String?
    var user_id:Int?
    var date: String?
    var time: String?
    var description: String?
}
```

**Read by NewEstimateVC:**

| Behaviour | Depends on |
|---|---|
| Submit button **hidden** | `payment_status == 1` |
| "Signed" badges shown | `agreement_signed == true` |
| Sales tax label | `sales_tax_included == 1` → *"Yes"*, else *"No"* |
| Signature thumbnail | `authorized_signature.file_url` |
| Project-type rows | `room_items` — `name` + `"{items} Item"` |
| Row tap → item list | `room_items[i].service_id` + top-level `unique_code` |
| The 5 agreement sheets | `agreement.payment_terms` / `sale_terms` / `preliminary_notice` / `fairness_agreement` / `next_step` — **all HTML** |
| Pay call | `grand_total` + `id` |

> `rooms` is decoded but **never displayed** — only `room_items` drives the table.

---

## C.15 `GET getUserEstimateOrContractInvoiceDetail/{id}`

**Request:** `id` in the path.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": {
    "id": 501,
    "unique_code": "EST-2026-0501",
    "organization_name": "Doe Renovations",
    "company_name": "Doe Renovations LLC",
    "company_registration_number": "REG-99812",
    "name": "Sarah Miller",
    "job_name": "Kitchen Remodel",
    "estimate_date": "12 Jan 2026",
    "estimate_type": "Estimate",
    "estimate_type_id": 1,
    "invoice_date": "05 Feb 2026",
    "invoice_count": 3,
    "total_amount": "12500.00",
    "phone_number": "5551234567",
    "invoices": [
      { "invoice_no": 1, "invoice_id": 7001, "amount": "5000.00", "payment_status": "paid",    "is_pay_button": false },
      { "invoice_no": 2, "invoice_id": 7002, "amount": "5000.00", "payment_status": "pending", "is_pay_button": true  },
      { "invoice_no": 3, "invoice_id": 7003, "amount": "2500.00", "payment_status": "pending", "is_pay_button": true  }
    ]
  }
}
```

**Response type:** `APIResponse<InVoiceDetailData>` — `AfterAuth/LTLCModels/LTLCModel.swift:145-169`

```swift
struct InVoiceDetailData : Codable {
    let id : Int?
    let unique_code : String?
    let organization_name : String?
    let company_name : String?
    let company_registration_number : String?
    let name : String?
    let job_name : String?
    let estimate_date : String?
    let estimate_type : String?
    let estimate_type_id : Int?
    let invoice_date : String?
    let invoice_count : Int?
    let total_amount : String?
    let phone_number : String?
    let invoices : [Invoices]?
}

struct Invoices : Codable {
    let invoice_no : Int?
    let invoice_id : Int?
    let amount : String?
    let payment_status : String?
    let is_pay_button : Bool?
}
```

**Read by InvoiceDetailPopUpVC:** `payment_status` is compared **lowercased** against `"paid"` → green *"Paid"*, Pay hidden. Otherwise the status label hides and Pay follows `is_pay_button`. The Pay call sends **`invoice_id`** — not `invoice_no`, not the parent `id`.

> `InVoiceDetailData` (capital V) is a **different type** from `InvoiceDetailData` (C.22/23). One letter apart, unrelated fields.

---

## C.16 `GET getSignature`

**Request:** none.

**Sample response — signature exists**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": {
    "id": 17,
    "user_id": 42,
    "file_path": "signatures/42.png",
    "file_url": "https://charlesh199.sg-host.com/storage/signatures/42.png"
  }
}
```

**Sample response — none yet (empty state, NOT an error)**
```json
{ "success": false, "status": 404, "message": "Signature not found" }
```

**Response type — two variants for the same endpoint:**

`LTLCVM.getSignature()` decodes `APIResponse<AuthData>` (struct as in C.1) and reads `file_url`.

`LTLCVM.getSignatureAPI()` decodes `APIResponse<SignatureData>` and reads `id` + `file_url` — `AfterAuth/LTLCModels/LTLCModel.swift:178-183`

```swift
struct SignatureData : Codable {
    let id : Int?
    let user_id : Int?
    let file_path : String?
    let file_url : String?
}
```

**Also declared but never used for parsing** — a hand-rolled envelope superseded by `APIResponse<SignatureData>`. `AfterAuth/LTLCModels/LTLCModel.swift:171-176`

```swift
struct GetSignatureModel : Codable {
    let success : Bool?
    let status : Int?
    let message : String?
    let data : SignatureData?
}
```

> `SignatureData`'s four fields are a subset of `AuthData`'s, so **one Kotlin class serves both call sites** — and also fits `getAllUserContractDetailData.authorized_signature` and `InvoiceDetailData.signature`.

> **`status == 404` must be silent.** A first-time user has no signature; a banner here is a bug.

---

## C.17 `POST addSignature` — multipart + file

**Request:** an **empty** `LTLCParam()` — every field nil, so no text parts are sent — plus a binary part named `signature`.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Signature saved",
  "data": {
    "id": 17,
    "user_id": 42,
    "file_path": "signatures/42.png",
    "file_url": "https://charlesh199.sg-host.com/storage/signatures/42.png"
  }
}
```

**Response type on iOS:** `APIResponse<AuthData>` — `AuthModule/AuthModels/AuthModel.swift:10-36`

```swift
struct AuthData:Codable {
    var id : Int?
    var organization_id: Int?
    var role: String?
    var username: String?
    var first_name: String?
    var last_name: String?
    var email: String?
    var email_verified_at: String?
    var country_code: String?
    var phone_number: String?
    var company_name: String?
    var company_registration_number: String?
    var company_size_id: Int?
    var apple_token: String?
    var google_token: String?
    var mobile_verified: Bool?
    var verification_link: String?
    var status: Bool?
    var auth_token: String?
    var company_size: String?
    var is_signup:Bool?
    var profile_photo_url: String?
    var file_path:String?
    var file_url:String?

}
```

**Read by this screen:** `id` → `signatureID`; whole object → `newprofileData`.

> The server returns a signature object, not a user. This parses only because every `AuthData` field is optional and `id`/`file_path`/`file_url` exist on both. **Android should declare `ApiResponse<SignatureData>`** — verify against a live response first.

---

## C.18 `POST addSignatureOnContractAgreement` — multipart + file

**Request:** `LTLCParam` with `signature_id`, `contract_agreement_id`, `estimate_and_contract_id` — plus a binary part named `signature` (PNG bytes sent as `image/jpeg`).

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Signature uploaded successfully",
  "data": {
    "id": 21,
    "user_id": 42,
    "file_path": "signatures/agreement_21.png",
    "file_url": "https://charlesh199.sg-host.com/storage/signatures/agreement_21.png"
  }
}
```

**Response type:** `APIResponse<SignatureData>` — `AfterAuth/LTLCModels/LTLCModel.swift:178-183`

```swift
struct SignatureData : Codable {
    let id : Int?
    let user_id : Int?
    let file_path : String?
    let file_url : String?
}
```

**Read by this screen:** nothing from `data` — only `status` and `message` (banner defaults to *"Signature uploaded successfully"*). The sheet dismisses and the parent re-fetches C.14.

---

## C.19 `POST addSignatureToOrder` *(dead — call site commented out)*

**Request that was intended:** `LTLCParam` with `order_id` (String) and `signature_id` (Int).
**Response type:** `APIResponse<AuthData>`, reading `data.id`.

Not reachable. Do not implement.

---

## C.20 `GET getAllUserInvoices?search=`
## C.21 `GET getAllUserOrders?search=`

**One struct, two endpoints** — each screen reads a different subset.

**Request:** `search` in the query string.

**Sample response — invoices**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    {
      "id": 7001,
      "contract_id": "CON-2026-0502",
      "order_id": null,
      "client_name": "Sarah Miller",
      "client_job_name": "Kitchen Remodel",
      "order_date": null,
      "phone_number": "5551234567",
      "client_contact_number": "5551234567",
      "organization_company_name": "Doe Renovations LLC",
      "organization_company_contact_number": "5559990000",
      "date": "05 Feb 2026",
      "client_user_type": "Home Owner",
      "total_amount": "5000.00",
      "is_pay_button": true,
      "payment_status": "Pending"
    }
  ]
}
```

**Sample response — orders**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    {
      "id": 8001,
      "contract_id": "CON-2026-0502",
      "order_id": "CO-2026-8001",
      "client_name": "Mark Chen",
      "client_job_name": "Bathroom Refit",
      "order_date": "18 Feb 2026",
      "phone_number": null,
      "client_contact_number": "5557778888",
      "organization_company_name": "Doe Renovations LLC",
      "organization_company_contact_number": "5559990000",
      "date": null,
      "client_user_type": null,
      "total_amount": "1800.00",
      "is_pay_button": true,
      "payment_status": "Pending"
    }
  ]
}
```

**Response type:** `APIResponse<[InvoiceListData]>` — `AfterAuth/LTLCModels/LTLCModel.swift:185-201`

```swift
struct InvoiceListData:Codable{
    var id:Int?
    var contract_id:String?
    var order_id:String?
    var client_name:String?
    var client_job_name:String?
    var order_date:String?
    var phone_number:String?
    var client_contact_number:String?
    var organization_company_name:String?
    var organization_company_contact_number:String?
    var date: String?
    var client_user_type: String?
    var total_amount:String?
    var is_pay_button:Bool?
    var payment_status:String?
}
```

**Field usage differs by screen:**

| UI element | Invoices (`ContractTVC.invoiceData`) | Orders (`OrdersTVC.orderData`) |
|---|---|---|
| Code | `contract_id` | `order_id` |
| Date | `date` | `order_date` |
| Phone | `phone_number` | `client_contact_number` |
| Subtitle | `client_user_type` | `organization_company_name` |
| **Pay button** | **`payment_status != "Paid"`** | **`is_pay_button == true`** |
| Amount | `"$ " + total_amount` | `"$ " + total_amount` |

> ⚠️ Different rules for the same button. Invoices ignore `is_pay_button`; Orders rely on it exclusively.

> `contract_id` / `order_id` are **Strings**; the row `id` is an **Int**. The Pay call uses the Int `id`.

---

## C.22 `GET getUserInvoiceDetail/{id}`
## C.23 `GET getUserOrderDetail/{id}`

**One struct, two endpoints**, rendered by one screen in two modes.

**Request:** `id` in the path (String, percent-encoded).

**Sample response — invoice**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": {
    "id": 7001,
    "contract_id": "CON-2026-0502",
    "order_id": null,
    "name": "Sarah Miller",
    "country_code": "+1",
    "phone_number": "5551234567",
    "company_name": "Doe Renovations LLC",
    "full_phone": "+15551234567",
    "address": "12 Oak Street, Austin, TX 78701",
    "job_name": "Kitchen Remodel",
    "amount": "5000.00",
    "total_price": null,
    "payment_status": 0,
    "status": 1,
    "is_paid": 0,
    "user_id": 42,
    "contact_id": 88,
    "estimate_and_contract_id": 501,
    "notes": "First milestone payment.",
    "signature": null,
    "contact": {
      "id": 88,
      "date": "12 Jan 2026",
      "user_type_id": 2,
      "job_name": "Kitchen Remodel",
      "first_name": "Sarah",
      "last_name": "Miller",
      "contact_number": "5551234567",
      "country_code": "+1",
      "email": "sarah@example.com",
      "user_type": "Home Owner",
      "project_address": "12 Oak Street",
      "project_city_state": "Austin, TX",
      "zip_code": "78701",
      "status": "Active",
      "files": []
    },
    "files": [
      {
        "id": 300,
        "type": 1,
        "object_id": "7001",
        "file_url": "https://charlesh199.sg-host.com/storage/uploads/plan.pdf",
        "file_path": "uploads/plan.pdf",
        "file_type": "pdf",
        "user_id": 42,
        "date": "05 Feb 2026",
        "time": "11:02",
        "description": "Floor plan"
      }
    ]
  }
}
```

**Sample response — order (signed and paid)**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": {
    "id": 8001,
    "contract_id": "CON-2026-0502",
    "order_id": "CO-2026-8001",
    "name": "Mark Chen",
    "company_name": "Doe Renovations LLC",
    "address": "44 Elm Road, Austin, TX 78702",
    "job_name": "Bathroom Refit",
    "amount": null,
    "total_price": "1800.00",
    "payment_status": 1,
    "is_paid": 1,
    "notes": "Additional tiling requested.",
    "signature": {
      "id": 21,
      "user_id": 42,
      "file_path": "signatures/21.png",
      "file_url": "https://charlesh199.sg-host.com/storage/signatures/21.png"
    },
    "contact": {
      "id": 91,
      "first_name": "Mark",
      "last_name": "Chen",
      "contact_number": "5557778888",
      "files": []
    },
    "files": []
  }
}
```

**Response type:** `APIResponse<InvoiceDetailData>` — `AfterAuth/LTLCModels/LTLCModel.swift:204-273`

```swift
struct InvoiceDetailData:Codable{
    var id:Int?
    var contract_id:String?
    var order_id:String?
    var name:String?
    var country_code:String?
    var phone_number:String?
    var company_name:String?
    var full_phone:String?
    var address:String?
    var job_name:String?
    var amount:String?
    var payment_status:Int?
    var total_price:String?
    var notes:String?
    var status:Int?
    var is_paid:Int?
    var user_id:Int?
    var contact_id:Int?
    var signature: authorizedSignatureData?
    var estimate_and_contract_id:Int?
    var contact:FullDetailData?
    var files:[filesArrData]?
}

struct authorizedSignatureData : Codable {
    let id: Int?
    let user_id: Int?
    let file_path: String?
    let file_url:String?
}
struct FullDetailData:Codable{
    var id: Int?
    var date:String?
    var user_type_id:Int?
    var job_name:String?
    var first_name:String?
    var last_name:String?
    var contact_number:String?
    var country_code:String?
    var alt_contact_number:String?
    var alt_country_code:String?
    var email:String?
    var alt_email:String?
    var user_type:String?
    var project_address:String?
    var project_city_state:String?
    var zip_code:String?
    var additional_address:Int?
    var alt_project_address:String?
    var alt_project_city_state:String?
    var alt_zip_code:String?
    var status_id:Int?
    var notes:String?
    var status:String?
    var files:[filesArrData]?
}

struct filesArrData:Codable{
    var id:Int?
    var type:Int?
    var object_id:String?
    var file_url:String?
    var file_path:String?
    var file_type:String?
    var user_id:Int?
    var date: String?
    var time: String?
    var description: String?
}
```

**Mode-dependent usage (InvoicesAnswerVC):**

| | Invoice mode (C.22) | Order mode (C.23) |
|---|---|---|
| Amount field | `amount` | `total_price` |
| Reference field | `contract_id` → "in relation to" | `order_id` → "change order" |
| **Pay shown when** | **`is_paid == 0`** | **`payment_status != 1`** |
| Populated via | `success()` | `getContractDetailData()` |

> ⚠️ `payment_status` is an **Int** here but a **String** on C.13 / C.20 / C.21. Same key, different type — do not share a class.

**Signature gating:** `signature != null` → button and field become non-interactive, remote image shown. Null → tapping opens the signature pad.

**Attachments:** `files[].file_url` ending `.pdf` (case-insensitive) renders a local PDF icon and is **not** downloaded; anything else is image-loaded.

---

## C.24 `POST stax/chargeCustomer` — multipart

**Request:** `ChargeCustomerParam` — `AuthModule/AuthModels/AuthModel.swift:102-109`

```swift
struct ChargeCustomerParam:Codable {
    var card_id:String?
    var amount:String?
    var object_type:String?
    var object_id:Int?
   
  
}
```

All six live call sites set `amount`, `object_type` and `object_id` only — **`card_id` stays nil and is not sent**. Only the unreachable PaymentMethodVC sets it.

**Sample success**
```json
{ "success": true, "status": 200, "message": "Payment successful" }
```

**Sample failure**
```json
{ "success": false, "status": 402, "message": "Card declined" }
```

**Response type on iOS:** `APIResponse<AuthData>` (struct as in C.1) — **nothing read from `data`**, only `status`.

**Android:** `ApiResponse<Unit?>`.

On `200` every calling screen refreshes its list/detail via the `getSignature()` callback.

---

## C.25 `GET stax/getUserCards`

**Request:** none.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    {
      "card_id": "c9f2a1b8-4e7d-4a10-9f33-2b81c5d7e004",
      "nickname": "Personal Visa",
      "person_name": "John Doe",
      "card_type": "visa",
      "card_last_four": "4242",
      "card_exp": "042028",
      "is_default": 1
    },
    {
      "card_id": "e1d4c7a3-9b22-4f61-8cc0-77a9e3b12f55",
      "nickname": null,
      "person_name": "John Doe",
      "card_type": "mastercard",
      "card_last_four": "8210",
      "card_exp": "112027",
      "is_default": 0
    }
  ]
}
```

**Response type:** `APIResponse<[cardArrData]>` — `AfterAuth/LTLCModels/LTLCModel.swift:275-280`

```swift
struct cardArrData:Codable{
    var card_id, nickname, person_name, card_type: String?
    var card_last_four, card_exp: String?
    var is_default: Int?

}
```

**Read by PaymentMethodVC:**
- `card_type` → brand icon: `"amex"` / `"visa"` / `"mastercard"`, anything else falls back to discover
- `card_last_four` → `"XXXX XXXX XXXX {last4}"`
- `card_exp` → **must be exactly 6 characters**; label takes `prefix(2)` + `suffix(2)` → `"Expires MM/YY"`. Any other length → `"Expires --/--"`
- `card_id` → sent as `card_id` on the charge call

> `is_default` is an **Int** (`0`/`1`), not a Bool. Note also that `card_exp` here reads as `MMYYYY`, while the add-card **request** sends `MMYY` (C.26) — request and response formats differ.

---

## C.26 `POST stax/addCard` — multipart

**Request:** `AddCardParam` — `AuthModule/AuthModels/AuthModel.swift:89-100`

```swift
struct AddCardParam:Codable {
    var full_name:String?
    var card_number:String?
    var card_cvv:String?
    var card_exp:String?
    var address_1:String?
    var address_city:String?
    var address_state:String?
    var address_zip:String?
    var address_country:String?
  
}
```

All nine fields are set by AddNewCardVC. `card_exp` is `MMYY` (e.g. `"0428"`).

**Sample response**
```json
{ "success": true, "status": 200, "message": "Card added successfully" }
```

**Response type on iOS:** `APIResponse<AuthData>` — nothing read from `data`.
**Android:** `ApiResponse<Unit?>`.

---

## C.27 `DELETE stax/deleteCard/{id}`
## C.28 `POST stax/createCustomer` — JSON `{}`

**Request:** C.27 takes `card_id` in the path; C.28 takes nothing.

**Sample response**
```json
{ "success": true, "status": 200, "message": "Card removed" }
```

**Response type on iOS:** `APIResponse<AuthData>` — nothing read from `data`.
**Android:** `ApiResponse<Unit?>`.

---

## C.29 `GET getAllItems/{unique_code}/{service_id}` — **raw, no envelope**

**Request:** both values in the path. A `param` dictionary exists in the signature but every call site passes `[:]`.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    {
      "service_id": 3,
      "name": "Cabinetry",
      "count": 2,
      "rooms": [
        {
          "id": 900,
          "room_name": "Kitchen",
          "description": "Replace all upper cabinets",
          "amount": "$4,200.00",
          "other": "Soft-close hinges"
        },
        {
          "id": 901,
          "room_name": "Pantry",
          "description": "New shelving",
          "amount": "$860.00",
          "other": null
        }
      ]
    }
  ]
}
```

**Response type:** `EstimatedListModel` decoded **directly** — no `APIResponse` wrapper. `AfterAuth/View/ContractEstimate/Estimate/Model/NewEstimateModel.swift:46-75`

```swift
struct EstimatedListModel:Codable{
    var success:Bool?
    var status:Int?
    var message:String?
    var data:[EstimatedListData]?
}

struct EstimatedListData:Codable{
    var service_id:Int?
    var name:String?
    var count:Int?
    var rooms: [RoomData]?
}

struct RoomData: Codable {
    let id: Int?
    let room_name: String?
    let description: String?
    let amount: String?
    let other: String?
//    let service_id: Int?
//    let name: String?
}
```

**Read by EstimateListUserVC:** renders **`data.first` only** — header = `data[0].name`, rows = `data[0].rooms`. `amount` is displayed verbatim (the server already includes `$` and commas); `description` renders as `"Description: {value}"` with an `"N/A"` fallback.

> Success gate is the **HTTP** status, not `body.status` — Stack B decodes on HTTP 200 and never inspects the body (§5.0.4).

---

## C.30 `GET getUserContractOrEstimateRoomDetail/{id}` — **raw, no envelope**

The most deeply nested response — 8 types, 4 levels. Drives the dynamic form in AddDemolitionVC.

**Request:** `id` (room id) in the path.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "data": {
    "id": 900,
    "room_id": 900,
    "estimate_and_contract_id": 501,
    "code": "EST-2026-0501",
    "service_id": 3,
    "coupon_code": "SPRING10",
    "description": "Full kitchen cabinetry replacement",
    "other": "Client supplies handles",
    "room_name": "Kitchen",
    "service_name": "Cabinetry",
    "grand_total": "4200.00",
    "subtotal": "4500.00",
    "code_discount": "200.00",
    "coupon_discount": "100.00",
    "total": "4200.00",
    "room_service_categories": [
      {
        "id": 610,
        "estimate_and_contract_id": 501,
        "estimate_and_contract_room_id": 900,
        "service_id": 3,
        "service_category_id": 55,
        "service_name": "Cabinetry",
        "category_name": "Demolition",
        "formFields": {
          "mainTitle": "Demolition Type",
          "mainPrice": "Unit Price",
          "mainQuantity": "Quantity",
          "mainTotalPrice": "Total",
          "mainNotes": "Notes",
          "mainDropdown": "Demolition Needed?",
          "hasDependent": true,
          "isDropdown": true,
          "dropdown_value": "yes",
          "hasMultiple": false,
          "hasDependentTitle": "Disposal Method",
          "extraFields": [ { "fieldName": "Comment", "id": 1, "name": "comment" } ],
          "multipleFieldsTitle": []
        },
        "room_service_category_details": [
          {
            "id": 7100,
            "estimate_and_contract_room_service_category_id": 610,
            "service_category_id": 55,
            "service_category_type_id": 12,
            "has_dependent_title_id": 3,
            "has_dependent_title": "Dumpster",
            "has_multiple": false,
            "quantity": 12,
            "unit_of_measure": "linear ft",
            "base_price": "35.00",
            "dropdown_value": "yes",
            "total_price": "420.00",
            "notes": "Remove existing uppers only",
            "price": "35.00",
            "category_name": "Demolition",
            "category_type": "Upper Cabinet Removal",
            "files": [
              {
                "id": 410,
                "file_path": "uploads/before.jpg",
                "file_type": "jpg",
                "file_url": "https://charlesh199.sg-host.com/storage/uploads/before.jpg"
              }
            ],
            "picture_catalog": {
              "id": 88,
              "file_path": "catalog/shaker.jpg",
              "url": "https://charlesh199.sg-host.com/storage/catalog/shaker.jpg"
            },
            "extra_field_data": [ { "fieldName": "Comment", "id": 1, "name": "Handle with care" } ],
            "multiple_fields": []
          }
        ]
      }
    ]
  }
}
```

**Response type:** `UserContractOrEstimateRoomDetailModel` decoded **directly**. Full file, verbatim — `AfterAuth/View/ContractEstimate/NewCabinets/Model/RoomDetailModel.swift:10-115`

```swift
struct UserContractOrEstimateRoomDetailModel: Codable{
    let success: Bool?
    let status: Int?
//    let message: String
    let data: UserContractOrEstimateRoomDetail?
}

struct UserContractOrEstimateRoomDetail: Codable{
    let id: Int?
    let room_id: Int?
    let estimate_and_contract_id: Int?
    let code: String?
    let service_id: Int?
    let coupon_code: String?
    let description: String?
    let other: String?
    let room_name: String?
    let service_name: String?
    let grand_total: String?
    let room_service_categories: [RoomServiceDetail]?
    let subtotal: String?
    let code_discount: String?
    let coupon_discount: String?
    let total: String?
}

struct RoomServiceDetail: Codable{
    let id : Int?
    let estimate_and_contract_id: Int?
    let estimate_and_contract_room_id: Int?
    let service_id: Int?
    let service_category_id: Int?
    let service_name: String?
    let category_name: String?
    let formFields: FormData?
    let room_service_category_details: [RoomServiceCategoryDetails]?
}

struct FormData: Codable{
    let mainTitle: String?
    let mainPrice: String?
    let mainQuantity: String?
    let mainTotalPrice: String?
    let mainNotes: String?
    let mainDropdown:String?
    let hasDependent : Bool?
    let isDropdown:Bool?
    let dropdown_value:String?
    let hasMultiple: Bool?
    let hasDependentTitle : String?
    let extraFields: [ExtraField]?
    let multipleFieldsTitle:[ExtraField]?
}

struct RoomServiceCategoryDetails: Codable{
    let id : Int?
    let estimate_and_contract_room_service_category_id : Int?
    let service_category_id : Int?
    let service_category_type_id : Int?
    let has_dependent_title_id : Int?
    let has_dependent_title : String?
    let has_multiple : Bool?
    let quantity : Int?
    let unit_of_measure : String?
    let base_price : String?
    let dropdown_value:String?
    let total_price : String?
    let notes : String?
    let price : String?
    let category_name : String?
    let category_type : String?
    let files : [Files]?
    let picture_catalog : PictureCatalog?
    let extra_field_data : [ExtraField]?
    let multiple_fields : [MultipleFieldData]?
}


struct Files : Codable {
    let id : Int?
    let file_path : String?
    let file_type : String?
    let file_url : String?
}

struct MultipleFieldData: Codable{
    let id:Int?
    let name:String?
    let field_id: Int?
    let field_name: String?
    let field_value_id: Int?
    let field_value: String?
    let unit_of_measure: String?
}

struct ExtraField: Codable{
    let fieldName: String?
    let id:Int?
    let name:String?
}

struct PictureCatalog: Codable {
    let id: Int?
    let file_path: String?
    let url: String?
}
```

**How this drives the dynamic form** — `formFields` supplies **labels and layout**, `room_service_category_details` supplies **values**:

| Flag | Effect |
|---|---|
| `isDropdown == true` | show the dropdown row, labelled `mainDropdown` |
| `hasMultiple == true` | hide the single-entry container; render the `multiple_fields` table |
| `hasDependent == true` | show the dependent field labelled `hasDependentTitle`, valued from `has_dependent_title` |
| `extraFields` non-empty | show the comment field labelled `extraFields[0].fieldName` (default *"Comment"*) |
| `dropdown_value == "no"` | render *"No"* and **hide** notes, price, quantity, total and the table |
| `dropdown_value != "no"` | render *"Yes"* and show them (container still respects `has_multiple`) |

Value formatting: quantity → `"{quantity} ({unit_of_measure})"`, or just `"{quantity}"` when the unit is empty. `base_price` and `total_price` are `$`-prefixed.

**Outer table:** a `room_service_categories` row whose `room_service_category_details` is empty is given **height 0** — hidden, not omitted.

> Three things to watch: `FormData` uses **camelCase** keys while the rest of the API is snake_case — except `dropdown_value`, which is snake_case inside the same struct. `PictureCatalog` uses the key **`url`**, not `file_url`. And `UserContractOrEstimateRoomDetailModel` has **no `message` field** — it is commented out at line 13.

---

## C.31 `GET serviceCategoryTypeList/{id}` — **raw, no envelope**

**Request:** `service_category_id` in the path.

**Sample response**
```json
{
  "success": true,
  "status": 200,
  "message": "Success",
  "data": [
    { "id": 12, "name": "Upper Cabinet Removal", "price": "35.00" },
    { "id": 13, "name": "Lower Cabinet Removal", "price": "42.00" }
  ]
}
```

**Response type:** `ServiceCategoryModel` decoded **directly**. Full file, verbatim — `AfterAuth/View/ContractEstimate/AddDemolitionVC/Model/ServiceCategoryModel.swift:10-20`

```swift
struct ServiceCategoryModel: Codable {
    let success: Bool
    let status: Int
    let message: String
    let data: [ServiceCategory]
}

struct ServiceCategory: Codable {
    let id: Int
    let name: String
    let price: String
}
```

> ⚠️ **The only non-optional model in the codebase.** If the server omits any of these seven fields, iOS decoding fails outright and the screen silently renders nothing. Make every field nullable on Android.

**Read by AddDemolitionVC:** stored in `serviceCategoryData` but **never rendered** — the screen builds its entire UI from the objects passed in via navigation (C.30). Fire-and-forget; Android may omit the call.

---

## C.32 `GET getDraftEstimateData` — **raw, dead, never called**

**Response type:** `NewEstimateModel` — `AfterAuth/View/ContractEstimate/Estimate/Model/NewEstimateModel.swift:8-61`

```swift
struct NewEstimateModel: Codable {
    let success: Bool?
    let status: Int?
    let message: String?
    let data: EstimateData?
}

struct EstimateData: Codable {
    let id: Int?
    let unique_code: String?
    let user_id: Int?
    let estimate_type_id: Int?
    let contact_id: Int?
    let authorized_signature_id: Int?
    let contract_agreement_id: Int?
    let coupon_code_id: Int?
    let contract_signature_id: Int?
    let coupon_code: String?
    let coupon_code_price: String?
    let discount: String?
    let sales_tax_included: Int?
    let tax_amount: String?
    let notes: String?
    let grand_total: String?
    let status: Int?
    let estimate_type: String?
    let authorized_signature: String?
    let contact: String?
    let agreement: String?
    let rooms: [RoomData]?
    let room_items: [RoomListData]?
    let rooms_total: String?
    let discount_amount: String?
    let coupon_amount: String?
    let agreement_signed: Bool?
    let authorized_signed: Bool?
}

struct RoomData: Codable {
    let id: Int?
    let room_name: String?
    let description: String?
    let amount: String?
    let other: String?
//    let service_id: Int?
//    let name: String?
}

struct RoomListData: Codable {
    let id: Int?
    let service_id: Int?
    let name: String?
    let items:Int?
}
```

**Do not implement.** Noted only as a warning: `EstimateData` declares `estimate_type`, `authorized_signature`, `contact` and `agreement` as **Strings**, whereas the live C.14 response returns them as **objects**. Reusing this struct would produce type-mismatch failures.

---

## C.33 Model reuse summary

Write once, share:

| Struct | Used by |
|---|---|
| `APIResponse<T>` | C.1–C.28 |
| `AuthData` | C.1, C.2, C.3, C.4, C.10, C.11, C.17 — plus the 10 no-payload calls that only read `status` |
| `SignatureData` | C.16, C.18 — shape also matches `Authorized_signature` (C.14) and `authorizedSignatureData` (C.22/23) |
| `filesArrData` | `ContactData.files` (C.14), `InvoiceDetailData.files` and `FullDetailData.files` (C.22/23) |
| `InvoiceListData` | C.20 **and** C.21 |
| `InvoiceDetailData` | C.22 **and** C.23 |
| `ExtraField` | `FormData.extraFields`, `FormData.multipleFieldsTitle`, `RoomServiceCategoryDetails.extra_field_data` |
| `ServiceCategory` | C.9/C.12 (dead) **and** C.31 |
| `RoomData` | C.29 (`EstimatedListData.rooms`) and C.32 (dead) |

Must **not** be merged despite similar names:

| Pair | Why |
|---|---|
| `InVoiceDetailData` (C.15) vs `InvoiceDetailData` (C.22/23) | One capital letter apart, entirely different fields |
| `payment_status` String (C.13, C.20/21) vs Int (C.22/23) | Same key, different type per endpoint |
| `status` on `APIResponse` (Int) vs on `AuthData` (Bool) | Same key, different type, same response |
| `Files` (C.30, 4 fields) vs `filesArrData` (C.22/23, 10 fields) | Different shapes |
| `ContactData` (C.14) vs `FullDetailData` (C.22/23) | The latter adds `job_name` |
| `Authorized_signature` vs `authorizedSignatureData` vs `SignatureData` | **Three identical structs** under three names — collapse to one on Android |

---

# Appendix D — Complete Swift Model Reference

Every `Codable` type in the project, grouped by source file, with the endpoints that use it. Use this to confirm nothing was missed.

| # | Struct | File | Used by |
|---|---|---|---|
| 1 | `APIResponse<T>` | `Extension/APIResponse.swift` | C.1–C.28 |
| 2 | `AuthData` | `AuthModule/AuthModels/AuthModel.swift` | C.1–C.8, C.10, C.11, C.17, C.19, C.24, C.26–C.28 |
| 3 | `SignUpAuthData` | `AuthModule/AuthModels/AuthModel.swift` | *local form state only — never parsed* |
| 4 | `AuthParam` | `AuthModule/AuthModels/AuthModel.swift` | request body: C.1–C.6 |
| 5 | `AddCardParam` | `AuthModule/AuthModels/AuthModel.swift` | request body: C.26 |
| 6 | `ChargeCustomerParam` | `AuthModule/AuthModels/AuthModel.swift` | request body: C.24 |
| 7 | `LTLCParam` | `AfterAuth/LTLCModels/LTLCModel.swift` | request body: C.11, C.17, C.18, C.19 |
| 8 | `getAllUserContractOrEstimateData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.13 |
| 9 | `getAllUserContractDetailData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.14 |
| 10 | `Estimate_type` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 |
| 11 | `Authorized_signature` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 |
| 12 | `ContactData` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 |
| 13 | `Agreement` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 — **5 HTML fields** |
| 14 | `Rooms` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 — *decoded, never displayed* |
| 15 | `RoomItems` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14 |
| 16 | `InVoiceDetailData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.15 |
| 17 | `Invoices` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.15 |
| 18 | `GetSignatureModel` | `AfterAuth/LTLCModels/LTLCModel.swift` | *never used* |
| 19 | `SignatureData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.16, C.18 |
| 20 | `InvoiceListData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.20, C.21 |
| 21 | `InvoiceDetailData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.22, C.23 |
| 22 | `authorizedSignatureData` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.22/23 |
| 23 | `FullDetailData` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.22/23 |
| 24 | `filesArrData` | `AfterAuth/LTLCModels/LTLCModel.swift` | nested in C.14, C.22/23 |
| 25 | `cardArrData` | `AfterAuth/LTLCModels/LTLCModel.swift` | C.25 |
| 26 | `UserContractOrEstimateRoomDetailModel` | `.../NewCabinets/Model/RoomDetailModel.swift` | C.30 |
| 27 | `UserContractOrEstimateRoomDetail` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 28 | `RoomServiceDetail` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 29 | `FormData` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 — **camelCase keys** |
| 30 | `RoomServiceCategoryDetails` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 31 | `Files` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 32 | `MultipleFieldData` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 33 | `ExtraField` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 |
| 34 | `PictureCatalog` | `.../NewCabinets/Model/RoomDetailModel.swift` | nested in C.30 — key is **`url`** |
| 35 | `NewEstimateModel` | `.../Estimate/Model/NewEstimateModel.swift` | C.32 *(dead)* |
| 36 | `EstimateData` | `.../Estimate/Model/NewEstimateModel.swift` | nested in C.32 *(dead)* |
| 37 | `RoomData` | `.../Estimate/Model/NewEstimateModel.swift` | nested in C.29 **(live)** and C.32 |
| 38 | `RoomListData` | `.../Estimate/Model/NewEstimateModel.swift` | nested in C.32 *(dead)* |
| 39 | `EstimatedListModel` | `.../Estimate/Model/NewEstimateModel.swift` | C.29 |
| 40 | `EstimatedListData` | `.../Estimate/Model/NewEstimateModel.swift` | nested in C.29 |
| 41 | `ServiceCategoryModel` | `.../AddDemolitionVC/Model/ServiceCategoryModel.swift` | C.31 — **non-optional** |
| 42 | `ServiceCategory` | `.../AddDemolitionVC/Model/ServiceCategoryModel.swift` | C.9/C.12, C.31 — **non-optional** |
| 43 | `ServerResponse` | `HelperClass/AFWrapperClass.swift` | 401 error-message extraction only |
| 44 | `LoginRequest` | `HelperClass/AFWrapperClass.swift` | *never instantiated — see warning below* |

**#43 — the 401 message extractor**, `HelperClass/AFWrapperClass.swift:420-424`

```swift
struct ServerResponse: Codable {
    var message: String?
    var code: Int?
    var status: Int?
}
```

Used only to pull `message` out of a 401 body before redirecting to Login.

**#44 — the trap**, `HelperClass/AFWrapperClass.swift:427-433`

```swift
struct LoginRequest: Encodable {
    let email: String
    let device_token: String
    let password: String
    let time_zone: String
    let device_type: Int
}
```

> ⚠️ **Never instantiated anywhere.** It declares `device_type` as an **Int** and adds a `time_zone` field. The real login (C.1) sends `AuthParam` with `device_type` as the **String** `"ios"` and no `time_zone`. Do not model Android's login request on this struct.

**Count:** 44 declared types — 37 used for parsing or requests, 7 unused (`SignUpAuthData` is local state; `GetSignatureModel` and `LoginRequest` are orphans; `NewEstimateModel`, `EstimateData`, `RoomListData` serve only the dead C.32; `RoomDetailModel` is referenced in commented-out code but **does not exist**).
