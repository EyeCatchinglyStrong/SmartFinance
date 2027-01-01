# SmartFinance / حسابچی — Prioritized Roadmap (Sprints 4–6)

> **A snapshot from 9 December 2026, kept as history.** The plan that counts is
> [`sprint-plan-2026-12-16.md`](sprint-plan-2026-12-16.md). It lists what changed since then, and its owners and
> dates replace the ones on this page. What is still worth reading here: the order of the work with its
> reasons (§2 and §4), and the two feasibility studies, voice entry (§5) and smartwatch (§6).

| | |
|---|---|
| **Prepared** | 2026-12-08, after the midterm. Progress updated 2026-12-09 |
| **Baseline** | `main @ af1ebde`, cross-checked against the status page of the midterm presentation |
| **Inputs** | [`features-and-scope.md`](../features-and-scope.md), [`grading-rubric.md`](../grading-rubric.md), [`sprint3-5-assignments.md`](sprint3-5-assignments.md), [`tech-debt.md`](tech-debt.md), `specs/001`–`022` |
| **Assumption** | Two-week sprints from 2026-12-09. Final demo date not confirmed: shift the sprint boundaries, not the order |

> **Read this first.** The `tasks.md` checkboxes are stale. 005 shows 1/48 done, yet the
> OTP, refresh, captcha and device endpoints are live on `main`. The status below comes from
> the code, not the checkboxes. Running `/speckit-converge` on each feature (P1-9) fixes this.

---

## 1. Where we actually are

| Area | State | Evidence |
|---|---|---|
| `core-api` (Go) | **Real.** auth, devices, classify, catalog, crypto, search, spaces, sync, admin, outbox | `services/core/internal/usecase/*` |
| AI service | **Real.** Cascade L2→L3→L4 with a real LLM, calibration, eval gates in CI, RAG, semantic search | 648 passing tests |
| Mobile UI | **Partly built, not wired.** Ledger, accounts, dashboard and manual entry exist but render in-memory seed data; only login calls `core-api` | `data/remote/core_api_client.dart` is used only by `login_page.dart` |
| Crypto (Module 6, one of the three core promises) | Backend **real** (CoinGecko, Nobitex, balances, prices). Mobile is a **placeholder tab** | `_TabPage('رمزارز', …)` in `app_router.dart`; 010 has 8 open front tasks |
| Budget (Module 5) | Runs on the device only, so no backend needed. Mobile is a **placeholder page** | `budget_placeholder_page.dart`; 012 has 17 open front tasks |
| Dong / Shared Spaces (Module 7) | Backend **real** (spaces, expenses, settlements, settlement plan). **No mobile code** | `usecase/spaces`; 013 has 8 open front tasks, c12/c13/c14 already **APPROVED** (their GitHub issues still say "Blocked by": stale) |
| On-device DB (INV-3) | **Missing.** No `drift` / `SQLCipher` in `pubspec.yaml` | — |
| SMS capture (the core promise) | **Missing.** The only Kotlin file is `MainActivity.kt` | — |
| Perf (Track 2) | Mostly done: 020 is 20/22, k6 + report exist | `perf/` |
| Observability | Prometheus + Grafana in compose, Sentry in core. No Loki | `deploy/compose/observability/` |
| Cloud infra (Track 1) | **Missing.** No Helm/K8s, no scheduled backup, no git tags | 019 is 0/26 |
| Known defects | LLM failover can't fire (`ClassifyTimeout` = 3 s, failover needs ≈ 2.9 s), and the AI service's own 2.5 s level timeout cuts off almost every hosted-LLM call (TD-008). Fixed on branches, PRs pending: one DB role for the `ai` schema (now split), golden set (now 337 rows) | midterm-status §3, `services/ai/evals/README.md` |

**Bottom line.** Backend and AI are ahead. **Mobile is the bottleneck**, and it decides the
35-point live-demo criterion ("UI + API + Database"). Front owners already hold the heaviest
loads (Aria 78, Sepehr 77, Amirhossein 88 open tasks), so every new front feature competes
with P0 work. Crypto, budget and dong have their backends (or need none) but no real screens:
together that is 33 front tasks, and they are core modules, not extras.

