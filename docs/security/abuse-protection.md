# Abuse Protection, Rate Limiting & Key Rotation (`005`)

> **Scope**: Covers `services/core` authentication endpoints (`/v1/devices/*`, `/v1/auth/*`, `/v1/me`) and secrets lifecycle (`005/T045`, `FR-050`–`FR-055`).

---

## 1. ALTCHA Proof-of-Work Flow (`/v1/auth/captcha` → `/v1/auth/otp/send`)

1. Client calls `GET /v1/auth/captcha` with a valid guest or user Bearer JWT.
2. Server returns `{algorithm: "SHA-256", challenge, maxnumber: 100000, salt: "<hex>?expires=<unix>", signature}`.
3. Client solves `hex(sha256(salt + n)) == challenge` in a background isolate (`AltchaSolver`) and submits the base64-encoded solution in `POST /v1/auth/otp/send`.
4. **Fail-Closed Policy**: Missing, expired, or reused ALTCHA solutions return `422` (`captcha-required` / `captcha-invalid`).

---

## 2. Rate Limits & Response Headers (`FR-051`, `FR-054`)

| Endpoint | Key | Limit | Error Response |
|---|---|---|---|
| `POST /v1/devices/challenge` | Client IP | 60 / min | `429` + `Retry-After` |
| `POST /v1/auth/otp/send` | Phone HMAC + IP | 5 / 15 min, 60s resend cooldown | `429` + `Retry-After` |
| `POST /v1/auth/otp/verify` | Phone HMAC | 5 attempts per OTP (410 burn on 5th) | `422` (`remaining_attempts`) / `410` |
| `POST /v1/auth/token/refresh` | Refresh family | Single-use rotation (reuse revokes family) | `401` |

All rate-limited endpoints emit `RateLimit-Limit`, `RateLimit-Remaining`, and `RateLimit-Reset` headers.

---

## 3. Enumeration Resistance & Privacy (`FR-053`, `INV-2`)

- `POST /v1/auth/otp/send` returns an identical `202 Accepted` payload (`{expires_in: 120, resend_after: 60, channel}`) regardless of whether the phone number belongs to an existing or new user.
- Raw E.164 phone numbers are never logged or stored in plaintext indexes; lookups use `PhoneHasher` (HMAC-SHA256 with server pepper).
- `GET /v1/me` returns only `masked_phone` (`0912***6789`) and rejects guest tokens with `403 forbidden`.

---

## 4. Upstream OTP Provider Failure Handling (Ferz / Fake)

- **Demo / CI (`OTP_PROVIDER=fake`)**: Uses deterministic code `48213` with zero external network calls.
- **Production (`OTP_PROVIDER=ferz`)**: Enforces a 3-second HTTP timeout; 4xx errors do not retry; 5xx errors retry once before returning `503` (`otp-delivery-unavailable`) and refunding the rate-limit slot.

---

## 5. Key Rotation Procedures

- **EdDSA JWT Signing Key (`JWT_SIGNING_KEY_FILE`)**: Generate a new Ed25519 PKCS8 key, keep the previous public key in the verifier keyset for 15 minutes (`AccessTokenTTL`), then retire the old key.
- **KEK (`KEK_ID`)**: Provision new 32-byte AES-256-GCM KEK under a new `KEK_ID`; re-wrap user DEKs (`UserKeyring.UnwrapDEK` → `WrapDEK`) in a background batch job.
- **Phone Pepper**: Dual-read old + new pepper during migration window, backfill `phone_hmac` column, then drop old pepper.
