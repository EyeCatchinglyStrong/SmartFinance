# Midterm mobile handoffs

Last checked: 2026-12-07

## Milestone 1 — shell and Android launch

**Status: Android normal launch verified; owner confirmations remain pending.** Android verification used review branch `sprint1/feat/midterm-receipt-kit` at `5505e8066040e77fa08f13fe23a0611ea9dd6315`, which merges `origin/main` at `ca07111528ce3493fde28b6f41b5fb4b9e0eaee6`. The Receipt shell itself was introduced at `584e688ecb31559de47ae5e5634f851b41dd1d08`.

Flutter 3.50.0 is installed from the official SDK under `.git-sdk/flutter`. From `apps/mobile`, invoke it with `..\..\.git-sdk\flutter-tool.ps1`. The verified debug build command was `flutter build apk --debug --no-pub --target-platform android-x64` using that SDK wrapper. The normal root startup was then launched on the `Medium_Phone` Android 17 (API 37) emulator with:

```powershell
adb shell am start -W -n ir.smartfinance.smartfinance/.MainActivity
```

The launch completed and showed the Persian onboarding title, privacy text, and guest button. This is a normal launch with no route override. At the earlier shell revision `584e688`, a separate ADB run opened `/budget` directly on an authorized Samsung SM-A536E and the c05 heading was inspected; that was a direct-route check, not a normal-startup check. Device serials are intentionally omitted.

The widget test `apps/mobile/test/widget_test.dart` verifies the Persian onboarding strings and `TextDirection.rtl`. `lib/app.dart` sets locale `fa`, includes `fa` and `en`, and delegates localization to Flutter's Material, Widgets, and Cupertino delegates. The shell's bundled Plex families are declared in `pubspec.yaml` as `IBM Plex Sans Arabic` and `IBM Plex Mono`; the built APK `FontManifest.json` lists all six referenced TTF archive entries: Arabic 400/500/600/700 and Mono 400/500. `ReceiptTheme.light()` sets IBM Plex Sans Arabic as the default theme family; Mono is bundled for explicit use. The actual glyph selection on device was not directly measured.

The Flutter analyzer passed and the current app test run passed 61 tests. A debug APK was installed on the emulator; Dashboard, Accounts, and Budget were opened. The device launch and route checks are evidence for this branch state, not for unmerged changes.

## Current public interfaces and configuration

| Area | Observed interface in this branch | Evidence / status |
|---|---|---|
| Flutter entry point | `apps/mobile/lib/main.dart`: `main()` initializes Flutter bindings and calls `runApp(const ProviderScope(child: SmartFinanceApp()))`. | Source inspected. This is distinct from router construction in `app_router.dart`. |
| Router | `buildAppRouter({String initialLocation = '/'})`; root `/` builds onboarding. Indexed branches are `/dashboard`, `/ledger`, `/budget`, `/crypto`; named routes are `dashboard`, `review`, `ledger`, `budget`, `crypto`, and `accounts`. | `apps/mobile/lib/core/router/app_router.dart`. |
| Dashboard to Accounts | `/accounts` is registered in the Dashboard branch. Dashboard's bank summary uses `context.pushNamed('accounts')`, so back returns within that branch. | `app_router.dart`; opened on the emulator. |
| 001 foundation money formatter | `formatFoundationMoney(int minor, {required bool toman})` in `apps/mobile/lib/core/money/money_format.dart`. | Source inspected. Integer minor-unit input, grouped Persian digits, U+066C separator. |
| Receipt money formatter | `formatMoney(int minor, {required CurrencyMode mode, MoneySign sign = MoneySign.auto, bool withUnit = true})` in `apps/mobile/lib/core/format/money.dart`. `CurrencyMode` is `rial`/`toman`; `MoneySign` is `auto`/`debit`/`credit`/`neutral`. | Source inspected. This wrapper adds Receipt-specific digit, sign, and unit formatting. |
| API base URL | `AppConfig.coreApiBaseUrl` reads `CORE_API_BASE_URL`, defaulting to `http://10.0.2.2:8080/api`. | `apps/mobile/lib/core/config/app_config.dart`. Physical-device use requires an appropriate reachable override. |
| Demo entry | `AppConfig.demoMode` reads `DEMO_MODE`, default `false`. `SmartFinanceApp` uses `/dashboard` as initial location when enabled and asynchronously calls `guestAuthServiceProvider.registerGuest()`; registration errors are caught so the local shell remains usable. Invocation is `--dart-define=DEMO_MODE=true`. | Added upstream in `2a16c3fd92cffcbb1967a5147f6d4755b04603c9`; current `demo_bootstrap_test.dart` verifies dashboard entry and device registration against a fake API. A live API smoke was not verified: the attempted demo hostname did not resolve. Amirhossein's owner confirmation remains pending. |