---

## 2. Priority rules

| Level | Meaning | Rule |
|---|---|---|
| **P0** | Without it the product is a mockup: the demo criterion and INV-1/INV-3 fail | Nothing else starts in a lane until its P0 items are moving |
| **P1** | Open rubric points (Mandatory Core + Tracks 1–3), and correctness debt | Ordered by points per hour |
| **P2** | New product features that strengthen the story (voice) | Only after the P0 front chain lands |
| **P3** | Stretch with no rubric weight (smartwatch app) | Backlog. Pull in only with idle capacity |

---

## 3. Roadmap at a glance

```
            Sprint 4 (Dec 9–22)          Sprint 5 (Dec 23–Jan 5)        Sprint 6 (Jan 6–19)
front   ██ P0 drift+SQLCipher ──► ██ P0 wire screens + SMS adapter ──► ▓ P1 crypto · budget ──► ▓ P1 dong   ░ P3 watch notif
back    ██ P0 timeout fix · real OTP · TD-001/002   ▓ P1 ZAP · CORS · headers   ▓ P2 voice contract
ai      ██ P0 DB roles · golden set 300   ▓ P1 coverage · converge   ▓ P2 finish 022 → 023 voice entry
devops  ██ P1 Helm/K8s (15 pts) ──► ▓ Loki · backup cron · tags · Trivy ──► ▓ final freeze
design  ██ v2 decision + S01–S16 approval ──► ▓ v2 tokens + kit in Flutter ──► ▓ v2 per-screen pass   (all Mohammad Yavari)
```

---

## 4. Ordered backlog

### P0 — make the app real (Sprint 4 → early Sprint 5)

| # | Item | Lane | Spec | Depends on | Why now | Owner |
|---|---|---|---|---|---|---|
| P0-1 | Local DB: `drift` + `SQLCipher` schema, DAOs, migrations, key in `flutter_secure_storage` | `[front]` | 003 front (14 open) | — | INV-3. Every screen and sync reads from it | Aria |
| P0-2 | Repositories behind the existing screens: ledger, accounts, dashboard, review queue read from the local DB instead of seed state | `[front]` | 008, 009, 011, 007 front | P0-1 | Removes the "seed data" disclaimer from the demo | Amirhossein (Aria pairs on DAOs) |
| P0-3 | Call `core-api` from the app: `/v1/classify`, `/v1/feedback`, `/v1/catalog/*`, `/v1/crypto/*`, `/v1/sync/*` | `[front]` | 007, 010, 016 front | P0-2 | Closes the 35-point UI+API+DB gap | Mohammad Amin |
| P0-4 | Kotlin SMS + notification capture adapter, platform channel, on-device L0/L1 template parser, PII scrub before any call | `[front]` | 006 (25 front + 14 back open) | P0-1 | "Zero manual entry" is the product. INV-1/INV-2 | Sepehr |
| P0-5 | Grow L1 templates past 6 (4 banks) and implement TD-006 normalizers (`jalali_date`, `time_hm`, `merchant_clean`) | `[back]` | 006, TD-006 | — | P0-4 is useless without bank coverage | Sadra |
| P0-6 | Make `ClassifyTimeout` configurable (≥ 4 s for the classify path) so LLM failover can actually fire. **AI half found 2026-12-09:** `SF_AI_LEVEL_TIMEOUT_S` = 2.5 s cuts off almost every hosted-LLM call (6 of 337 golden rows answered; 94.1% accuracy at 15 s vs 86.9% at 2.5 s). Raise both together, core's above the AI's | `[back]` | 007 | — | Small fix; a demo-day outage risk today | Sadra (core) + Roham (AI level timeout) |
| P0-7 | Split the `ai` schema into an owner role (migrations) and a DML-only runtime role | `[ai]` | 003 T032 | — | **Done 2026-12-09** on branch `sprint4/Ai/feat/ai-db-roles` (pushed, PR pending): `SF_AI_MIGRATE_POSTGRES_DSN`, startup refuses a DDL-capable login | Roham (Mahziar: `bootstrap.sql`) |

