# SmartFinance Spec-Driven Development (SDD) Guide

This guide details how SmartFinance applies **Spec-Driven Development (SDD)** using GitHub's [`spec-kit`](https://github.com/github/spec-kit) across both **Claude Code** and **Antigravity**.

---

## 1. What is Spec-Driven Development?

In traditional "vibe coding", developers or AI agents generate code directly from loose conversational prompts, leading to requirement drift, architectural violations, and missing edge cases.

SDD inverts this paradigm:
1. **The specification is the single source of truth.**
2. **Code is a downstream artifact generated strictly from verified specs.**
3. **The Project Constitution enforces architectural invariants before any code is generated.**

---

## 2. The Spec-Kit Directory Structure

Spec-Kit organizes features and architectural memory inside the repository:

```
SmartFinance/
├── .claude/
│   └── skills/                 # Spec-kit commands exposed directly to Claude Code
│       ├── speckit-specify/
│       ├── speckit-plan/
│       ├── speckit-tasks/
│       └── speckit-implement/
├── .specify/
│   ├── memory/
│   │   └── constitution.md     # Project Constitution (Hard architectural rules)
│   ├── templates/              # Markdown templates for specs, plans, and checklists
│   └── scripts/                # Utility scripts for artifact generation
└── specs/
    └── <feature-name>/
        ├── spec.md             # Functional requirements & user stories (What & Why)
        ├── plan.md             # Technical architecture & schemas (How)
        └── tasks.md            # Granular, numbered checklist of actionable steps
```

---

## 3. The 5-Step Development Lifecycle

Both **Claude Code** (`claude`) and **Antigravity** natively understand these commands:

### Step 1: `/speckit-specify <feature-name>`
- Focuses entirely on **functional requirements, user scenarios, and edge cases**.
- Generates `specs/<feature-name>/spec.md`.
- *Constraint:* Does **not** discuss implementation frameworks, syntax, or table structures yet.

### Step 2: `/speckit-clarify`
- Probes for ambiguity, missing edge cases, or platform limitations (e.g., Iranian bank Jalali dates, offline constraints).
- Updates `spec.md` with resolved answers.

### Design Readiness Gate (before implementation)
For every user-facing page or flow, complete the **Design Readiness** section in `spec.md` before creating or starting `[front]` implementation work:
- Create the standalone HTML mockup and PNG screenshot under `docs/design-system/screens/` using the Receipt design-system specifications.
- If the design system lacks a required pattern, create and obtain approval for the addition before using it in the screen.
- Obtain explicit approval from the human designer. Record the mockup file links, design-system elements, approver, date, and durable approval evidence in `spec.md` and `docs/design-system/SCREEN_CATALOG.md`.
- For user-visible backend or AI behavior, use the approved interaction design to align `[back]` and `[ai]` work. Purely internal work is exempt.

The full setup and collaboration protocol is in [`design-mockup-workflow.md`](design-mockup-workflow.md). Agents never approve designs on a human's behalf.

### Step 3: `/speckit-plan`
- Translates the spec into technical architecture matching the **Project Constitution**:
  - For Go Core: Maps domain models to Layered Clean Architecture (`domain`, `usecase`, `infrastructure`, `presentation`).
  - For AI: Verifies schema isolation and one-way gRPC contract.
  - Generates `specs/<feature-name>/plan.md`.

### Step 4: `/speckit-tasks`
- Deconstructs the plan into an ordered, numbered task checklist in `specs/<feature-name>/tasks.md`.
- Every task includes its public seam and test expectation (Red → Green loop).

### Step 5: `/speckit-implement`
- Commands the AI agent to execute tasks sequentially from `tasks.md`, updating checkmarks (`- [x]`) as each task and test passes.

---

## 4. Converting Tasks to GitHub Issues

Once `tasks.md` is generated, you can convert tasks into tracked GitHub Issues for sprint management:

### Method A: Built-in Skill (`/speckit-taskstoissues`)
Inside Claude Code or Antigravity, run:
```bash
/speckit-taskstoissues
```
This tool parses `specs/<feature>/tasks.md` and uses the GitHub CLI (`gh issue create`) to create issues linked back to the feature spec.

### Method B: Manual CLI Batch Creation
You can batch-create issues using the `gh` CLI directly:
```bash
gh issue create \
  --title "feat(core): implement OTPProvider interface [Task 1.1]" \
  --body "Defined in specs/auth-otp/tasks.md#T01. Implements Layered Clean Arch port." \
  --label "backend,sprint-1"
```

---

## 5. Issue Assignment: Auto-Assign vs. Human Assignment

Teams can choose between two models for assigning issues:

### Model 1: Auto-Assignment via Labels & GitHub Actions
Create `.github/workflows/auto-assign.yml`. When an issue is created with a domain label, GitHub automatically assigns the domain lead:

```yaml
name: Auto Assign Issues

on:
  issues:
    types: [opened, labeled]

jobs:
  assign:
    runs-on: ubuntu-latest
    steps:
      - name: Assign Backend issues to Go Lead
        if: contains(github.event.issue.labels.*.name, 'backend')
        uses: actions-ecosystem/action-add-assignees@v1
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          assignees: 'backend-lead-username'

      - name: Assign Mobile issues to Flutter Lead
        if: contains(github.event.issue.labels.*.name, 'mobile')
        uses: actions-ecosystem/action-add-assignees@v1
        with:
          github_token: ${{ secrets.GITHUB_TOKEN }}
          assignees: 'mobile-lead-username'
```

### Model 2: Human Self-Assignment (Pull Model)
1. Issues are created without an assignee and placed into the GitHub Projects **"Sprint Backlog"** column.
2. A developer picks up an issue and self-assigns before creating their branch:
   ```bash
   gh issue assign <issue-number> --me
   ```
3. The developer cuts a branch: `sprint1/feat/#<issue-number>-<short-description>`.

---

## 6. Coexistence: Using Claude Code and Antigravity Together

Because `spec-kit` uses standard Markdown and CLI scripts:
- **Zero Vendor Lock-in:** You can draft a specification and plan using **Claude Code**, and an engineer using **Antigravity** can open `specs/<feature>/tasks.md` and execute `/speckit-implement` (or vice-versa).
- **Constitution as Guardrail:** Both tools read [`.specify/memory/constitution.md`](../.specify/memory/constitution.md), ensuring that whichever agent generates code adheres strictly to Layered Clean Architecture and Privacy Invariants.
