# Implementation Plan: Watch App

**Spec**: `specs/024-watch-app/spec.md` | **Date**: 2027-01-02 | **Decision record**: [ADR-0018](../../docs/architecture/adr/0018-watch-app-reads-from-core-api.md)

## Summary

A standalone watchOS app shows the month's spending from `GET /v1/dashboard/summary`. Everything that can be wrong without being visible (money, calendar, grouping, percentages, tokens, sign-in) lives in a Swift package and is tested on a Mac with `swift test`. The views live in a second target of the same package, so a test can render them on a Mac as well. The watch target only starts the app.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), SwiftUI, Xcode 16.4, watchOS 10 or later.

**Primary Dependencies**: Foundation, CryptoKit, Security, SwiftUI. No third-party code.

**Storage**: the keychain for the tokens (`AfterFirstUnlockThisDeviceOnly`, so they are in no backup), one protected file in the caches folder for the last month.

**Testing**: Swift Testing, with the shared cases in `testdata/` (`money-format-vectors.json`, `jalali-vectors.json`) and the taxonomy of the phone app. A fake transport stands in for the server. Views are rendered with `ImageRenderer`.

**Target Platform**: Apple Watch without a companion app (`WKWatchOnly`).

**Constraints**: a small screen, a slow processor for the captcha (at most 100,000 SHA-256 rounds), short sessions, and a display other people can see.

**Scale/Scope**: seven views, one call for data, seven for the session.

## Constitution Check

| Rule | How this plan meets it |
|---|---|
| **INV-1, INV-2** | The watch never sees a message, a merchant, a card or an account. The only personal thing it sends is the phone number, to sign in |
| **INV-3** | It reads and never writes. Its month is a copy of a copy, and it can be thrown away |
| **INV-4** | One host, `core-api`. The address is checked at start: HTTPS, or the local machine |
| **INV-6** | It shows sums and no predictions, so there is no provenance to show |
| **INV-7** | `Rials` holds an `Int64` and reads the contract's decimal strings. Percentages are computed with whole numbers |
| **INV-10** | It uses the contract as it is, plus one proposed value (`contracts/openapi-delta.md`) |
| **Article I** | One domain per task. The views and the package are `[front]`, the enum and the migration `[back]`, the CI job `[devops]` |
| **Article II** | The contract proposal is part of this plan and comes before the tasks |
| **Article III** | A watch is not in `docs/features-and-scope.md`. The product owner has to approve that before anything is merged |

## Project Structure

```text
apps/watch/
├── README.md
├── SmartFinanceWatch.xcodeproj/      # one watchOS app target
├── SmartFinanceWatch/                # @main, Info.plist
└── WatchCore/                        # Swift package
    ├── Sources/WatchCore/            # rules and session, no views
    ├── Sources/WatchUI/              # SwiftUI views, fonts
    └── Tests/{WatchCoreTests,WatchUITests}/
```

## Decisions

1. **The phone's rules are copied and compared, not shared.** Dart and Swift cannot share code. So the tests read the same case files as Go, Dart and Python, and the names of the categories are compared with the phone's taxonomy file. A change on one side fails a test on the other.
2. **Percentages of both pages agree.** The first page apportions 100 among the three largest categories and the rest. The second page splits the share of the rest among the remaining categories. Apportioning both pages separately could show 24% on one and 25% on the other.
3. **One renewal at a time.** The server revokes the whole session when a renewal token is used twice. An actor owns the tokens, and everyone who needs a new one waits for the same renewal.
4. **Guest first.** `core-api` gives the captcha and the code only to a registered device, so the watch registers as a guest when the user asks for a code, not at the first start.
5. **The cover replaces the numbers, it does not lie over them.** While the screen is dimmed or covered, the views with the numbers are not built at all. A test proves that. Comparing pictures did not work: two pictures of the same screen can differ when the computer is busy.
6. **A fresh start after a new installation.** The keychain outlives the app. At the first start after an installation the app removes what it finds there.
7. **A renewal survives a wrist that goes down.** The watch may suspend the app at any moment. If that happened between the server replacing a token and the watch storing it, the session would be lost. So the app asks the system for a little more time during a renewal.
8. **An answer that contradicts itself is refused.** Another month, another currency, or a total that is not the sum of its categories: the last numbers stay, with their time.

## Risks

- **Cloud sync is not served** (TD-009). Until then the app ends at «هنوز عددی نرسیده».
- **Nothing here has run on a watch.** The Mac this was written on has the watchOS SDK but no simulator. The package tests run on macOS, and the app is compiled for the watch. The keychain, the dimmed display, the crown and the real speed of the captcha need a device or a simulator (T016).