**Why this split.** Sepehr already owns 006 front, so the SMS adapter (P0-4) stays there.
Aria built the 004 kit, and the data layer goes under it (P0-1). Amirhossein binds the screens
built earlier to it (P0-2). Mohammad Amin has the lightest front load (35), which leaves room for the
`core-api` client layer (P0-3): DTOs from `openapi.yaml`, auth interceptor, retry. That can start
against the contract before P0-2 lands. Sadra has the most spare backend capacity and
takes P0-5 and P0-6. TD-006 is listed under Mohammad Yavari in `tech-debt.md`; hand it to Sadra
with P0-5 so Yavari stays on design and 013/016–018 backend.

### P1 — collect the open rubric points (Sprint 4–5, parallel lanes)

| # | Item | Rubric pts | Lane | Spec | Owner |
|---|---|--:|---|---|---|
| P1-1 | Helm charts, ≥ 2 replicas, Ingress, on K8s (k3s on the VPS is enough) | **15** | `[devops]` | 019 | Mahziar |
| P1-2 | E2E user flows on the app (Flutter `integration_test`, or Playwright on the admin web) | 5 | `[front]` | 021 | Mohammad Amin |
| P1-3 | Coverage ≥ 75 % with HTML reports for Go, Python, Dart in CI | 3 + part of 20 | all | 001, 021 | Mahziar (CI reports); Sadra (Go), Roham (Python), Aria (Dart) raise their own numbers |
| P1-4 | Loki + Promtail in Grafana | 4 | `[devops]` | 019 | Mahziar |
| P1-5 | Scheduled, encrypted `pg_dump` backup (cron) + restore drill | 4 | `[devops]` | 019 T022–T023 | Sadra |
| P1-6 | OWASP ZAP baseline scan on staging; fix findings | 3 | `[back]` | 021 | Sadra (moved from Mohammad Yavari, see P1-19) |
| P1-7 | Release tags with SemVer (`v0.4.0` per sprint) triggering `images.yml` | 3 | `[devops]` | — | Mahziar |
| P1-8 | Trivy + `pip-audit` + `govulncheck` in CI | 2 | `[devops]` | 001 T095 | Sadra |
| P1-9 | Run `/speckit-converge` per feature, sync checkboxes to GitHub/Jira | 5 (issue tracking) | all | — | Roham runs it; each feature owner confirms their checkboxes |
| P1-10 | Golden set ≥ 300 rows; replace the "target" level-distribution chart with a measured one. **Done 2026-12-09** on branch `sprint4/Ai/feat/golden-set-300` (pushed, PR pending): 337 rows, measured dictionary 57.9% / retrieval 33.2% / none 8.9%. Open: second labeler | supports AI 26 | `[ai]` | 007 T005 | Roham |
| P1-11 | Real OTP SMS provider behind the existing port (keep `otp/fake` for tests) | demo credibility | `[back]` | 005 | Sadra (moved from Mohammad Yavari, see P1-19) |
| P1-12 | Close TD-001 (JWT on `/v1/crypto/*`) and TD-002 (Redis cache + limiter) before staging is public | security | `[back]` | tech-debt | Sadra |
| P1-13 | Domain + HTTPS + UFW + secure headers + CORS allow-list on the VPS | 3+2+2+2 | `[devops]` | 019 | Mahziar |
| P1-14 | Remaining 014–017 screens: export, settings, sync, shredding | demo breadth | `[front]` | 014–017 | Aria 014 + 017 · Amirhossein 015 · Sepehr 016 |

P1-14 is large (≈ 40 front tasks). Do it **only after P0-2**, so these screens bind to the
real data layer once, not twice. Admin web (018 front, Mohammad Amin) can run in parallel any time.

### P1 — core product modules: crypto, budget, dong (Sprint 5 → Sprint 6)

These are Modules 5–7 of the scope document, not extras. Each has its backend ready (or needs
none), so the remaining work is front only. They go **ahead of P1-14** and of all P2/P3 work.

