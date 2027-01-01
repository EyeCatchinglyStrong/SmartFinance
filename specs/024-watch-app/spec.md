# Feature Specification: Watch App

**Feature Branch**: `024-watch-app`

**Created**: 2027-01-02

**Status**: Draft. Three decisions are open, and each belongs to a person: the scope (a watch is not in `docs/features-and-scope.md`), the design of W01–W03, and one new value in the sealed contract.

**Input**: User description: build the watchOS app, if there is time (Roham, 2027-01-02)

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: `w01_watch_month_v2`, `w02_watch_sign_in_v2` and `w03_watch_settings_v2` (`.html` and `.png`) in `docs/design-system/screens/`, Calm money v2 (ADR-0016), at the size of a 45 mm watch (198 × 242 points).
- **Receipt design-system elements used**: the v2 tokens, the spending card of S02 (amount, stacked bar, legend), the keypad and the code boxes of S16, the pill button, the toggle.
- **Design-system additions required**: the watch frame, `screens/_watch.css`. It adds sizes for a small screen and no color.
- **Human designer approval**: Pending
- **Approver and date**: —
- **Approval evidence**: row `W01–W03` of the v2 register in `docs/design-system/SCREEN_CATALOG.md`

## Context

The app answers one question: how much has gone this month, and on what? On the phone that is the card «خرج‌های دی» of the dashboard. This feature puts that card on the wrist, and nothing else.

**What it cannot do, and why.** The app exists for Android only. An Apple Watch pairs with an iPhone and never with an Android phone, so the watch cannot ask the phone app for anything. It has to be a client of its own that signs in with the same phone number and reads from `core-api`. It follows that the watch app only helps someone who

- keeps SmartFinance on an Android phone, and also wears an Apple Watch that is set up with an iPhone, and
- has turned on «همگام‌سازی ابری» on the phone, because without it the server knows nothing about their spending.

Today that is a small group. It grows when there is an iPhone app. The roadmap (§6) put a watch app in the backlog for the same reason: no rubric weight, and little reach. This spec is for the day when there is time for it, and it is kept small on purpose.

**What the server lacks.** `GET /v1/dashboard/summary` is in the contract, and 016/T024 is ticked, but the running `core-api` has no such route, and cloud sync is not reachable either (TD-009 in `docs/planning/tech-debt.md`). Until that is done, the app can sign in and then only says that no numbers have arrived. Signing out on the server revokes nothing either (TD-010). The watch forgets its tokens before it tells the server, so they are gone from the watch in any case.

## Clarifications

### Session 2027-01-02

- Q: Why not Wear OS, which does pair with our phone app? → A: The request was for watchOS. A Wear OS tile would reach more of our users, because it could read from the phone app without a server. It would share the rules and the mockups of this spec, and no code.
- Q: What does the watch show? → A: The month's spending, its three largest categories and the rest, all categories with their amounts, and the month's income. No single transaction, no merchant, no balance, no account.
- Q: Which numbers? → A: The same as on the phone: main categories, the three largest and «بقیه», and percentages that add up to 100 (largest remainder). Amounts are shown in Toman.
- Q: Can it change anything? → A: No. The phone's database is the system of record (INV-3). The watch only reads.
- Q: What is stored on the watch? → A: The last month it received, the session tokens, and the masked phone number. Signing out removes all of them. The key that registers the watch is used once and not kept: the server takes a key once and never asks for it again.
- Q: Which month is "this month"? → A: The Jalali month in Tehran, whatever the watch's own time zone and calendar are.
- Q: Is a second sign-in on the watch acceptable? → A: Yes. There is nothing to copy the session from. It is needed once, and again only if the session ends.
- Q: Which watches? → A: watchOS 10 and later (Series 4 and newer, SE, Ultra), without an iPhone app.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See this month at a glance (Priority: P1)

Someone raises their wrist in a shop and wants to know where they stand. They open the app and read «خرج‌های دی: ۳۴٬۲۰۰٬۰۰۰ تومان», and below it that food took 45% of it.

**Why this priority**: It is the whole reason for the app.

**Independent Test**: Give the app a server that answers with a fixed month, and compare total, order, percentages and wording with W01.

**Acceptance Scenarios**:

1. **Given** a month with six main categories, **When** the app opens, **Then** it shows the total in Toman, the three largest categories in order, «بقیه», and percentages that add up to 100.
2. **Given** categories such as `food.cafe` and `food.groceries`, **When** the month is shown, **Then** both count as «خوراک».
3. **Given** numbers from an earlier visit and no connection, **When** the app opens, **Then** it shows those numbers at once, with the time they are from.
4. **Given** a month without spending, **When** the app opens, **Then** it says «در این ماه هزینه‌ای ثبت نشده است».
5. **Given** it is the first day of a new Jalali month in Tehran, **When** the app opens, **Then** it asks for the new month and does not show last month's total as if it were this month's.
6. **Given** cloud sync is off on the phone, **When** the app opens, **Then** it says what to turn on, and where.

