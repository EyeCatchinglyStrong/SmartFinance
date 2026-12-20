# Research: Onboarding, OTP Auth & App Lock (005)

## R1. Ferz OTP delivery (ferzz.ir)

- **Findings (docs.ferzz.ir, confirmed 2026-12-14 from Go docs)**: Base URL `https://gateway.ferzz.ir`, endpoint `POST /send` with `Content-Type: application/json`. The token goes in the JSON body (`token`). `destination` is the number with country code, no `+`/`00` (`989123456789`). `action: "sms"` uses `payload: {"code": "12345"}`; `action: "sam"` (messengers) uses `payload: {"messenger_type": "bale", "code": "12345"}` (`messenger_type` ∈ `telegram|eitaa|bale`). Ferz also offers `flashcall` and `voice`. Success response: `{"status": 200, "message": "Success", "track_id": "<uuid>"}`. **No verify endpoint, no server-side code generation**: delivery only.
- **Decision**: `infrastructure/otp/ferz` adapter implementing `OTPProvider.Send(ctx, phoneE164, channel, code) error`. Config: `FERZ_BASE_URL` (default `https://gateway.ferzz.ir`), `FERZ_TOKEN` / `FERZ_TOKEN_FILE` (secret), `FERZ_TIMEOUT=3s`. 2xx → ok; 4xx → non-retryable `ErrDeliveryRejected`; 5xx/timeout → one retry then `ErrDeliveryUnavailable` (503). Verified with `httptest` contract tests in `services/core/internal/infrastructure/otp/ferz/provider_test.go`.
- **Live verification (2026-12-20, SMS channel; Bale deferred — SMS-only OTP confirmed sufficient)**:
  - `POST https://gateway.ferzz.ir/send` requires Iran egress (times out from non-IR egress).
  - Live `200` response: `{"status":200,"request_id":"<uuid>","code":"ACCEPTED"}` (~273 ms API RTT). `provider.go` parses `request_id` (falling back to `track_id`) on 2xx.
  - Live error responses use real HTTP 4xx status codes with JSON `status`, `track_id`, `message`, and `error: {code, detail}`:
    - Invalid token → HTTP `403`, `error.code: "T02"` (`Token is not usable`) → `ErrDeliveryRejected` (no retry).
    - Invalid destination → HTTP `400`, `error.code: "D01"` (`Invalid phone number format`) → `ErrDeliveryRejected` (no retry).
- **Alternatives**: Kavenegar Verify Lookup (server-side templates, but the user chose Ferz); Bale Bot API directly (needs a bot start step).

## R2. Code storage and verification

- Code: `crypto/rand` uniform 00000–99999. Redis key `otp:{hex(phone_hmac)}` → hash `{h: HMAC-SHA256(OTP_KEY, phone_hmac‖code‖channel), attempts, channel, created}`, TTL 120 s. Verify uses `hmac.Equal`. Success or 5 failures → `DEL`. A new send replaces the key (invalidates the old code). Send counters are separate rate-limit buckets (R4).

## R3. ALTCHA

- **Decision**: `github.com/altcha-org/altcha-lib-go` on the server (HMAC key secret, `maxnumber` tuned, expiry 5 min in the salt params). The mobile app solves with `crypto` (SHA-256 loop in a Dart isolate) — no WebView. Used solutions are stored in Redis `captcha:used:{sha256(payload)}` until expiry → single use. Difficulty: `maxnumber=100000` (≈ 0.3–1.2 s on mid-range ARM in Dart isolates; measured in a task, tuned to the ≤ 1.5 s target).
- **Fallback (rubric #62)**: if the ALTCHA key is not configured, the server refuses to start in production. At runtime, verification errors fail closed (422), and per-IP + per-device limits (FR-051) still bound abuse. Documented in `docs/security/abuse-protection.md`.

## R4. Rate limiting

- **Decision**: Redis GCRA via `github.com/go-redis/redis_rate/v10` (sliding, atomic Lua). Middleware `RateLimit(policy, keyFn)` sets `RateLimit-Limit/Remaining/Reset` (IETF draft headers) and `Retry-After` on 429. Keys use `phone_hmac` (never the raw phone), device ID, and client IP (from `X-Forwarded-For`, trusting only the 002 edge proxy CIDR).
- **Alternatives**: in-memory limiter (wrong with ≥ 2 replicas); Nginx `limit_req` (can't key on phone).

## R5. Tokens

- **Access**: `github.com/golang-jwt/jwt/v5` with EdDSA. Key from `JWT_SIGNING_KEY_FILE` (PEM Ed25519) + `JWT_KID`; verification accepts the current and previous keys (rotation). Audience `app` for mobile, `admin` for admin. Revocation: on logout the `jti` goes to a Redis deny-list until `exp` (≤ 15 min).
- **Refresh**: 32 random bytes base64url. Redis `auth:refresh:{device_id}:{sha256}` → `{family_id, user_id?, issued_at}` (30 d), plus `auth:family:{family_id}` set. On use: if the hash is present → delete it, issue a new one in the same family. If absent but the family has `rotated:{sha256}` tombstones (kept 30 d) → **reuse detected**: delete the whole family, audit `refresh_reuse_detected`, return 401.
- Mobile: `flutter_secure_storage` (EncryptedSharedPreferences/Keystore). A dio interceptor refreshes once on 401 with a single-flight lock.

## R6. Device identity

- **Decision**: Ed25519 key pair generated on device with `package:cryptography` and stored in secure storage (the private key never leaves). Register = `POST /v1/devices/challenge` → nonce (Redis 60 s) → sign the nonce → `POST /v1/devices/register`. Lazy registration happens on the first need for the network (not during onboarding, SC-003).
- **Alternatives**: Android Keystore-backed keys via Play Integrity / key attestation (stronger, but complex and Play-dependent while we distribute APKs).

## R7. Envelope encryption (users)

- DEK: 32 random bytes per user. Wrapped with the KEK via AES-256-GCM (`KEK_<ID>` from a secret file); `users.dek_wrapped`, `users.kek_id`. `phone_enc = AES-GCM(DEK, E.164)`. `phone_hmac = HMAC-SHA256(PHONE_PEPPER, E.164)`. Implemented in `infrastructure/crypto/envelope.go` behind `ports.Encryptor`.

## R8. App lock

- PIN hash: `package:cryptography` Argon2id (m=19 MiB, t=2, p=1; OWASP minimum) with a 16-byte salt in secure storage. Biometrics: `local_auth` with `BiometricType.strong` only. Lock state: an app-lifecycle observer records the background time. On resume after > 60 s or cold start → `/lock` via the redirect hook. `FLAG_SECURE` is set via the native `MainActivity` method channel while locked (also hides the recents thumbnail).
- Cooldown state (`failures`, `locked_until`) lives in secure storage so it survives restarts.

## R9. Permissions

- `permission_handler` for `Permission.sms` (covers READ/RECEIVE). Notification listener: a native intent `Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS` plus `NotificationManagerCompat.getEnabledListenerPackages()` through the 001 capture channel (new methods `openNotificationAccessSettings`, `isNotificationAccessGranted`). The manifest adds `READ_SMS`, `RECEIVE_SMS`, and the `NotificationListenerService` declaration (service body arrives in 006).

## R10. Mobile E2E

- **Decision**: `patrol` (native permission dialogs, system settings) on the 002 nightly emulator job, with screenshots on failure. Flows: onboarding-skip, onboarding-grant (SMS dialog accept; notification access mocked via the test hook), sign-in with the fake provider (the code is read from the core test hook endpoint `GET /_test/otp/last?phone_hmac=` enabled only when `APP_ENV=ci`).
