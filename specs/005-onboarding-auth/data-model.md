# Data Model: 005

Persistent tables come from [`docs/architecture/data-model.md`](../../docs/architecture/data-model.md): core `users`, `devices`, `audit_log`; device `app_settings` keys `onboarding_completed_at`, `permissions_state_json`, `app_lock_enabled`, `app_lock_timeout_s`, `biometric_enabled`. No new tables.

## Redis keys (owner 005)

| Key | Value | TTL |
|---|---|---|
| `dev:nonce:{nonce}` | `1` | 60 s |
| `otp:{hex(phone_hmac)}` | hash `{h, attempts, channel, created}` | 120 s |
| `captcha:used:{sha256(payload)}` | `1` | 5 min |
| `auth:refresh:{device_id}:{sha256(token)}` | `{family_id, user_id?, issued_at}` | 30 d |
| `auth:family:{family_id}:rotated` | set of old hashes (reuse detection) | 30 d |
| `auth:deny:{jti}` | `1` | until access `exp` |
| `rl:{policy}:{key}` | GCRA state | policy window |

## Secure storage (device, Keystore-backed)

`device_private_key`, `device_id`, `access_token`, `refresh_token`, `pin_hash`, `pin_salt`, `lock_failures`, `lock_until`. Never in drift DB, logs, or crash reports.

## State machines

- **OTP**: `none → sent(attempts=0) → verified (deleted)` | `→ failed×5 (deleted, 410)` | `→ expired (TTL, 410)` | `→ resent (replaced)`.
- **Auth state (mobile)**: `unregistered → guest(device) → signedIn(user)`; `signedIn → guest` on logout or refresh failure.
- **Lock**: `off → setting(pin1) → confirming(pin2) → on`; `on: unlocked ⇄ locked` (background > 60 s / cold start); `locked → cooldown(n)` after 5 failures.