---

### User Story 2 - Sign in on the watch (Priority: P1)

They type their mobile number on a keypad, receive a code on the phone, type its five digits, and see their month.

**Why this priority**: Without a session there is nothing to show.

**Independent Test**: Run the sign-in against a local `core-api` with the test code provider, from an empty keychain to a user session.

**Acceptance Scenarios**:

1. **Given** the app has never been used, **When** they enter a valid number, **Then** the watch registers itself, solves the captcha without asking them anything, and a code is sent.
2. **Given** the fifth digit is typed, **Then** the code is sent without another tap.
3. **Given** a wrong code, **Then** the app says so and how many tries are left.
4. **Given** an expired code, **Then** the app offers a new one.
5. **Given** too many requests, **Then** the app says how long to wait, as the server told it.
6. **Given** a session that ended on the server, **When** the app asks for the month, **Then** it goes back to the sign-in and removes the stored month.

---

### User Story 3 - Keep the numbers to themselves (Priority: P2)

Other people can see a wrist. The numbers disappear when the wrist goes down, and can stay hidden until a tap.

**Why this priority**: A watch is the least private screen a person has.

**Independent Test**: Render every screen with the wrist down and with hiding on, and check that no digit of an amount is in it.

**Acceptance Scenarios**:

1. **Given** an always-on display, **When** the wrist goes down, **Then** no amount, category or percentage can be seen.
2. **Given** «پنهان‌کردن مبلغ‌ها» is on, **When** the app opens, **Then** it shows a cover until a tap, and covers again the next time.
3. **Given** they sign out, **Then** the stored month and the tokens are gone from the watch, even without a connection.

---

### User Story 4 - What is left of the budget (Priority: P3, later)

Under the total they see «۷۵٪ بودجه مصرف شده». The summary has no budgets yet. The proposal is in `contracts/openapi-delta.md`. It is not part of the first version.

### Edge Cases

- The server answers with a category the watch does not know: its amount counts under «سایر».
- An amount, or a sum of amounts, does not fit in 64 bits: the app shows that the numbers are not available. It never shows a wrong number.
- The access token expires between two requests: it is renewed once, and the request repeated once. Two requests at the same time renew it only once, because using a renewal token twice ends the session.
- The app is closed right after the server renewed a token: the new token is stored before anything else uses it.
- The server sends something that is not valid: treated like no connection, and the last numbers stay.
- The month changes while the app is open: the next refresh asks for the new month.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The app MUST show the spending of the current Jalali month in Tehran, from `GET /v1/dashboard/summary`, in Toman with Persian digits.
- **FR-002**: It MUST group categories by their main category, show the three largest and the rest, and round percentages by largest remainder, as the phone's dashboard does.
- **FR-003**: It MUST show the last stored month at once and refresh it when it is older than 15 minutes or on request. It MUST show the time of the numbers when they are older than an hour or the refresh failed.
- **FR-004**: It MUST register itself as a device of its own, with a new Ed25519 key each time. The private key MUST NOT leave the watch.
- **FR-005**: It MUST sign in with a mobile number and a five-digit code, on a keypad of its own, and handle a wrong code, an expired code, too many requests and no connection with the messages in W02.
- **FR-006**: It MUST renew an expired access token once per request, one renewal at a time, and store the new tokens before using them.
- **FR-007**: It MUST show no amount, category or percentage while the display is dimmed, and MUST offer a setting that covers them until a tap.
- **FR-008**: Signing out MUST remove the tokens and the stored month from the watch, whether or not the server can be reached.
- **FR-009**: All money MUST be `Int64` Rials (INV-7). No `Float`, `Double` or `Decimal` may hold an amount.
- **FR-010**: The app MUST talk to `core-api` only (INV-4), over HTTPS outside a local build, and MUST NOT log a number, a code, a token or an amount.

### Key Entities

- **Month summary**: a Jalali month, income, spending, and the spending of each category, as the server sent it, with the time it was received.
- **Device**: this watch as the server knows it. Its id is inside the tokens.
- **Session**: the access token, its expiry and the renewal token, for a guest or for a user, and the masked number of the user.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For the same month, the watch and the phone show the same total, the same order of categories and the same percentages, in every shared test case.
- **SC-002**: The stored month is on the screen within one second of opening the app (measured on a watch).
- **SC-003**: Someone who knows their number signs in within 60 seconds (measured with three people).
- **SC-004**: After signing out, neither the keychain nor the app's files hold a token or an amount.
- **SC-005**: No screen shows a digit of an amount while the display is dimmed or covered.

## Out of Scope

Single transactions, changing anything, budgets, complications and tiles, notifications, voice, other months, an iPhone app, Wear OS, and publishing in the App Store.
