# Research: Settings & Security (015)

- **R1 Ownership**: S14 never touches secure storage or `local_auth`; it calls 005's `AppLockController` (`setEnabled(pin)`, `setBiometric(bool)`, `setTimeout(Duration)`, `changePin(current, next)`). If 005 lacks `setTimeout`/`changePin`, T002 adds them in the lock feature with tests (still `[front]`).
- **R2 Sync stub**: `abstract class SyncStatus { state: unavailable|idle|syncing|error; lastSuccessAt; Future<void> syncNow(); }`; `syncStatusProvider` overridable so 016 swaps the implementation without touching S14.
- **R3 Copy accuracy**: ADR-0008 encrypts identifying text with a per-user DEK but keeps amounts/categories readable for rollups; "end-to-end" would be false advertising. Proposed copy: stamp «رمزگذاری‌شده»; M05 body «نسخه پشتیبان رمزگذاری‌شده با موفقیت همگام‌سازی شد.» Final wording is the designer's call.
- **R4 Masked phone**: from 005 `authStateProvider.signedIn(maskedPhone)`; formatted with Persian digits and `•••`.