## Task 2 — approved design and route mapping

Use the approved local HTML/PNG assets as the implementation references. The route contract is documented in [004's contract README](../../specs/004-receipt-ui-kit/contracts/README.md) and [FR-030](../../specs/004-receipt-ui-kit/spec.md#functional-requirements).

| Route / surface | Current route and owner | Approved design and handoff note |
|---|---|---|
| Shared Receipt shell | Shared 004 kit | Use the approved [Foundations artboard](../design-system/reference/receipt-v1/foundations/Main.dc.html), [Components artboard](../design-system/reference/receipt-v1/components/Components.dc.html), and [design tokens](../design-system/DESIGN.md). Map these to the slip, stamp, and primary button. Preserve 0 px corners, Persian RTL, tabular digits, and integer-only Rials. |
| Dashboard S02 | `/dashboard`, 011 | [S02 HTML](../design-system/screens/s02_dashboard.html) and [PNG](../design-system/screens/s02_dashboard.png). S02 and S04 together map to the transaction row and dock navigation. Its bank summary pushes `/accounts` in the same indexed branch. |
| Ledger S04 | `/ledger`, 008 | [S04 HTML](../design-system/screens/s04_ledger_history.html) and [PNG](../design-system/screens/s04_ledger_history.png); see the S02/S04 row and dock mapping above. |
| Budget placeholder | `/budget`, 004 | Approved [c05 HTML](../design-system/screens/c05_budget_placeholder.html) and [PNG](../design-system/screens/c05_budget_placeholder.png) map to the Budget body. Heading: `بودجه‌بندی خودکار در راه است`; retain the “به‌زودی” stamp and approved threshold details. |
| Crypto S08 | `/crypto`, 010 | Approved [S08 HTML](../design-system/screens/s08_crypto_portfolio.html) and [PNG](../design-system/screens/s08_crypto_portfolio.png). Use the read-only flow and synthetic or public test-vector addresses. |
| Accounts S07 | `/accounts`, 009 | Approved [S07 HTML](../design-system/screens/s07_accounts_cards.html) and [PNG](../design-system/screens/s07_accounts_cards.png) map to the card/account entry. The Dashboard bank-summary entry pushes here. |
| Add account/card M09 | Planned 009 surface; `/accounts/:id/edit` (and `new` for add) is in the handoff contract but is not registered in the current router. | [M09 HTML](../design-system/screens/m09_add_card_modal.html) and [PNG](../design-system/screens/m09_add_card_modal.png). Use synthetic card data only. |
| Pro Plan c09 | Separate modal, Mohammad Amin Bahari | Approved [c09 HTML](../design-system/screens/c09_pro_plan_modal.html) and [PNG](../design-system/screens/c09_pro_plan_modal.png). Do not change the S07 free-plan card-limit interaction without design approval. |

`/` is the current onboarding entry (005); demo mode is an explicit opt-in dashboard entry. The 004 contract orders the indexed branches Dashboard, Ledger, Budget, Crypto, while Accounts is pushed within Dashboard. The S02 SMS trigger proposal and the free-plan card-limit change both require Mohammad Yavari's approval before implementation. Keep raw SMS on-device.

The Figma UI Kit was inspected directly through the public browser on a subsequent review turn; S02, S04, and S07 were seen there. The c05 route mapping continues to use the checked-in approved [HTML](../design-system/screens/c05_budget_placeholder.html) and [PNG](../design-system/screens/c05_budget_placeholder.png) as its reference; this audit does not claim c05 was inspected in Figma. The screen catalog records approval for S02, S04, S07 (2026-10-31) and c05 (2026-11-10).

## Owner handoffs

The existing handoff request is posted in the pinned [Agent Inbox issue #474](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/474#issuecomment-7329665107). The latest inbox check found no owner replies beyond that request. Public interfaces below were checked in source; they do not count as owner confirmations.

| Owner | Confirmation requested | Current status |
|---|---|---|
| Amirhossein Rastegar (005 / shell) | Confirm shell revision and boot command; `main.dart` versus router entry; Riverpod scope, `ReceiptTokens.of(context)` if applicable, Persian locale/RTL, font access, foundation formatter, and demo configuration. | Source and boot evidence are recorded above. The current branch's 005 implementation uses `ProviderScope`, locale `fa`, bundled theme fonts, and `DEMO_MODE`; `ReceiptTokens.of(context)` is not the observed interface in this tree (tokens are static constants). Owner confirmation is pending. Live authenticated smoke belongs to Milestone 5; it is not part of this verified boot evidence. |
| Sepehr Narimani (003 / 010) | Confirm access to the settings repository and `currency_display`; identify Drift-backed account/balance read source or 009 owner; confirm review count/route, S02 demo SMS trigger, and read-only S08 valuation provider, Rial unit, and freshness. | `CurrencySettings.read()` / `write(CurrencyMode)` and `currencySettingsProvider` are visible in `core/settings/currency_mode_provider.dart`; current persistence is `FlutterSecureStorage`, not the planned Drift database. No local DB schema/settings repository exists in this branch and no related open PR was found. The 003 repository landing is the separate Milestone 2 prerequisite; Milestone 2 remains pending. No owner confirmation or complete downstream integration evidence was found. |
| Mohammad Amin Bahari (008 / reusable UI) | Confirm S04 route entry, recent transaction subscription and ordering for S02, and public c09 presentation API with card-limit context. | `/ledger` exists in the router. No owner confirmation or consumer/provider API confirmation found. Pending. |
| Mohammad Yavari (design / review) | Confirm the midterm Receipt reference set, review path for interaction changes, and location to review the synthetic Arash seed. | Screen catalog approvals are recorded above. Midterm-specific review path and seed location await confirmation. Pending. |
| Mahziar Mirazimi (demo API) | Confirm demo `core-api` base URL and provide smoke evidence when assigned. | `CORE_API_BASE_URL` interface and default are recorded above. Live hostname resolution failed; endpoint confirmation and live smoke remain pending. |

## Follow-up and issue traceability

- The shell/router work is tracked by [issue #109](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/109). This handoff records its landed interface and launch evidence; it does not close the issue.
- 003 settings/repository ownership and integration still need confirmation; [issue #204](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/204) tracks the relevant 003 work.
- Milestone 1 has verified the normal Android launch, Persian onboarding, and shell navigation, but remains open until named owners confirm their interfaces through the existing team workflow. Demo mode's fake-API test is not a live authenticated smoke; live authenticated smoke belongs to Milestone 5. Milestone 2 separately depends on the 003 repository landing. Later screen integrations remain pending where listed above.

## Milestone 3 — S02 Dashboard

**Status: S02 renders and navigates with synthetic test fixtures. Live acceptance remains open.** The Flutter screen uses the Receipt shell, shared Rial/Toman preference, independent availability, and the approved [S02 artboard](https://www.figma.com/design/EwM78Z9EVxDQzN3sixy4NE/SmartFinance?node-id=143-2) and [checked-in reference](../design-system/screens/s02_dashboard.png). The populated and zero-review goldens cover 420 logical px at 1.0× and 1.3× text. A widget test exercises 390×844 at 1.3× with a long merchant name and a signed int64 amount.

| Handoff | Evidence in this branch |
|---|---|
| 009 account display balances | No local owner balance read has landed. S02 exposes a typed account input and preserves partial balances and the optional last bank-message time. |
| 010 Rial portfolio valuation and freshness | `2a16c3f` added balance and price DTOs in `apps/mobile/lib/data/remote/core_api_client.dart`. The owner aggregate valuation/freshness provider is pending. |
| 007 review count and sum | The live owner provider is pending. The dashboard distinguishes a ready zero count from loading and unavailable input. |
| 008 monthly spending and recent ledger | The owner reads are pending. Synthetic tests cover the Tehran-local Jalali rollover, spending eligibility, deterministic percentages, and the five-row cap with the separate ledger count. |
| 006 demo SMS and S02 header | `2a16c3f` added `AppConfig.demoMode`. The on-device simulator callback and Mohammad Yavari's approval of header placement and action states are pending. |

The dashboard currently reports missing feeds as unavailable. The partial-balance label and the treatment of pending header controls still require designer confirmation. The existing Accounts, Review, Ledger, and Crypto destinations are shell routes. Recent rows await the S05 detail route. Live local insert and review confirmation timing on an Android profile build remains pending until the owner interfaces land.

## Milestone 4 — S07 Accounts & Cards

The S07 route uses the Receipt shell and retains the Dashboard stack and four-tab dock. The [S07 Figma frame](https://www.figma.com/design/EwM78Z9EVxDQzN3sixy4NE/SmartFinance?node-id=150-2) and the [approved S07 reference](../design-system/screens/s07_accounts_cards.html) provide the visual baseline. The midterm scope displays active bank cards, a card-only subtotal and a card-only add action. The app shows the add action as unavailable for eligible users until M09 lands. The [approval catalog](../design-system/SCREEN_CATALOG.md) records the original S07 and c09 design approvals. Midterm-specific designer signoff for the pared-down interaction remains pending.

| Handoff | Current implementation |
|---|---|
| 003 local accounts | The [device model](../architecture/data-model.md) defines `card`, `deposit` and `cash`, with separate `last4`, `archived_at`, `is_primary`, `last_message_at`, `reported_balance_minor` and `reported_balance_at`. The [009 provider contract](../../specs/009-accounts/contracts/README.md) describes the owner account watch. The mobile Flutter branch has no owner Drift/SQLCipher account repository or demo bootstrap. Adapt that watch to `s07AccountSnapshotProvider` once it lands. Both S02 and S07 already consume this stream. |
| 008 computed balance | The [ledger provider contract](../../specs/008-ledger/contracts/README.md) supplies the intended computed balance. The existing read model prefers a reported balance, including zero, then uses the computed balance when available. S07 counts only active bank cards. S02 also includes active deposits and cash. All sums use exact signed int64 Rials. |
| Plan and privacy | The input snapshot accepts the owner's current Free/Pro value. The production source currently reports unavailable. An absent entitlement or account count yields no upgrade action. S07 uses the shared currency setting and follows the app locale, which is set to Persian. The English ARB entries record translated copy. The 009 persisted `hideBalancesProvider` is pending. |
| c09 | The S07 card-limit action calls the reusable sheet from Mohammad Amin Bahari's `e766fbb` implementation. S07 presents it on the root navigator so the modal covers the dock. The trial CTA retains the Sprint 4 demo-interest behavior. |
| Synthetic verification | The integration test reads the existing [Arash fixture](../../testdata/demo-persona-arash.json) through a test-only stream override. It checks the two masked cards, the 552,500,000 Rial subtotal, a balance update reaching S07 and S02, and the card-limit sheet leaving the account set and Free plan intact. |

Live acceptance remains open pending the owner account, plan and local seed handoffs. A test override exercises the exact app route and c09 presenter while the production account feed is unavailable.

At app revision `3b310d1`, Flutter analysis passed, the full Flutter suite passed 140 tests, and the tagged suite passed 19 goldens. The design-token guard and Git whitespace check passed. The S07 golden uses a fixed clock, the real shell and the two-card Free test inputs at 420 logical px. The cap widget test verifies keyboard focus returns after dismissal and the dismissal action clears a 56 dp system inset.

The x86-64 Android debug APK used `DEMO_MODE=true`. The Medium_Phone emulator verified Dashboard navigation into S07, Persian labels in the Android accessibility tree, the four-tab dock, the unavailable-account state and system Back at 1.3× text scale. The production build could not show a populated account list or open c09 on-device until the real account and plan feed lands. TalkBack behavior on the populated screen is pending.