| # | Item | Lane | Spec | Depends on | Sprint | Owner |
|---|---|---|---|---|---|---|
| P1-15 | **Crypto portfolio**: S08 portfolio, S09 add address with QR scan, M10 asset sheet, valuation in `BigInt`, `crypto_sync` against `/v1/crypto/*`, E2E (8 tasks). Fewest tasks and a core promise ("One View of All Assets"), so it goes first | `[front]` | 010 | P0-1 (addresses stored locally), P1-12 before staging is public | 5 | Sepehr (owns 010 front) |
| P1-16 | **Budget**: drift tables (`budgets`, `budget_alert_log`, `recurring_series`), Jalali month periods, status (stable / warning / over), budget editor, alerts, recurring detection (17 tasks) | `[front]` | 012 | P0-1, P0-2 (needs real ledger rows) | 5 | Amirhossein (proposed 012 front) |
| P1-17 | **Dong / Shared Spaces**: S11 list, S12 detail and bill splitter, create/join sheet, share-to-space from S05, settlement summary, two-device E2E (8 tasks) | `[front]` | 013 | P0-3 (calls `/v1/spaces/*`), c12/c13/c14 approvals | 5–6 | **Mohammad Amin** (moved from Sepehr) |
| P1-18 | Dong mockups c12 (create/join), c13 (add expense), c14 (space settings) are **already APPROVED**. Only needed again if P1-19 adopts v2 (redraw in v2, re-approve); otherwise close it | `[design]` | 013 | P1-19 | 4 | Mohammad Yavari |

**Why dong moves to Mohammad Amin.** `next-tasks.csv` proposes 013 front for Sepehr, which
would put P0-4 (SMS), P1-15 and P1-17 on one person. Dong only calls `/v1/spaces/*`, and
Mohammad Amin is already building the `core-api` client (P0-3), so it fits there. 013's backend is
done and its contract is sealed. Sepehr keeps P0-4 and P1-15.

### P1 — UI migration to v2 and all design work (Mohammad Yavari)

`docs/design-system/screens/*_v2.html` holds 16 "Calm money" v2 screens (S01–S16) with a new
palette, rounded corners and soft shadows. `_v2.css` marks it **PROPOSAL**: it needs an ADR,
a DESIGN.md v2 and designer approval before any code follows it. The Flutter side is cheap to
switch: every colour comes from `core/theme/receipt_tokens.dart` (48 lines) and
`receipt_theme.dart` (80 lines), the shared kit is 10 files in `ui/receipt/`, and there are no
hard-coded colours in feature code. 19 golden images will change.

All of it goes to **Mohammad Yavari**, so one person owns the look from mockup to pixels.

| # | Item | Lane | Depends on | Sprint | Why this order |
|---|---|---|---|---|---|
| P1-19 | **Decide v2.** ADR-0016 (Receipt → Calm money), DESIGN.md v2 (tokens, radii, shadows, components), approve S01–S16 v2 in `SCREEN_CATALOG.md`. Update the mockup rules that say "0px corners, Receipt tokens only" in the rules for agents, `design-mockup-workflow.md` and the constitution | `[design]` | — | 4, week 1 | Crypto, budget and dong screens start in Sprint 5. Decide before they are built, or they get built twice |
| P1-20 | **Pending approvals and new states, drawn in v2:** the reworked voice-to-label UI (c29 is superseded by the 022 redesign), c12/c13/c14 dong in v2 only if v2 is adopted (P1-18), c09 budget editor, c30 voice quick entry, plus v2 versions of any c-state a Sprint 5–6 screen needs (c17 export, c20–c22 sync) | `[design]` | P1-19 | 4–5 | Front owners are blocked on these gates |
| P1-21 | **Tokens and theme.** Replace the Receipt values in `receipt_tokens.dart` / `receipt_theme.dart` with v2 colours, radii and elevation. Rename to `app_tokens.dart` only if the ADR says so. Money formatting is untouched (`int64` Rials) | `[front]` | P1-19 | 4 | One central change re-skins every screen at once |
| P1-22 | **Kit.** Migrate the 10 widgets in `ui/receipt/` (surfaces, actions, text, data rows) to v2 components: cards, pills, floating nav bar. Regenerate the 19 goldens and review each diff | `[front]` | P1-21 | 4–5 | Screens use the kit, so P0-2 work keeps merging without conflicts |
| P1-23 | **Per-screen pass.** Where v2 changes layout, not just style (S02 dashboard, S04 ledger, S07 accounts, S13 analytics), adjust each screen **after its P0-2 wiring merges**, one PR per screen | `[front]` | P1-22, P0-2 per screen | 5–6 | Never edit a screen while its owner is rewiring it |
| P1-24 | **Figma.** Rebuild the component library, S01–S16 frames and prototype flows in v2 (021 T001–T003 were drawn in Receipt) | `[design]` | P1-19 | 5–6 | Rubric design evidence must match the shipped app |

