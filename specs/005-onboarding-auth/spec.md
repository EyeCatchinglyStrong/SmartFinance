# Feature Specification: Onboarding, Permissions, Phone OTP Auth & App Lock

**Feature Branch**: `005-onboarding-auth` (implementation on `sprint1/feat/onboarding-auth`; may split into `sprint1/feat/core-auth`, `sprint1/feat/app-onboarding`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "Implement screens S01 and S16 and their dependencies in front, back, and devops." Planning decisions (2026-11-06): M03 and M04 are in scope; OTP uses a pluggable provider with a fake plus one real adapter, **Ferz (ferzz.ir)**; login only (no sync); CAPTCHA uses **ALTCHA** proof-of-work; RBAC, rate limiting, and token security must satisfy rubric #2, #29, #55, #62.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S01 `docs/design-system/screens/s01_splash_permissions.{html,png}`; M03 `m03_sms_permission_modal.{html,png}`; S16 `s16_auth_login_signup.{html,png}`; M04 `m04_app_lock_modal.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `ReceiptStamp`, `ReceiptButton` (primary, ghost), `ReceiptSheet` (M03), `SegmentedToggle` (SMS/Bale), `ReceiptTextField` (phone), `OtpBoxes`, `NumericKeypad` (pin), `PinDots`, `InlineErrorBanner`, `ReceiptSnackbar` (from 004).
- **Design-system additions required**: (1) **PIN setup / confirm** state of M04 (no mockup shows first-time PIN creation); (2) **Permission-denied fallback** state of S01 (notification-only or manual mode, listed in scope §4 S01 states but not drawn); (3) **OTP error states** of S16 (wrong code, expired code, rate-limited) are not drawn. Mockup file `c06_onboarding_auth_states.{html,png}` must be approved before those states are built.
- **Human designer approval**: S01, S16 Approved; M03, M04 Approved. c06 Pending.
- **Approver and date**: Mohammad Yavari — S01 2026-10-31; S16, M03, M04 2026-11-06; c06 pending.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

A new user must reach a working app without an account (guest-first, INV-3) and understand that bank SMS stay on the phone (INV-1, S01/M03 promises). Users who want backup (later sync) sign in with their phone via a one-time code sent by SMS or the Bale messenger. Anyone can protect the app with a PIN or fingerprint. The backend needs a device identity for anonymous calls (catalog, classification) and a user identity after login. It also needs roles (user/admin) and abuse protection on the code-sending endpoint.

Ferz (ferzz.ir) only **delivers** codes (SMS or Bale/Eitaa/Telegram via one `/send` call). SmartFinance generates, stores, expires, and verifies codes itself.

## Clarifications

### Session 2026-11-06

- Q: Which OTP delivery provider? → A (user): Ferz. It is delivery-only, so code generation and verification are ours. The S16 SMS and Bale channels both go through the one Ferz adapter.
- Q: Which CAPTCHA? → A (user): ALTCHA proof-of-work, self-hosted, verified server-side. The device solves it invisibly before requesting a code.
- Q: What does login give the user in Sprint 1, without sync? → A: An account linked to this device (phone verified, role, tokens) and the "signed in" state. Backup and restore arrive with sync later. S16's copy about backup stays as approved, and the app shows no restore step yet.
- Q: Does a guest talk to the server at all? → A: Only when online and only for anonymous services (catalog, classification). The device registers an anonymous identity (a device key pair) on first network use. It never sends phone, SMS, or account data.
- Q: How long do codes and tokens live? → A: OTP: 5 digits, valid 120 s, resend after 60 s (S16 countdown), max 5 wrong tries per code, max 5 sends per phone per hour and 20 per day. Access token: 15 min. Refresh token: 30 days, rotated on every use, and reusing an old one revokes the whole device session (backend-architecture §9).
- Q: How are admins created? → A: Only by an operator command (`api admin grant --phone …`), audited. There is no self-service. Sprint 1 has one admin-only endpoint (aggregate stats, no per-user data, INV-9) to prove RBAC returns 403 for users.
- Q: What is the default auto-lock delay for the app lock? → A: 60 seconds in background (Settings screen S14, where it becomes configurable, is out of Sprint 1).
- Q: What happens after 5 wrong PINs? → A: Escalating cooldown (30 s, 1 min, 5 min, then 15 min each). Biometric unlock is still offered. No data wipe.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - First launch: privacy promise, permissions, start as guest (Priority: P1)

A new user opens the app and sees S01: the promise that SMS stay on the phone, card numbers and names are removed, and storage is encrypted. They can read why SMS access is needed (M03), grant SMS and notification access, or continue without permissions. Either way they land on the Dashboard with no account. On later launches they go straight to the Dashboard (or the lock screen if a lock is set).

**Why this priority**: Every user passes through it, and it is the first impression of the privacy promise (INV-1/2/3).

**Independent Test**: Fresh install on an emulator in airplane mode: complete onboarding three ways (grant all, grant notifications only, skip) and confirm the stored permission state, the landing screen, and that no network call happened.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** the app opens, **Then** S01 appears with the approved content, and no network request is made.
2. **Given** S01, **When** the user taps «چرا پیامک؟», **Then** M03 opens with the approved content, and «متوجه شدم؛ تأیید دسترسی و ورود» starts the permission requests.
3. **Given** the user grants SMS permission, **When** asked for notification access, **Then** the app opens the system notification-listener settings, and on return records each permission result in `app_settings.permissions_state_json`.
4. **Given** the user denies SMS but grants notification access, **Then** the app continues in notification-only mode and shows the approved denied-state explanation (c06), with a way to grant later.
5. **Given** the user taps «فعلاً بدون دسترسی ادامه بده», **Then** they land on the Dashboard in manual mode, and nothing is requested.
6. **Given** onboarding is complete, **When** the app is opened again, **Then** S01 is skipped (cold start to Dashboard in under 1.5 s on a mid-range device), or the lock screen shows first if the app lock is on.
7. **Given** the user later grants a permission from the OS settings, **When** the app resumes, **Then** the stored state updates without restarting onboarding.

---

### User Story 2 - Sign in with phone and one-time code (Priority: P1)

A guest opens S16 (from onboarding or later from a "sign in" entry), enters an Iranian mobile number, picks SMS or Bale, and receives a 5-digit code. They enter it (auto-advancing boxes, paste supported) before the 60-second resend timer runs out, and the device becomes linked to their account. They can always continue as a guest instead.

**Why this priority**: Rubric #29 (token security), #62 (CAPTCHA), #55 (rate limiting), #17 (transactions). It is also the base for later sync.

**Independent Test**: With the fake provider (local) and the Ferz adapter (staging), complete sign-in for a new and a returning phone. Then exercise wrong code, expired code, resend, rate limit, and the guest bypass.

**Acceptance Scenarios**:

1. **Given** S16, **When** the user types `09123456789`, `۰۹۱۲۳۴۵۶۷۸۹`, or `+989123456789`, **Then** it is normalized to `+989123456789` and displayed as `۰۹۱۲ ۳۴۵ ۶۷۸۹`. Non-mobile or malformed numbers show an inline error and the send button stays disabled.
2. **Given** a valid number and channel, **When** the user taps send, **Then** the app solves the CAPTCHA invisibly, requests a code, shows «کد به شماره ارسال شد», starts a 60 s countdown, and focuses the first OTP box.
3. **Given** the correct code within 120 s, **When** entered, **Then** the device is linked to the user account (created if new) in one atomic operation, tokens are stored in secure storage, and the user returns to where they started S16, signed in.
4. **Given** a wrong code, **Then** an inline error shows the remaining tries. After 5 wrong tries the code is burned and the user must request a new one.
5. **Given** an expired code (> 120 s), **Then** the user sees an expired message and the resend button.
6. **Given** more than 5 sends per phone per hour (or the other limits), **Then** the server answers 429 with `Retry-After` and rate-limit headers, and the app shows the wait time.
7. **Given** the user taps «صرف‌نظر و ادامه به عنوان کاربر مهمان (آفلاین)», **Then** they return as a guest with nothing sent.
8. **Given** no network, **Then** S16 explains that sign-in needs internet, and the guest bypass still works.
9. **Given** a signed-in user taps logout (debug-menu entry in Sprint 1, S14 later), **Then** the refresh token is revoked server-side, local tokens are erased, and the app returns to guest mode with local data untouched.

---

### User Story 3 - Protect the app with PIN or fingerprint (Priority: P2)

A user turns on the app lock from the Dashboard lock button, sets a 4-digit PIN (twice), and optionally enables fingerprint. After the app has been in the background for more than 60 s, M04 appears before any financial content is visible.

**Why this priority**: A promised privacy feature (S01 «قفل اختصاصی», M04), but the app works without it.

**Independent Test**: Enable the lock, background the app for 61 s, return, and unlock with PIN and with biometric (emulator fingerprint). Enter wrong PINs to see the cooldown.

**Acceptance Scenarios**:

1. **Given** the lock is off, **When** the user taps the S02 lock button, **Then** the PIN setup flow (c06) asks for a PIN and a confirmation. A mismatch shows an error and restarts confirmation.
2. **Given** the lock is on and the app was in background > 60 s (or was killed), **When** it returns, **Then** M04 covers the screen before content renders, and the app switcher thumbnail does not show financial content (secure flag while locked).
3. **Given** M04, **When** the correct PIN is entered, **Then** the app unlocks to the previous screen.
4. **Given** biometric is enabled and available, **Then** M04 offers it immediately. Failure or cancel falls back to PIN.
5. **Given** 5 wrong PINs, **Then** a cooldown of 30 s starts (then 1 min, 5 min, 15 min), shown on M04. Biometric remains available.
6. **Given** the user turns the lock off, **Then** the PIN must be entered first.

---

### User Story 4 - Backend identity, roles, and abuse protection (Priority: P1)

The backend issues anonymous device identities, signs short-lived access tokens, rotates refresh tokens, enforces roles on every protected route (403 for wrong role), protects the code-sending endpoint with CAPTCHA and rate limits, and records security events in the audit log.

**Why this priority**: Every later server call (006 catalog, 007 classify, 010 crypto) uses these identities. Rubric #2, #17, #29, #31, #55, #62.

**Independent Test**: Run the API integration suite: device register → guest token → OTP send (with and without CAPTCHA) → verify → user token → refresh rotation → reuse detection → admin endpoint as user (403) and as admin (200) → logout.

**Acceptance Scenarios**:

1. **Given** a new device public key and a signed challenge, **When** the device registers, **Then** it gets a device ID, an access token (role `guest`), and a refresh token. A replayed or badly signed challenge gets 401.
2. **Given** an OTP send request without a valid, unused CAPTCHA solution, **Then** the API answers 422 (`captcha-required`). A reused solution is rejected.
3. **Given** a correct OTP verify, **Then** in one database transaction the user is created or found (by phone HMAC), the device is linked, and an audit entry is written. If any step fails, nothing is committed (rollback test).
4. **Given** a refresh token, **When** used, **Then** a new pair is issued and the old one invalidated. **When** the old one is used again, **Then** all tokens for that device are revoked and the event is audited.
5. **Given** a `user` token on an `/admin/v1/*` route, **Then** 403 problem document. **Given** an `admin` token, **Then** 200 with aggregate counts only (no phones, no per-user rows).
6. **Given** any authenticated request, **Then** logs include `user_id` (or `device_id` for guests) as well as `request_id` (rubric #26), and never the phone number or token.
7. **Given** the provider is down or times out (3 s), **Then** the send request fails with 503 problem `otp-delivery-unavailable`, no rate-limit slot is consumed, and the fake provider is never used in production.

### Edge Cases

- Same phone signs in from a second device: allowed; both devices are linked; each has its own refresh session. (Single-writer sync is a later concern.)
- A guest device with local data signs in to a phone that already has an account: the device links; nothing is merged or uploaded in Sprint 1.
- Clock skew on the device: token expiry is enforced server-side only; the app refreshes on 401.
- The user switches channel (SMS ↔ Bale) mid-flow: a new code is required; the old code is invalidated.
- The user is not on Bale or hasn't started the Ferz bot: delivery may fail silently. After 60 s, S16 suggests switching to SMS.
- Keystore unavailable or biometric enrollment changes: biometric is disabled until re-enabled; PIN still works.
- App killed while locked: on next launch the lock shows before the Dashboard.
- Permission revoked while the app runs: the stored state updates on resume; capture (006) stops gracefully.
- Phone numbers with Persian/Arabic digits, spaces, or dashes: normalized; non-`09xx` mobile prefixes rejected.

## Requirements *(mandatory)*

### Functional Requirements

**Mobile — onboarding (S01, M03)**

- **FR-001**: The app MUST show S01 on first launch exactly as approved, with no network calls during onboarding.
- **FR-002**: M03 MUST open from S01 («چرا پیامک؟») and its confirm button MUST start the permission flow.
- **FR-003**: The app MUST request `READ_SMS` + `RECEIVE_SMS` (runtime), then direct the user to notification-listener access (system settings), and store the result per permission (`granted`, `denied`, `permanently_denied`, `not_asked`) in `app_settings.permissions_state_json`.
- **FR-004**: The app MUST support three resulting modes, `full`, `notification_only`, and `manual`, exposed through a Riverpod `captureModeProvider` that feature 006 reads.
- **FR-005**: `onboarding_completed_at` MUST be set once the user leaves S01 by any path, and later launches MUST skip S01.
- **FR-006**: The 001 `redirect` hook MUST route: not onboarded → `/`; locked → `/lock`; else the requested route.

**Mobile — sign-in (S16)**

- **FR-010**: S16 MUST normalize Iranian mobile numbers (Persian/Arabic/Latin digits, `0`, `98`, `+98` prefixes, separators) to E.164 `+989XXXXXXXXX` and validate the `9` mobile prefix.
- **FR-011**: S16 MUST offer the SMS and Bale channels (approved toggle), a 5-box OTP entry with auto-advance and paste, a 60 s resend countdown, and the guest bypass.
- **FR-012**: The app MUST obtain an ALTCHA challenge, solve it off the UI thread, and include the solution in the send request.
- **FR-013**: Tokens MUST be stored only in Keystore-backed secure storage, never in the database, logs, or crash reports. The API client MUST refresh on 401 once, then fall back to guest.
- **FR-014**: The app MUST expose the auth state (`guest`, `signedIn(userId, maskedPhone)`) as a provider for later screens (S14 and others).

**Mobile — app lock (M04)**

- **FR-020**: The app MUST support a 4-digit PIN, stored only as a salted slow hash (Argon2id or PBKDF2-HMAC-SHA256 ≥ 210,000 iterations) in secure storage, and optional biometric unlock (Class 3 / strong).
- **FR-021**: Auto-lock MUST trigger after 60 s in background or on cold start, and MUST cover the UI before any financial content renders. Android `FLAG_SECURE` is on while the lock screen shows.
- **FR-022**: Wrong-PIN cooldown MUST escalate per the clarification and persist across app restarts.

**Backend — identity & tokens**

- **FR-030**: `POST /v1/devices/register`: the device sends its Ed25519 public key plus a signature over a server-issued nonce (`POST /v1/devices/challenge`). It receives `device_id` and a guest token pair. A nonce is single-use and valid 60 s.
- **FR-031**: Access tokens MUST be JWTs signed with Ed25519 (EdDSA), 15 min TTL, claims `sub` (user or device ID), `did` (device ID), `role` (`guest|user|admin`), `aud` (`app` or `admin`), `iat`, `exp`, `jti`. The signing key comes from a secret (env/file), never from code, with a `kid` header for rotation.
- **FR-032**: Refresh tokens MUST be opaque random 256-bit values, stored as SHA-256 hashes in Redis per device with 30-day TTL, rotated on every use, with reuse detection that revokes the device's whole token family (backend-architecture §9).
- **FR-033**: `POST /v1/auth/logout` MUST revoke the device's refresh family. `DELETE` of tokens for all devices of a user is available to admins only in Sprint 1 (support case).
- **FR-034**: `GET /v1/me` MUST return the user ID, masked phone (`۰۹۱۲ *** ۶۷۸۹` format given by the server as `0912***6789`), role, and linked-device count for user tokens, and 403 for guest tokens.

**Backend — OTP**

- **FR-040**: `POST /v1/auth/otp/send` (guest or user token, ALTCHA solution, phone, channel `sms|bale`) MUST generate a 5-digit code with a CSPRNG, store `HMAC-SHA256(server_key, phone_hmac‖code)` in Redis with 120 s TTL and an attempt counter, and deliver it through the configured `OTPProvider`.
- **FR-041**: `POST /v1/auth/otp/verify` MUST compare in constant time, burn the code after success or after 5 failures, and on success run the user upsert + device link + audit insert in one UnitOfWork transaction, returning a user token pair.
- **FR-042**: The `OTPProvider` port MUST have adapters `fake` (logs a masked code with request ID in non-production, and exposes the last code to integration tests through a test-only hook) and `ferz` (HTTP `POST {FERZ_BASE_URL}/send`, body `{token, destination: "98…" without +, action: "sms"|"sam", payload: {code} or {messenger_type:"bale", code}}`, 3 s timeout, no retries on 4xx, one retry on 5xx). Production startup MUST fail if the provider is `fake`.
- **FR-043**: The SMS text MUST be minimal and contain no app data besides the code (Ferz sends a code-only payload).

**Backend — abuse protection**

- **FR-050**: `GET /v1/auth/captcha` MUST issue an ALTCHA challenge (HMAC-signed, SHA-256, difficulty tuned so a mid-range phone solves it in ≤ 1.5 s, 5-minute expiry). Solutions MUST be verified server-side and are single-use (stored in Redis until expiry). If verification is impossible (key misconfigured), the endpoint fails closed, and the documented fallback is the stricter per-IP rate limit (FR-051), which always applies.
- **FR-051**: Rate limits (Redis token buckets, keyed by HMAC'd phone, device ID, and client IP): OTP send 5/phone/hour, 20/phone/day, 10/device/hour, 30/IP/hour; OTP verify 10/device/10 min; device register 10/IP/hour; refresh 60/device/hour. Responses MUST carry `RateLimit-Limit`, `RateLimit-Remaining`, `RateLimit-Reset`, and 429 MUST carry `Retry-After` and a problem document `rate-limited`.
- **FR-053**: OTP send MUST respond identically (status, body, timing within ±50 ms) whether or not the phone has an account. Whether the user is new is revealed only after successful verification (anti-enumeration).
- **FR-054**: The client IP for rate limiting MUST come from `X-Forwarded-For` only when the direct peer is in `TRUSTED_PROXY_CIDRS` (the edge proxy). Otherwise the peer address is used.
- **FR-055**: Concurrent refresh with the same token within 10 s MUST return the same new pair (grace window) instead of triggering reuse detection. After 10 s, reuse revokes the family.
- **FR-052**: All auth inputs MUST be validated by `Receive[T]` (lengths, formats, enums) and rejected with 422 problem documents (rubric #31).

**Backend — RBAC & audit**

- **FR-060**: An `AuthMiddleware` MUST verify signature, `exp`, `aud`, and revocation (`jti` deny-list for logged-out access tokens until expiry), and a `RequireRole(...)` middleware MUST guard routes. `/admin/v1/*` requires `role=admin` and `aud=admin`.
- **FR-061**: `GET /admin/v1/stats` MUST return only aggregates: counts of users, devices (guest/linked), OTP sends and failures in the last 24 h. It returns no per-user rows (INV-9).
- **FR-062**: `api admin grant --phone <E.164>` and `api admin revoke --phone …` subcommands MUST change roles and write audit entries. They are operator-only (CLI, not HTTP).
- **FR-063**: Audit entries MUST be written for: device registered, OTP sent (channel, no phone), OTP verify success/failure, user created, device linked, refresh reuse detected, logout, role changed, admin endpoint access.
- **FR-064**: Each user MUST get a DEK at creation (AES-256-GCM), wrapped by the KEK from config (`KEK_ID` + key material from a secret); the phone is stored only as `phone_hmac` (pepper from a secret) and `phone_enc` (DEK) per spec 003.

**Contracts & tests**

- **FR-070**: All endpoints MUST be added to `services/core/api/openapi.yaml` in this plan, with 200 and 4xx examples for each (rubric #4).
- **FR-071**: API integration tests MUST cover 200, 401, 403, 404 (unknown device), 409 (duplicate key registration), 422, 429, and 503 for the auth endpoints (rubric #10). External services (Ferz, clock) are mocked; Postgres and Redis are real (testcontainers).
- **FR-072**: At least two mobile end-to-end flows MUST run on an emulator (Patrol): (a) onboarding skip → Dashboard placeholder; (b) S16 sign-in with the fake provider → signed-in state. Screenshots are captured on failure (rubric #11).

### Key Entities

- **Device identity**: device ID, public key, linked user, last seen, revoked (core `devices`, spec 003).
- **User**: phone HMAC, encrypted phone, role, wrapped DEK (core `users`).
- **OTP challenge** (Redis): code HMAC, channel, attempts, expiry.
- **Token family** (Redis): refresh token hashes per device, rotation chain, reuse flag.
- **CAPTCHA solution** (Redis): used-solution marker until expiry.
- **Permission state / capture mode / onboarding flag / lock config** (device `app_settings` + secure storage).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A new user reaches the Dashboard from first launch in under 30 seconds on the skip path and under 60 seconds on the grant-all path.
- **SC-002**: A returning user signs in (phone → code → signed in) in under 45 seconds with the SMS channel, measured on staging with Ferz.
- **SC-003**: 0 network requests during onboarding (verified by a network-blocking test).
- **SC-004**: 100% of the auth abuse scenarios (no CAPTCHA, reused CAPTCHA, over-limit sends, wrong-code brute force beyond 5, refresh reuse, user on admin route) are rejected with the specified status in automated tests.
- **SC-005**: Auth endpoints answer p95 < 150 ms locally (excluding provider delivery), with 50 concurrent virtual users on `otp/verify` using the fake provider.
- **SC-006**: No phone number, OTP code, PIN, or token appears in logs, crash reports, or the database in plaintext (log and DB scan in CI integration tests).

## Assumptions

- Ferz access token and base URL are provided by the team (dashboard → service → access key). Staging uses a real Ferz account with test credit. Local and CI use the fake provider. The exact base URL and response codes are confirmed from the Ferz dashboard docs during implementation.
- Redis is available from the 002 Compose stack.
- Kavenegar or another gateway can be added later behind the same port.
- KEK/JWT/pepper secrets come from environment variables or mounted files (K8s secrets later). Development defaults are generated by `make dev-secrets` and never committed.
- The mobile app has no sign-in entry other than S01's path and a debug-menu link until S14 is built.
