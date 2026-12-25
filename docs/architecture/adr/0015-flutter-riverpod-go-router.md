# ADR-0015: Use Flutter Riverpod and go_router for mobile state management and routing

- **Status:** Proposed
- **Date:** 2026-12-16
- **Deciders:** Mobile / Frontend Team
- **Supersedes / Superseded by:** —

## Context

`docs/architecture/architecture.md` (§19, Q8) left the Flutter state-management library open for a Sprint 1 frontend team decision to be captured as an ADR. In parallel, the mobile application (`apps/mobile`) required a routing architecture capable of supporting:

- **Local-first reactive data (INV-3):** UI widgets observe encrypted SQLite (`drift` + `SQLCipher`) streams, settings controllers, and background capture state without tight coupling to `BuildContext`.
- **Isolated testability:** Widget, golden, and route tests must override repositories, design-system versions (`AppDesignVersion.calmV2` vs `receiptV1`), and controllers cleanly without global mutable singletons.
- **Structured navigation:** A 4-branch bottom-navigation shell (`dashboard`/`accounts`, `ledger`, `budget`, `crypto`), nested detail routes, root-navigator modal bottom sheets and dialogs, compile-time gated developer routes (`/_gallery`), and Persian RTL defaults.

## Decision

Adopt **`flutter_riverpod`** with handwritten providers for state management and **`go_router`** for declarative routing in `apps/mobile`, reflecting the verified baseline in `apps/mobile/pubspec.yaml` and `apps/mobile/pubspec.lock`:

- **State management (`flutter_riverpod`):** Declared as `^2.6.1` in `apps/mobile/pubspec.yaml` and resolved to `2.6.1` (with transitive `riverpod` `2.6.1`) in `apps/mobile/pubspec.lock`.
  - `apps/mobile/lib/main.dart` wraps `SmartFinanceApp` in a root `ProviderScope` (for example overriding `designVersionProvider` to `AppDesignVersion.calmV2`).
  - `apps/mobile/lib/app.dart` uses `ConsumerStatefulWidget` (`SmartFinanceApp`) to observe `appLockControllerProvider`, `designVersionProvider`, `nativeCaptureProvider`, and `guestAuthServiceProvider`.
  - All providers across `apps/mobile/lib/` are currently **handwritten** (`NotifierProvider`, `StateNotifierProvider`, `StateProvider`, `FutureProvider`, and `StreamProvider`, including `.family` and `.autoDispose` modifiers), with zero `@riverpod` annotations or generated provider files.
- **Routing (`go_router`):** Declared as `^14.6.2` in `apps/mobile/pubspec.yaml` and resolved to `14.8.1` in `apps/mobile/pubspec.lock`.
  - `apps/mobile/lib/core/router/app_router.dart` defines `buildAppRouter({String initialLocation = '/'})`, configuring a declarative `GoRouter` with `StatefulShellRoute.indexedStack` across the four primary navigation branches, root-navigator modal bottom-sheet and dialog routes (`ModalBottomSheetPage`, `DialogPage`), and compile-time `/_gallery` gating (`kGalleryEnabled`).
  - `SmartFinanceApp` passes `_router` into `MaterialApp.router(routerConfig: _router, ...)`.