**If v2 is not approved in Sprint 4 week 1**, drop P1-21 to P1-24 and keep Receipt. Nothing
else in this roadmap depends on v2.

**Role note.** P1-21 to P1-23 are `[front]`, outside Mohammad Yavari's Sprint 1 roles
(`[back]` + `[design]` + simple `[devops]`). The team asked for one owner. To make
room, P1-6 (ZAP) and P1-11 (real OTP) move to Sadra.

### P2 — voice (Sprint 5–6)

| # | Item | Lane | Spec | Depends on | Owner |
|---|---|---|---|---|---|
| P2-1 | Finish **022 voice-to-label**. Moved to server-side STT ([ADR-0017](../architecture/adr/0017-server-side-persian-stt.md)); AI, core and app data layer are done. **2026-12-09:** no-op guard (T035) took `eval-voice` holdout from 76.9% to 92.3%, gate raised to 0.85. Remaining: T031 UI (waits for the reworked design; c29 is superseded), T034 CI audio round trip, v08 (no-amount phrase) | `[design]` `[front]` `[back]` | 022 | P0-2, reworked voice design | Roham (already on `sprint3/Ai/feat/voice-to-label`); Mohammad Yavari designs the reworked voice UI |
| P2-2 | **New 023 voice quick entry** (create a transaction by voice). See §5 | `[front]` `[ai]` `[design]` | 023 (new) | P2-1, P0-1, S06 | Roham (spec, grammar, resolver, sheet); Mohammad Yavari (c30 mockup + approval) |

### P3 — smartwatch (Sprint 6 or backlog)

| # | Item | Lane | Depends on | Owner |
|---|---|---|---|---|
| P3-1 | Actionable notifications (review queue + budget alerts) that Wear OS mirrors automatically. See §6 | `[front]` | P0-4, P1-16 (budget alerts) | Sepehr (shares the notification channel with P0-4); Amirhossein supplies budget-alert events |
| P3-2 | Native Wear OS tile "spent today / budget left" | `[front]` | P3-1. **Backlog** | Unassigned |

---

## 5. Feasibility: voice transaction entry → **Feasible. Do it in Sprint 5–6.**

022 already explicitly excludes "creating a transaction by voice". That is the gap this fills.

**What the user does.** Taps the mic on S06 (or a long-press on the ledger FAB) and says
«۸۵ تومن کافه با کارت ملت دیروز». A sheet shows amount ۸۵٬۰۰۰ تومان, merchant, category,
account, and date, all editable, and saves only on «ثبت».

**Why it is worth it.** Cash and card-to-card spending never produce a bank SMS, so they're
exactly the rows "zero manual entry" misses. It also makes the 8-point "AI-powered feature"
demo stronger: speech → parser → cascade → ledger, live.

**Why it is cheap.** About 70 % of it already exists in 022:

| Piece | Reuse |
|---|---|
| On-device `fa-IR` speech, no audio egress | 022 capture controller (T014) |
| Persian amount grammar, `int64` Rials, unit words | 022 parser, done and property-tested |
| Merchant → category through `/v1/search/interpret` (L2 + L3) | 022 resolver, done |
| Writing the row | 008 manual-entry use case (S06) |

**New work (≈ 10–14 tasks):**
1. Grammar extension: optional account token («با کارت ملت», «نقدی»), relative dates («دیروز», «پریروز», weekday names → Jalali), direction words («گرفتم», «واریز»). Pure Dart, property tests.
2. Account resolution against the local accounts table (009). No network.
3. Confirmation sheet that pre-fills S06 rather than a new form. New mockup `c30` + approval (c19, c23 and c24 are reserved by 015 and 017).
4. Feedback vote reuse: same consented `/v1/feedback` path.

