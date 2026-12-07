# iOS Input Field Validation Specification
### Source of truth: ContractWriterUser (iOS). Purpose: Android must match the validation and character limits below.

> Only rules that are **actually enforced in the iOS code** are listed. Where a field has no rule in iOS, it is marked **Not defined in iOS – Confirmation Required**.
>
> Many screens use a shared field class `CustomOutlinedFloatingTextField`. Its base typing rules (applied to every field using it) are:
> - Backspace always allowed.
> - If `allowLeadingSpace == false`: a leading space (first character) is blocked.
> - If `allowLeadingSpace == true`: a second consecutive space is blocked (no double spaces).
> - No maximum length by default unless a field-type flag (card / CVV / ZIP / password) applies.

---

## 1. Input Field Validation Table

| Screen | Field | Required | Min Length | Max Length | Allowed Characters | Validation Rules | Error Message |
|---|---|---|---|---|---|---|---|
| Sign Up | Username | Yes | 6 | Not defined – Confirmation Required | Letters, numbers, underscore only `^[A-Za-z0-9_]{6,}$` | Trimmed; not empty; min 6; no spaces (incl. interior); regex allow-list | `Please enter username` / `Username must be minimum 6 characters long` / `Username should not contain spaces` / `Username can contain only alphabets, numbers, and underscore` |
| Sign Up | Phone Number | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Not defined – Confirmation Required (no digit filter in code) | Trimmed; not empty only. No length/digit/format check | `Please enter phone number` |
| Sign Up | Email | Yes | — | Not defined – Confirmation Required | Email chars | Trimmed; not empty; regex `[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}` | `Please enter email address` / `Please enter a valid email address` |
| Sign Up | Password | Yes | 8 | Not defined – Confirmation Required | Must include upper, lower, digit, special `!@#$&*()_+=\|<>?{}[]~-` | Not empty; regex `^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[special]).{8,}$`. Not trimmed | `Please enter password` / `Password must be at least 8 characters long and include uppercase, lowercase, number, and special character` |
| Sign Up | Confirm Password | Yes | — | — | — | Not empty; must equal Password | `Please confirm your password` / `Passwords do not match` |
| Login | Email | Yes | — | Not defined – Confirmation Required | Email chars | Not empty; same email regex. Not trimmed | `Please enter your email address.` / `Please enter a valid email address.` |
| Login | Password | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Any | Not empty only (no complexity check on login) | `Please enter your password` |
| Forgot Password | Email | Yes | — | Not defined – Confirmation Required | Email chars | Not empty; same email regex. Not trimmed | `Please enter your email address.` / `Please enter a valid email address.` |
| Verification Code (OTP) | OTP boxes ×6 | Yes | 6 (all boxes filled) | 1 per box (6 total) | Not defined – Confirmation Required (no digit-only filter) | All 6 boxes must be non-empty; 1 char per box, auto-advance | `Please Fill OTP` / `Invalid otp. Please check and try again` |
| Edit Profile | Username | Yes | 6 | Not defined – Confirmation Required | Letters, numbers, underscore `^[A-Za-z0-9_]+$` | Trimmed; not empty; min 6; no spaces; regex allow-list | `Please enter username` / `Username must be minimum 6 characters long` / `Username should not contain spaces` / `Username can contain only alphabets, numbers, and underscore` |
| Edit Profile | Phone Number | No | Not defined – Confirmation Required | Not defined – Confirmation Required | Not defined – Confirmation Required | None (no empty/length/format check) | None |
| Change Password | Old Password | Not defined – Confirmation Required | Not defined – Confirmation Required | Not defined – Confirmation Required | Any except space | Space blocked while typing. No empty/length/complexity check in app | None (server-side) |
| Change Password | New Password | Not defined – Confirmation Required | Not defined – Confirmation Required | Not defined – Confirmation Required | Any except space | Space blocked while typing. No length/complexity check in app | None (server-side) |
| Change Password | Confirm Password | Not defined – Confirmation Required | — | — | Any except space | Space blocked while typing. **No confirm-match check in app** | None (server-side) |
| Add New Card | Cardholder Full Name | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Any (leading space allowed, no double space) | Trimmed; not empty | `Please enter the cardholder's full name.` |
| Add New Card | Card Number | Yes | 16 | 16 (digits) | Digits only; auto-formatted `XXXX XXXX XXXX XXXX` | Digits only; max 16 while typing; exactly 16 at submit. No Luhn/brand check | `Please enter a valid 16-digit card number.` |
| Add New Card | Expiration Date | Yes | — | — | Picker `MM/yyyy` | Not past (year>now OR year==now && month>=now); submitted as `MMYY` | `The expiration date is invalid or expired.` / `Please enter a valid expiration date` |
| Add New Card | CVV | Yes | 3 (submit) | 4 (typing) / 3 (submit) | Digits only | Digits only; max 4 while typing; **exactly 3 at submit** | `Please enter a valid CVV code.` |
| Add New Card | Street Address | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Any (no leading space) | Trimmed; not empty | `Please enter street address.` |
| Add New Card | City | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Any (no leading space) | Trimmed; not empty | `Please enter city.` |
| Add New Card | State | Yes | Not defined – Confirmation Required | Not defined – Confirmation Required | Any (no leading space) | Trimmed; not empty | `Please enter state.` |
| Add New Card | ZIP Code | Yes | 5 | 6 | Digits only | Digits only; max 6 while typing; min 5 at submit; all digits | `Please enter a valid ZIP code.` |
| Add New Card | Country | Yes | — | — | Any (no leading space) | Trimmed; not empty | `Please select country.` |
| Payment Terms | Signature | Yes | — | — | — | Signature image required (unless already signed) | `Signature is required` |
| Orders | Search | No | — | Not defined – Confirmation Required | Any | None (0.6s debounce live search) | None |
| Invoices | Search | No | — | Not defined – Confirmation Required | Any | None (0.6s debounce live search) | None |
| Contract Estimate | Search | No | — | Not defined – Confirmation Required | Any | None (0.6s debounce live search) | None |
| Add Contact Details | Contact Number | No | Not defined – Confirmation Required | Not defined – Confirmation Required | Numeric keypad (no filter) | Keyboard `.numberPad` only; no length/required check | None |
| Add Contact Details | Project Zip | No | Not defined – Confirmation Required | Not defined – Confirmation Required | Numeric keypad (no filter) | Keyboard `.numberPad` only; no length/required check | None |
| Add Contact Details | First / Last Name, Job Name, Email, Alt Email, Address, City/State, User Type, Type of Estimate | No | Not defined – Confirmation Required | Not defined – Confirmation Required | Any | None | None |
| New Estimate | All fields (contract no., totals, coupon, notes, job, address, etc.) | Display-only | — | — | — | Populated from API; not user-validated | None |
| Add Demolition | All fields | Display-only | — | — | — | Populated from API; not user-validated | None |
| Combine Data / Cabinets | All fields | Display-only | — | — | — | Populated from API; not user-validated | None |
| Note / Description | Note text view | Display-only | — | Not defined – Confirmation Required | Any | No length limit; text not saved back | None |
| Invoices Answer | All 12 fields | Display-only | — | — | — | Populated from API; not user-validated | None |

