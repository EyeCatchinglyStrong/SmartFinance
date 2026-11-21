# Contracts: Onboarding & Auth (005)

## 1. REST (sealed in `services/core/api/openapi.yaml`, validated 2026-11-06)

| Method | Path | Auth | Purpose |
|---|---|---|---|
| POST | `/v1/devices/challenge` | none | nonce (60 s) |
| POST | `/v1/devices/register` | none (signed nonce) | device ID + guest tokens |
| POST | `/v1/auth/token/refresh` | refresh token | rotate pair; reuse → family revoked |
| POST | `/v1/auth/logout` | bearer | revoke family + access `jti` |
| GET | `/v1/auth/captcha` | bearer (guest ok) | ALTCHA challenge |
| POST | `/v1/auth/otp/send` | bearer + ALTCHA | 202 send |
| POST | `/v1/auth/otp/verify` | bearer | user tokens, link device |
| GET | `/v1/me` | bearer (user) | profile; 403 for guest |
| GET | `/admin/v1/stats` | bearer (admin, aud=admin) | aggregates only |

Problem types added: `unauthorized`, `forbidden`, `rate-limited`, `captcha-required`, `captcha-invalid`, `otp-invalid` (+ `remaining_attempts`), `otp-expired` (410), `otp-delivery-unavailable` (503), `device-already-registered` (409), `nonce-invalid` (401).

Test-only (not in OpenAPI, compiled only with build tag `testhooks`, routed only when `APP_ENV=ci`): `GET /_test/otp/last?phone_hmac=…`.

## 2. Ports (Go)

```go
type OTPProvider interface { Send(ctx context.Context, phoneE164 string, ch Channel, code string) error } // fake, ferz
type CaptchaVerifier interface { Challenge(ctx context.Context) (Challenge, error); Verify(ctx context.Context, payload string) error }
type TokenIssuer interface { IssueAccess(sub, did uuid.UUID, role Role, aud Audience) (string, time.Time, error); Parse(token string, aud Audience) (Claims, error) }
type RefreshStore interface { Issue(ctx, deviceID uuid.UUID, userID *uuid.UUID) (string, error); Rotate(ctx, token string) (newToken string, sub Subject, err error); RevokeFamily(ctx, deviceID uuid.UUID) error }
type RateLimiter interface { Allow(ctx context.Context, key string, policy Policy) (Result, error) }
type Encryptor interface { NewDEK() (wrapped []byte, kekID string, err error); Encrypt(wrapped []byte, plaintext []byte) ([]byte, error) }
type PhoneHasher interface { HMAC(e164 string) []byte }
```

## 3. Config / secrets (added to 001 contracts §3)

| Var | Notes |
|---|---|
| `JWT_SIGNING_KEY_FILE`, `JWT_KID`, `JWT_PREVIOUS_PUBLIC_KEY_FILE` | Ed25519 PEM |
| `OTP_HMAC_KEY_FILE`, `PHONE_PEPPER_FILE` | 32+ random bytes |
| `KEK_ID`, `KEK_FILE` | AES-256 key |
| `ALTCHA_HMAC_KEY_FILE`, `ALTCHA_MAX_NUMBER` (100000) | |
| `OTP_PROVIDER` (`fake`\|`ferz`), `FERZ_BASE_URL`, `FERZ_TOKEN_FILE` | prod refuses `fake` |
| `REDIS_URL` | |
| `TRUSTED_PROXY_CIDRS` | edge network CIDR for client IP |

`make dev-secrets` writes random dev values to `deploy/compose/secrets/` (git-ignored) and Compose mounts them as secrets.

## 4. Mobile providers (Riverpod)

| Provider | Type | Consumers |
|---|---|---|
| `onboardingStateProvider` | `{completed, permissions}` | router redirect, 006 |
| `captureModeProvider` | `full \| notification_only \| manual` | 006 |
| `authStateProvider` | `guest(deviceId?) \| signedIn(userId, maskedPhone)` | S14 later, 007 (token), 010 |
| `appLockProvider` | `{enabled, biometric, locked, cooldownUntil}` | router redirect, S02 lock button (011) |
| `apiClientProvider` | dio client with auth + refresh + request-id interceptors (generated client from 001) | 006, 007, 010 |

## 5. Capture channel additions (Kotlin ↔ Dart, extends 001 contracts §4)

`openNotificationAccessSettings() -> void`, `isNotificationAccessGranted() -> bool`, `setSecureFlag(bool) -> void` (FLAG_SECURE).