**Privacy stays intact.** Same rule as 022: no server STT, no LLM on the transcript. Only the
scrubbed merchant token leaves the device. The parser stays deterministic, so nothing new
crosses INV-1/INV-2/INV-4.

**Main risk.** Not every Android device has an on-device Persian speech model. **Spike this on
2–3 real team phones on day 1 of Sprint 5.** If coverage is poor, evaluate an offline Vosk
Persian model as a bundled fallback (check size and licence first), and keep typed quick
entry («۸۵ کافه» in a text field) as the guaranteed path. The parser is the same either way.

---

## 6. Feasibility: smartwatch → **Partly. Do notifications, defer the watch app.**

| Tier | What | Feasible? | Cost | Verdict |
|---|---|---|---|---|
| 1 | **Actionable notifications** from the phone: "اسنپ ۱۲۳٬۵۰۰ تومان: حمل‌ونقل؟ [تأیید] [تغییر]" and budget-limit alerts. Wear OS mirrors notifications and their actions with no watch code; most other watches show the text | Yes | Low: one notification service + action handlers, on the phone | **Do it** (Sprint 6). It's also a better review-queue UX on the phone |
| 2 | **Wear OS tile / complication**: today's spend, budget left | Technically yes | Medium–high: native Kotlin (Tiles API + Wearable Data Layer), Flutter support on Wear OS is unofficial, extra test devices | **Backlog** |
| 3 | **Voice entry on the watch** | Not realistically | High: watch app + Persian on-device STT on the watch, which is unlikely to exist | **No** |

**Why defer tiers 2–3:**
- **No rubric weight**, and the front lane is the team bottleneck.
- **Reach.** Tiers 2–3 need Wear OS 3+ (e.g. Galaxy Watch4 or newer). Mi Band, Huawei and Amazfit wearables, which many of our users likely own, can't run third-party tiles, though they can show tier-1 notification text.
- Tier 1 already delivers the watch use case that matters: confirming a category from the wrist.

**Privacy note for tier 1.** Amounts on a wrist are visible to others. Use
`VISIBILITY_PRIVATE` with a redacted public version, and respect a "hide amounts on
notifications" toggle in S14. All data stays on the paired devices; no server change.

---

## 7. Who does what

Proposed owners. Same convention as [`sprint3-5-assignments.md`](sprint3-5-assignments.md):
nothing is assigned on GitHub or Jira until each person agrees. Roles follow
`sprint1-task-distribution.md` (Roham `[ai]`; Mahziar `[devops]`; Mohammad Yavari `[back]` +
`[design]` + simple `[devops]`; Sadra `[back]` + simple `[devops]`; Amirhossein `[front]` +
`[back]`; Sepehr, Aria, Mohammad Amin `[front]`). The one exception is noted below the table.

| Person | Open today | Sprint 4 | Sprint 5 | Sprint 6 |
|---|--:|---|---|---|
| **Aria** `[front]` | 78 | **P0-1** drift + SQLCipher | Pair on P0-2 DAOs · P1-3 Dart coverage | P1-14: 014 export, 017 shredding screens |
| **Sepehr** `[front]` | 77 | **P0-4** SMS adapter (start) | **P0-4** finish · **P1-15** crypto | P3-1 actionable notifications · P1-14: 016 sync screens |
| **Amirhossein** `[front]` `[back]` | 88 | **P0-2** repositories behind ledger, accounts, dashboard, review queue | **P1-16** budget | P1-14: 015 settings · budget-alert events for P3-1 |
| **Mohammad Amin** `[front]` | 35 | **P0-3** `core-api` client layer against the contract · 018 admin web | P0-3 bind screens · **P1-2** E2E harness | **P1-17** dong |
| **Mahziar** `[devops]` | 89 | **P1-1** Helm/K8s · P1-13 domain/HTTPS/UFW · `bootstrap.sql` for P0-7 | P1-4 Loki · P1-7 tags · P1-3 CI reports | Freeze, tag, staging = demo |
| **Sadra** `[back]` + devops | 34 | **P0-5** bank templates + TD-006 · **P0-6** timeout fix · P1-11 real OTP | P1-12 TD-001/002 · P1-5 backup cron · P1-8 Trivy | P1-6 ZAP · hardening, Go coverage |
| **Mohammad Yavari** `[back]` `[design]` `[front]`* | 103 | **P1-19** v2 decision + S01–S16 approval · **P1-20** reworked voice UI (c12–c14 already approved) · P1-21 tokens | P1-20 c09, c30 · P1-22 kit + goldens · P1-23 start | P1-23 per-screen pass · P1-24 Figma v2 · 021 final audit |
| **Roham** `[ai]` | 46 | ~~P0-7~~ done · ~~P1-10~~ done (2nd labeler open) · AI level timeout (P0-6) · P1-9 converge | **P2-1** finish 022 · P1-3 Python coverage · 023 spec | **P2-2** 023 voice quick entry · eval report |