---

## 2. Character Limit Summary

*Only limits actually enforced in iOS code.*

| Field | Screen | Minimum | Maximum |
|---|---|---|---|
| Username | Sign Up | 6 | Not defined in iOS – Confirmation Required |
| Username | Edit Profile | 6 | Not defined in iOS – Confirmation Required |
| Password | Sign Up | 8 | Not defined in iOS – Confirmation Required |
| Card Number | Add New Card | 16 | 16 |
| CVV | Add New Card | 3 (at submit) | 4 (typing) / 3 (submit) |
| ZIP Code | Add New Card | 5 | 6 |
| OTP (per box) | Verification Code | 1 | 1 (6 boxes = 6 total) |
| Phone Number | Sign Up / Edit Profile | Not defined in iOS – Confirmation Required | Not defined in iOS – Confirmation Required |
| Email | Sign Up / Login / Forgot | Not enforced | Not defined in iOS – Confirmation Required |
| Old/New/Confirm Password | Change Password | Not defined in iOS – Confirmation Required | Not defined in iOS – Confirmation Required |
| All other text fields | All screens | Not defined in iOS – Confirmation Required | Not defined in iOS – Confirmation Required |

---

## 3. Additional Field-Specific Validation

**Email (Sign Up, Login, Forgot Password)**
- Regex: `[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}` (matched via `NSPredicate MATCHES`, i.e. full-string match).
- Trimmed for validation on Sign Up only; Login/Forgot do not trim; the raw (untrimmed) value is still what gets submitted on Sign Up.

