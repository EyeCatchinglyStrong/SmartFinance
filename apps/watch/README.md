# SmartFinance on the Apple Watch

This month's spending on the wrist: the total, the three largest categories and the rest, then every category with its amount. The app reads from `core-api` and changes nothing. What it has to do, and why it signs in by itself, is in `specs/024-watch-app/`.

**Draft.** Before it is of use to anyone:

- the scope, the screens W01–W03 and one new value in the contract need approval (024, T002 and T003). Until then `core-api` refuses `watchos` as a platform, and asking for a code ends with «به حسابچی وصل نشد»;
- `core-api` has to serve `GET /v1/dashboard/summary` and cloud sync (TD-009). Until then the app signs in and says «هنوز عددی نرسیده»;
- someone has to run it on a watch. See [What nobody has seen yet](#what-nobody-has-seen-yet).

## What is where

| Path | What |
|---|---|
| `WatchCore/Sources/WatchCore` | Money, calendar, percentages, session, sign-in, the stored month. No views |
| `WatchCore/Sources/WatchUI` | The SwiftUI views and their font |
| `WatchCore/Tests` | Tests that run on a Mac. They read the same case files in `testdata/` as Go, Dart and Python, and the phone's category names |
| `SmartFinanceWatch`, `Info.plist` | The watch app: it puts the parts together and starts |

There is no third-party code.

## Test and build

```bash
cd apps/watch/WatchCore && swift test
```

To run the app, open `SmartFinanceWatch.xcodeproj` in Xcode 16 or later and choose a watch. Xcode needs the watchOS platform for that (Settings, Components). A debug build talks to `http://127.0.0.1:8080`. Any other server has to be named, with HTTPS:

```bash
xcodebuild -project SmartFinanceWatch.xcodeproj -scheme SmartFinanceWatch -configuration Release -destination 'generic/platform=watchOS' CORE_API_ADDRESS=https://… build
```

Without the watchOS platform it can still be compiled:

```bash
xcodebuild -project SmartFinanceWatch.xcodeproj -target SmartFinanceWatch -sdk watchos CODE_SIGNING_ALLOWED=NO CORE_API_ADDRESS=https://… build
```

## Good to know

- **One renewal at a time.** The server ends a session when a refresh token is used twice. So only `Session` holds tokens, and everyone who needs a new one waits for the same renewal.
- **No number is better than a wrong one.** An answer that contradicts itself, such as a total that is not the sum of its categories, is refused, and the last numbers stay.
- **What is hidden is not drawn.** While the wrist is down, or while the amounts are covered, the pages are not built at all.

## What nobody has seen yet

The app was written on a Mac without a watch simulator. The tests run on macOS, the views were looked at as pictures rendered there, and the client signed in to a local `core-api` that had been changed to accept `watchos`. The app itself was only compiled. To check on a watch or a simulator (024, T016): the keychain, the dimmed display, the crown, title and clock in right-to-left, VoiceOver, large text, and how long the captcha takes.
