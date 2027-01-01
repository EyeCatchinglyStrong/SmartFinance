---

description: "Task list for 024-watch-app"
---

# Tasks: Watch App

**Input**: `specs/024-watch-app/`. Uses the calls of 005 (device, code, session) and 016 (`GET /v1/dashboard/summary`).

**Prerequisites**: the product owner approves the scope, the designer approves W01–W03, the back-end lane accepts the contract proposal.

**Tests**: required, written first. The logic is tested on a Mac without a watch.

| Screen | Assets | Status |
|---|---|---|
| W01 Month, W02 Sign-in, W03 Settings | `docs/design-system/screens/w0{1,2,3}_*_v2.{html,png}` | Pending |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup, design and contract

- [x] T001 [design] Draw W01–W03 in Calm money v2 at 198 × 242 points, with all states of the spec, and register them as pending in `SCREEN_CATALOG.md`
- [ ] T002 [design] Approve W01–W03 (human designer only)
- [ ] T003 [back] Accept or change `contracts/openapi-delta.md`. Then add `watchos` to `RegisterDeviceRequest.platform` in `openapi.yaml`, accept it in `validateRegister`, and change the CHECK on `core.devices.platform` in a migration. `oasdiff breaking` stays clean
- [ ] T004 [back] Serve `GET /v1/dashboard/summary` and cloud sync (016/T024, TD-009). Without it the app has nothing to show

## Phase 2: Rules (test first)

- [ ] T005 [P] [US1] [front] `Rials` and its text: read the contract's strings within 64 bits, write Toman with Persian digits; every case of `testdata/money-format-vectors.json` passes (FR-001, FR-009)
- [ ] T006 [P] [US1] [front] `JalaliMonth` in Tehran time: every case of `testdata/jalali-vectors.json`, the last minute of a month, the turn of a leap year, a watch in another time zone (FR-001)
- [ ] T007 [US1] [front] `Breakdown`: main categories, the three largest and the rest, largest remainder, equal percentages on both pages, unknown categories, overflow; the names match the phone's taxonomy (FR-002)

## Phase 3: Session (test first)

- [ ] T008 [US2] [front] Client for the eight calls with a fake transport: requests as in `openapi.yaml`, problem documents to typed errors, `Retry-After`, no connection (FR-005, FR-010)
- [ ] T009 [US2] [front] Device key, signature over the nonce, and the captcha (FR-004)
- [ ] T010 [US2] [front] Tokens: renewal on 401 and before expiry, one at a time, stored before use, end of the session (FR-006, FR-008)
- [ ] T011 [US2] [front] Sign-in steps: number, code, wrong, expired, wait (FR-005)
- [ ] T012 [US1] [front] The month on the watch: stored numbers first, refresh, age, new month, signed out (FR-003)

## Phase 4: Views (blocked by T002)

- [ ] T013 [US1] [US2] [US3] [front] The views of W01–W03, and a test that nothing with a number is built while the screen is dimmed or covered (FR-007, SC-005)
- [ ] T014 [front] The watchOS target, compiled for the watch and the simulator

## Phase 5: Afterwards

- [ ] T015 [devops] A CI job on macOS for changes under `apps/watch/`: `swift test` and a build of the app
- [ ] T016 [front] Run it on a watch or a simulator: keychain, dimmed display, crown, title and clock in right-to-left, VoiceOver, large text, time of the captcha, a renewal while the wrist goes down, SC-002 and SC-003
- [ ] T017 [US4] [front] What is left of the budget, once the second contract proposal is accepted
- [ ] T018 [design] Draw the app icon for the watch (1024 × 1024). Until then the app has none

## Where the code is

T005 to T014 are written, in a draft pull request of their own ([#1056](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1056)). They get their ticks when it is merged, after T002 and T003.

Where the code differs from the mockups, for whoever does T002:

- the delete key shows the usual symbol for it, not a chevron;
- when the waiting time is over, W02 says «حالا دوباره امتحان کن» and offers «ادامه»;
- when the countdown under the code is over, «ارسال دوباره» is a button;
- on a 40 mm watch, the second button of «از حساب خارج می‌شوی؟» needs a turn of the crown.

## Dependencies

T001 → T002 → T013. T003 and T004 are needed before the app works against a real server, not before the code is written. T005, T006 and T008 can run in parallel. T007 needs T005, T010 needs T008 and T009, T011 and T012 need T010.