Bold = the item that blocks someone else; start it first. \* `[front]` for the v2 migration only (P1-21 to P1-23). Mohammad Yavari's 013/016–018
backend from `sprint3-5-assignments.md` continues alongside and is not repeated here.

**Load check.** Mohammad Amin gains the most (P0-3, P1-2, P1-17) and has the most room.
Sadra (34 open, the most room on backend) picks up 7 items, all startable on day 1. Sepehr drops from
three front features to two. Mohammad Yavari owns all design and the v2 migration; OTP and ZAP move to
Sadra to make room.

**Role exception.** Roham owns 022 and 023 end to end, including their Flutter sheets. 022 is
already in progress on that branch, and keeping voice with one person means it never waits on
the front owners, who are the bottleneck. If someone prefers the rule kept strictly, the two
sheets (≈ 4 tasks) can go to Mohammad Amin in Sprint 6 instead.

## 8. Lane summary

| Lane | Sprint 4 | Sprint 5 | Sprint 6 |
|---|---|---|---|
| `[front]` | P0-1, P0-2, start P0-4 | P0-3, finish P0-4, P1-15 crypto, P1-16 budget, P1-2 | P1-17 dong, P1-14, P3-1 |
| `[back]` | P0-5, P0-6, P1-11 | P1-12, P2 contract passthrough | P1-6 ZAP, hardening, final audit |
| `[ai]` | P0-7, P1-9, P1-10 | P1-3, P2-1 finish 022, 023 spec | P2-2 voice quick entry, eval report |
| `[devops]` | P1-1, P1-13 | P1-4, P1-5, P1-7, P1-8 | freeze, tag, staging = demo |
| `[design]` | P1-19 v2 decision, P1-20 reworked voice UI | P1-20 c09, c30 | P1-24 Figma v2 |
| v2 migration (`[front]`, Mohammad Yavari) | P1-21 tokens | P1-22 kit + goldens | P1-23 per-screen pass |

## 9. Risks

| Risk | Mitigation |
|---|---|
| Front lane overloaded (P0 plus 33 crypto/budget/dong tasks); P0 slips and the final demo is still seed data | Freeze new front scope (P2/P3) until P0-2 merges and P1-15/P1-16 are moving. Mohammad Amin (lightest front load) absorbs overflow first. Roham's voice work (P2) is self-contained and doesn't draw on front owners |
| Crypto, budget or dong tabs still placeholders at the final demo | They rank above P1-14 and all P2/P3 work; cut P1-14 scope before cutting these |
| No on-device Persian STT on real devices | Day-1 spike; typed quick entry is the guaranteed path |
| SMS formats vary across banks | Grow fixtures per bank; the admin template studio (018) + template induction cover new formats |
| K8s eats devops time | k3s on the existing VPS; Helm chart reuses the compose healthchecks |
| Stale checkboxes mislead planning | P1-9 at the start of Sprint 4 |
| v2 migration collides with P0-2 rewiring, or v2 is still undecided when Sprint 5 screens start | Decide in Sprint 4 week 1 or drop it. Tokens and kit first (central files); per-screen changes only after that screen's P0-2 merges |