- **Tracked future migration (T072 open criterion):** The original Foundations T072 target specifies **Riverpod 3 + `riverpod_generator`**. Neither `riverpod_generator` nor `riverpod_annotation` is currently present in `apps/mobile/pubspec.yaml` (where `build_runner: ^2.7.0` currently serves Drift's `app_database.g.dart` only). Keeping this ADR at `Proposed` records the deployed `2.6.1` / `14.8.1` baseline while keeping the Riverpod 3 + codegen migration (or a formal revision of T072) explicitly tracked.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **`flutter_riverpod` 2.x (handwritten) + `go_router` (chosen baseline)** | Compile-safe provider references without `BuildContext` lookup errors; `ProviderScope` / `UncontrolledProviderScope` overrides make widget and route tests easy to isolate; first-class `AsyncValue` support for `FutureProvider` / `StreamProvider` over Drift streams; `go_router` provides a declarative route graph with `StatefulShellRoute.indexedStack` and deep-linkable paths; zero Riverpod codegen step in CI today. | More manual boilerplate than `@riverpod` code generation; mixes `NotifierProvider`, `StateNotifierProvider`, and `StateProvider` idioms; lags the Riverpod 3 + `riverpod_generator` target until migrated. |
| **`flutter_riverpod` 3 + `riverpod_generator` (tracked target)** | Standardized `@riverpod` syntax and generated `.g.dart` providers reduce boilerplate and unify provider definitions; modern Riverpod 3 APIs. | Requires a breaking major upgrade (`2.6.1` → `3.x`), refactoring handwritten providers and `ProviderScope` test overrides across `apps/mobile/lib/` and `test/`, and running/verifying generated `.g.dart` files in CI. |
| **`Bloc` / `Cubit`** | Explicit event and state classes enforce strict, traceable transitions; mature testing story (`blocTest`). | Higher ceremony and class count for simple reactive Drift streams; lacks built-in dependency graph / scoped overrides without pairing with `get_it` or `RepositoryProvider` (`BuildContext`-coupled). |
| **`Provider`** | Lowest initial setup cost and minimal conceptual overhead over `InheritedWidget`. | More manual `BuildContext` wiring and `MultiProvider` / `ProxyProvider` composition; runtime `ProviderNotFoundException` failure mode; weaker ergonomics for parameterized async streams and scoped test overrides. |
| **Imperative `Navigator` 1.0 (routing alternative)** | Zero external package dependency. | Lacks a declarative route graph, URL/path parameter parsing, and built-in `StatefulShellRoute.indexedStack` branch state preservation. |

## Consequences

**Positive**
- Scoped `ProviderScope` and `UncontrolledProviderScope` overrides cleanly isolate widget and navigation tests (as used in `apps/mobile/test/app/routes_test.dart` and `apps/mobile/test/app/gallery_gate_test.dart`).
- Seamless integration with Flutter widget lifecycles (`ConsumerStatefulWidget` in `SmartFinanceApp`, `ConsumerStatefulWidget` modal sheets in `app_router.dart`) and reactive local SQLite streams.
- `go_router` centralizes the application's route graph, modal sheets, and tab-branch state preservation in a single declarative module (`buildAppRouter`).
- No Riverpod `build_runner` step is required in local development or CI for the current baseline.

**Negative / accepted trade-offs**
- Handwritten providers introduce moderate boilerplate and retain legacy `StateNotifierProvider` / `StateProvider` usage alongside `NotifierProvider`.
- **Deferred migration cost to Riverpod 3 + `riverpod_generator`:** Adopting Riverpod 3 with codegen later will require:
  1. Auditing and migrating all handwritten providers (`NotifierProvider`, `StateNotifierProvider`, `StateProvider`, `FutureProvider`, `StreamProvider`, `.family`, `.autoDispose`) to Riverpod 3 / `@riverpod` equivalents.
  2. Updating and re-verifying all `ProviderScope(overrides: [...])` and `UncontrolledProviderScope` usages across widget and route tests.
  3. Integrating `riverpod_generator` into `build_runner` workflows and enforcing generated-file freshness checks (plus `**/*.g.dart` analyzer exclusion alignment) in CI.

## Revisit when

- A dedicated post-Foundations migration sprint is scheduled to upgrade `flutter_riverpod` from `2.6.1` to Riverpod 3 and adopt `riverpod_generator`, or the team formally revises the T072 acceptance criteria to accept handwritten Riverpod 2.x for MVP.
- Handwritten provider boilerplate or mixed `StateNotifierProvider` / `NotifierProvider` patterns begin causing recurring bugs or review friction across feature squads.
- CI already executes `build_runner` on clean checkouts alongside `drift_dev` and `flutter gen-l10n` with verified generated-file checks.
