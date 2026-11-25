# Autonomous Agent Runbook (Antigravity Remote Agents)

This runbook is the binding operational guide for autonomous AI coding agents (such as Google Antigravity Remote Agents) running headless in cloud VMs on the **SmartFinance** codebase.

---

## 1. Operating Model

Antigravity Remote Agents execute tasks autonomously on Google's cloud servers while your computer is disconnected. The agent runs in an asynchronous loop driven by GitHub labels and reports questions to a centralized inbox.

### Core Working Rules:
1. **Never idle or block waiting for a human**: If blocked, question arose, or approval is required, escalate to the Agent Inbox (#474), mark the issue `agent:needs-human`, and move on to the next `agent:ready` issue immediately.
2. **Never merge PRs**: The agent opens PRs with `Closes #N`, updates tasks, and flags them `agent:in-review`. A human engineer (@myavarih) performs code review and merges.
3. **Strict branch isolation**: One branch per issue, cut clean from `main`.

---

## 2. Issue Selection Loop

At the beginning of each cycle, the agent selects the next task:

```bash
# List available ready issues assigned to you
gh issue list --repo EyeCatchinglyStrong/SmartFinance --assignee myavarih --label "agent:ready"
```

### Selection Criteria:
1. **Only yours**: Must be assigned to `myavarih`.
2. **Only ready**: Must have the `agent:ready` label (all dependencies met).
3. **Follow wave order**:
   - **Wave 1 (Current)**:
     - 001 Foundations / Money Kernel: `001/T005`, `001/T021`, `001/T022`, `001/T023`, `001/T024`, `001/T025`, `001/T027`, `001/T028`.
     - Start-Anytime Data/Doc tasks: `003/T005`, `003/T006`, `003/T007`, `010/T002`, `010/T003`.
   - **Wave 2**: 003 Data Model server tables, 004 UI Kit (after 001 skeleton is merged).
   - **Wave 3**: 005 Onboarding/Auth, 006 SMS Ingestion, 010 Crypto Proxy.
   - **Wave 4**: 007 Classification Cascade.
   - **Wave 5**: 008 Ledger, 009 Accounts, 011 Dashboard.
4. **State Transition**: Immediately transition the selected issue:
   ```bash
   gh issue edit <ISSUE_NUM> --remove-label "agent:ready" --add-label "agent:in-progress"
   ```

---

## 3. Branching Strategy

Each issue is implemented in a dedicated branch branched from the latest `main`:

```bash
# Sync local main with upstream
git checkout main
git pull --rebase origin main

# Cut feature branch
git checkout -b sprint1/<type>/<short-desc>
# Example: git checkout -b sprint1/feat/money-kernel
```

### Types:
- `feat`: Implementation of new feature or kernel logic.
- `test`: Test vectors, property tests, or test harness.
- `docs`: Documentation, diagrams, or architectural specs.
- `chore`: Tooling, scripts, or configuration.

---

## 4. Execution Workflow (TDD & Quality)

1. **Locate Specifications**:
   - Open the corresponding feature directory under `specs/0NN-<feature>/`.
   - Read `tasks.md`, `spec.md`, and `plan.md` to understand context and acceptance criteria.
2. **Test-Driven Development (TDD)**:
   - Write tests first: table-driven unit tests, property tests (`pgregory.net/rapid`), or golden vectors.
   - Execute tests to verify failure (Red).
   - Implement minimal, robust code to satisfy tests (Green).
   - Refactor for cleanliness and architecture compliance.
3. **Verification**:
   - Run verification checks:
     ```bash
     # Go core:
     cd services/core && go test -v -race ./... && golangci-lint run
     # Python AI:
     cd services/ai && uv run pytest && uv run ruff check .
     # Flutter app:
     cd apps/mobile && flutter test && flutter analyze
     ```
4. **Tick Task**:
   - In `specs/0NN-<feature>/tasks.md`, check off the completed task item:
     `- [x] T0XX: ...`

---

## 5. Opening Pull Requests

When code and tests are verified green:

1. **Commit using Conventional Commits**:
   ```bash
   git add .
   git commit -m "feat(core): implement money kernel Add, Sub, MulInt and currency validation

   Implements immutable Money value object with int64 minor units (Rials)
   and ISO 4217 currency checks per INV-7.

   Closes #<ISSUE_NUM>"
   ```

2. **Push & Open PR**:
   ```bash
   git push -u origin sprint1/<type>/<short-desc>
   gh pr create \
     --title "<type>(<scope>): <summary> (#<ISSUE_NUM>)" \
     --body "## Summary\nCloses #<ISSUE_NUM>\nJira: <JIRA_KEY_IF_APPLICABLE>\n\n- [x] Unit & property tests passing\n- [x] Invariants verified (INV-1..10)\n- [x] tasks.md updated"
   ```

3. **Update Issue Label**:
   ```bash
   gh issue edit <ISSUE_NUM> --remove-label "agent:in-progress" --add-label "agent:in-review"
   ```

4. **Do Not Merge**: Leave the PR open for human review. Proceed to the next issue.

---

## 6. The Hard Stops & Escalation Protocol

The agent MUST STOP and escalate immediately when encountering any of the following:

| Hard Stop | Rule | Action |
|---|---|---|
| **Design Approvals** | Under the Constitution, only @myavarih may approve UI mockups with `APPROVED`. | Post mockup link to Agent Inbox (#474), mark issue `agent:needs-human`, move on. |
| **Real Financial Data / PII** | Invariant INV-1 & INV-2 strictly forbid real bank credentials, card numbers, or real SMS strings. | Use synthetic vectors with valid Luhn checksums. Never use real user data. |
| **Secrets & Keys** | Never commit API tokens, passwords, private keys, or seed phrases (INV-8). | Use environment variables or mock configs. |
| **Contract Changes** | REST (`openapi.yaml`), Protobuf (`proto/`), and database schemas are sealed contracts. | If a contract change seems needed, flag in Agent Inbox (#474) with options. |
| **Unsupported Cloud VM Environments** | Android emulator tests (Patrol) or host-level Docker daemon features may not run in the cloud VM. | Flag in Agent Inbox (#474) instead of faking test results. |

### Escalation Format (Post to Issue #474):
```markdown
### Blocked Issue: #<Issue Number> — <Short Title>
- **Context**: <Brief summary of task being worked on>
- **Blocker / Ambiguity**: <Exact question or decision needed>
- **Options Considered**:
  1. Option A: <Description>
  2. Option B: <Description>
- **Recommended Default**: <Option X> (Rationale: <Why>)
- **Action Taken**: Tagged issue with `agent:needs-human`. Switched to next `agent:ready` issue.
```

---

## 7. 5-Point Self-Check on Every PR

Before opening any PR, the agent must verify all 5 criteria:

- [ ] **1. Scope**: Touches only files relevant to the issue. Zero incidental or unrelated edits.
- [ ] **2. Tests**: Comprehensive tests added (table-driven, boundary cases). Linter and tests pass 100% green.
- [ ] **3. Invariants**: Full compliance with Constitution & INV-1..10 (int64 minor units in Rials, no floating-point currency, no direct AI ingress, no PII leak).
- [ ] **4. Traceability**: PR description contains `Closes #N`, ticks `- [x]` in `specs/0NN-*/tasks.md`.
- [ ] **5. Clean Git History**: Conventional commit message with explanation of "Why", rebased on latest `main`.