**Password (Sign Up only)**
- Regex: `^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[!@#$&*()_+=|<>?{}[]~-]).{8,}$`
- Requires ≥1 uppercase, ≥1 lowercase, ≥1 digit, ≥1 special char, min length 8. No maximum. Not trimmed.
- Login checks non-empty only. Change Password screen only blocks the space character while typing — no length/complexity/match enforced in the app (server-side).

**Username (Sign Up & Edit Profile)**
- Min 6; no spaces (leading, trailing, or interior); allow-list letters/numbers/underscore. No max length in code.

**Card Number**
- Digits only, auto-formatted with a space every 4 digits; capped at 16 digits while typing; must be exactly 16 digits (spaces stripped) at submit. No Luhn or card-brand validation despite CCValidator being imported.

**CVV** — digits only; up to 4 while typing but must be **exactly 3** at submit (a 4-digit CVV cannot be submitted — flag for Android).

**ZIP Code** — digits only; up to 6 while typing; minimum 5 at submit. Effective range 5–6 digits.

**Expiration Date** — chosen via month/year picker, displayed `MM/yyyy`; must not be in the past; sent to API as `MMYY`.

**OTP** — six single-character boxes with auto-advance on entry and auto-back on delete; all six required. No digit-only restriction and no numeric keyboard set in code.

**Whitespace handling (shared `CustomOutlinedFloatingTextField`)**
- Fields with `allowLeadingSpace = false` (Street, City, State, Country, Expiry, most fields): block a leading space.
- Cardholder Name uses `allowLeadingSpace = true`: leading space allowed, but consecutive double spaces blocked.
- Password-flagged fields: block all spaces.

**Signature (Payment Terms)** — a signature image is required to proceed; error `Signature is required`. (The Signature pop-up itself shows no error when empty — it silently does nothing.)

---

## 4. Confirmation Required Items (not defined / ambiguous in iOS)

1. **Maximum length for almost every text field** — no max is enforced for Username, Email, Password, Phone, Name, Address, City, State, Country, Notes, Search, and all display fields. Confirm intended maximums.
2. **Phone Number** — no length, digit-only, or format validation, and no required check on Edit Profile. Confirm expected format/length (e.g. 10 digits) and whether required.
3. **Change Password screen** — no empty check, no min/max length, no complexity, and **no confirm-password match** in the app (only spaces blocked). Confirm whether Android should enforce these client-side or defer to server.
4. **OTP** — no numeric-only restriction / numeric keyboard, and paste of a multi-character string lands in a single box. Confirm digits-only + length 6.
5. **CVV mismatch** — typing allows 4 digits but submit requires exactly 3. Confirm whether 3 or 3–4 (Amex) should be allowed.
6. **Email maximum length** and whether email should be trimmed before submit (currently untrimmed value is sent).
7. **Emoji / Unicode handling** — no explicit emoji/Unicode blocking anywhere except allow-list fields (Username, digit fields). Confirm whether emoji should be blocked on free-text fields (Name, Notes, Address, etc.).
8. **Display-only fields** (New Estimate, Add Demolition, Combine Data, Invoices Answer, Add Contact Details free-text fields) — these are populated from the API and not validated in iOS. Confirm whether Android will make any of these editable and, if so, what rules apply.
9. **Contact Number / Project Zip (Add Contact Details)** — only `.numberPad` keyboard set; no length or required rules. Confirm intended limits.

---

*Generated from the iOS codebase; every rule above is traceable to enforced code. Items in section 4 have no corresponding rule in iOS and need a product decision before Android implementation.*
