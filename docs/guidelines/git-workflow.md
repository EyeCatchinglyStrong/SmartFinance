# SmartFinance Git & Contribution Workflow

This document defines the team's official conventions for branch naming, commit formatting, explanation structures, and code review lifecycles.

---

## 1. Branch Naming Conventions

All branches must be lowercase, use hyphens (`-`) for separators, and follow the **Sprint-First** hierarchy:

```
sprint<N>/<type>/<short-description>
```

### Format Breakdown:
- **`sprint<N>`**: The active development sprint (e.g., `sprint1`, `sprint2`). Non-sprint maintenance uses `main` or `hotfix/`.
- **`<type>`**: The category of change:
  - `feat`: New feature or user story.
  - `fix`: Bug fix.
  - `docs`: Documentation, ADRs, or workflow guides.
  - `spec`: Spec-kit specifications, plans, and task breakdowns.
  - `refactor`: Internal code reorganization with no external behavior change.
  - `test`: Adding or correcting tests.
  - `chore`: Tooling, CI workflows, dependency upgrades.
- **`<short-description>`**: 2–4 descriptive words indicating the domain or ticket.

### Examples:
- `sprint1/docs/workflow-and-speckit-guides`
- `sprint1/feat/core-otp-provider`
- `sprint1/feat/app-sms-capture-adapter`
- `sprint1/fix/core-outbox-relay-lock`
- `sprint1/test/ai-cascade-evals`

### Base Branch Rule (Always Branch from `main`):
- **All branches must be branched directly from `main`.**
- `main` is the single source of truth for the entire project. Never branch off unmerged feature branches or intermediate staging branches.
- Always sync local `main` before creating a new branch:
  ```bash
  git checkout main
  git pull origin main
  git checkout -b sprint<N>/<type>/<short-description>
  ```

---

## 2. Commit Message Conventions (Conventional Commits 1.0)

We follow the [Conventional Commits v1.0.0](https://www.conventionalcommits.org/) standard.

### Header Structure (Max 72 characters):
```
<type>(<scope>): <imperative summary in lowercase, no trailing period>
```

### Approved Scopes:
- **`core`**: Go core backend (`domain`, `usecase`, `infrastructure`, `presentation`).
- **`ai`**: Python AI service (gRPC, pipeline, embeddings, gateway).
- **`app`**: Flutter mobile app and Kotlin native capture adapter.
- **`proto`**: Protobuf contracts and generated client/server stubs.
- **`spec`**: Spec-kit files (`spec.md`, `plan.md`, `tasks.md`, `constitution.md`).
- **`docs`**: ADRs, architecture docs, and technical specifications.
- **`ci`**: GitHub Actions, Dockerfiles, and Helm/K8s manifests.

---

## 3. Commit Body: Explaining the "Why"

A commit header states **what** changed. The commit body must explain **why** it changed and the architectural rationale.

### Full Commit Template:
```gitcommit
<type>(<scope>): <short summary in imperative mood>

[Motivation / Problem Context]
Why is this change necessary? What problem does it solve?
Reference the requirement or issue (e.g., Fixes #14, Implements FS §6.2).

[Solution & System Mechanics]
How does this change solve the problem?
Mention non-obvious design choices, trade-offs, or invariants preserved.

[Breaking Changes (if any)]
BREAKING CHANGE: <description of breaking change and consumer migration steps>

[References / Issue Links]
Closes #14
Refs #12
```

### Real-World Example:
```gitcommit
feat(core): implement pluggable OTPProvider with Bale and mock drivers

Introduce an OTPProvider interface in internal/domain/auth to decouple
user verification from commercial SMS gateways.

- Added BaleBotProvider for free, instant OTP delivery during demo testing.
- Added MockOTPProvider logging codes to stdout for local Docker & CI environments.
- Wired provider selection via AUTH_OTP_PROVIDER environment variable.
- Preserves local-first privacy: phone numbers are kept in memory during 
  verification and not persisted until the user confirms opt-in sync.

Closes #14
```

---

## 4. Pull Request & Code Review Lifecycle

1. **Open Draft PR Early:**
   Push your branch and open a Draft Pull Request (`gh pr create --draft`) as soon as you begin work to give team members visibility.
2. **Title & Linking:**
   Name the PR using the same convention: `feat(core): implement OTPProvider interface`.
   In the description, link the associated issue: `Closes #14`.
3. **CI Quality Gates:**
   All automated checks must pass before a review is requested:
   - Go / Python / Dart unit tests passing.
   - Linters clean (`golangci-lint`, `ruff`, `flutter analyze`).
   - `buf breaking` and `buf lint` passing for Protobuf changes.
4. **Peer Review:**
   At least one peer engineer must review and approve before merging.
5. **Merge Strategy:**
   Use **Squash and Merge** or **Rebase and Merge** to maintain a linear, bisectable `main` git history.
