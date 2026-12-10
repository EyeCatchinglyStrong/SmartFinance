# CLAUDE.md

Claude Code entry point for SmartFinance. The shared rulebook for all agents is
`AGENTS.md`, imported below. This file adds only Claude-specific notes. If the two
disagree, `AGENTS.md` and `.specify/memory/constitution.md` win.

@AGENTS.md

---

## Repo state right now

- **Docs and design only.** `services/`, `apps/`, and `proto/` don't exist yet. The
  tree in `AGENTS.md` is the target layout, not what's on disk. Don't invent build or
  test commands for code that isn't there. Check with `ls` first.
- **No `specs/` yet.** Features start with `/speckit-specify`. Feature numbering is
  sequential (`.specify/init-options.json`).
- What exists: `docs/` (architecture, 14 ADRs, scope, rubric, guidelines), the Receipt
  design system and screen mockups in `docs/design-system/`, spec-kit scaffolding in
  `.specify/` and `.claude/skills/speckit-*`, and `.learnings/`.

## Read before you act

| Task | Read first |
|---|---|
| Any feature or spec work | `docs/features-and-scope.md`, `.specify/memory/constitution.md` |
| Architecture decision | `docs/architecture/architecture.md`, `docs/architecture/adr/` (add an ADR from `template.md` for new decisions) |
| Go backend | `docs/architecture/backend-architecture.md` |
| Any user-facing screen | `docs/guidelines/design-mockup-workflow.md`, `docs/design-system/DESIGN.md`, `SCREEN_CATALOG.md` |
| Branches, commits, PRs | `docs/guidelines/git-workflow.md` |
| Spec-kit questions | `docs/guidelines/spec-kit-guide.md` |
| Grading impact | `docs/grading-rubric.md` |

## Hard stops (ask the human, don't proceed)

1. **Design approval.** Only the human designer can approve a mockup. Never write
   `APPROVED` in `SCREEN_CATALOG.md` or a `spec.md` unless the user said "approved" for
   that screen in this conversation. No `[front]` work (or user-visible `[back]`/`[ai]`
   work) until approval is recorded.
2. **No production code without spec + tasks.** If `specs/<feature>/tasks.md` is missing,
   run the spec-kit steps first.
3. **Contracts before tasks.** When a feature crosses client/server or service
   boundaries, `openapi.yaml` / `proto/` must be written during `/speckit-plan`.
4. **Real financial data.** Never put real SMS bodies, card numbers, IBANs, names, or
   balances in code, fixtures, mockups, prompts, or commits. Use synthetic data.

## Rules Claude tends to break here

- **Money:** `int64` Rials plus an ISO 4217 code. No `float`/`double`/`float64`
  anywhere near currency, including tests, DTOs, and mockup JS.
- **Task tags:** exactly one of `[front]` `[back]` `[devops]` `[ai]` `[design]` per task.
  Split cross-domain work.
- **Branch names:** `sprint<N>/<type>/<short-description>`, always cut from fresh `main`
  (not `<type>/sprint<N>/...`, which was a past mistake, see `.learnings/LEARNINGS.md`).
- **Commits:** Conventional Commits with scope `core|ai|app|proto|spec|docs|ci`. The body
  explains why. Write commit messages in plain English, never caveman style.
- **Mockups:** offline only. Use `../fonts/fonts.css` and inline SVG (`_v2.js`), no CDN fonts or
  icons, RTL `lang="fa"`, and Calm money v2 tokens (`_v2.css` per ADR-0016; Receipt v1 0px
  tokens preserved in v1 files) with no page-local colors.
  Persian copy should be natural, with no `INV-*` or developer jargon on screen.
- **AI service:** reached only through `core-api` over gRPC. Never design a mobile→AI path.

## Commands

```bash
# Render a mockup to PNG (420px mobile viewport)
google-chrome-stable --headless=new --disable-gpu --no-sandbox --window-size=420,1350 \
  --screenshot=docs/design-system/screens/<id>_<name>.png \
  docs/design-system/screens/<id>_<name>.html

# Spec-kit helpers (the skills normally call these for you)
.specify/scripts/bash/check-prerequisites.sh
.specify/scripts/bash/create-new-feature.sh

# Contract checks (INV-10), once contracts exist
buf breaking proto --against '.git#branch=main'
oasdiff breaking <main-openapi.yaml> services/core/api/openapi.yaml
```

Tooling on this machine: `go`, `uv`, `python3.12`, `gh`, `playwright-cli`, `semgrep`,
`buf`, and `oasdiff` (the last two live in `$(go env GOPATH)/bin`). CodeQL and the Chrome
DevTools MCP server are **not** installed, so the `codeql` and
`browser-testing-with-devtools` skills will fail until they're set up.

## Skill routing (quick map)

- Spec work: `speckit-specify` → `speckit-clarify` → `speckit-plan` → `speckit-tasks`
  (`speckit-analyze` checks consistency). Stop before `speckit-implement` unless asked.
- Implementing: `tdd` / `test-driven-development`, with `go-clean-arch` (Go) or
  `modern-python` (AI). Use `property-based-testing` for parsers, scrubbers, and Money.
- Before claiming done: `verification-before-completion`. Before a PR:
  `code-review-and-quality`, `finishing-a-development-branch`.
- Security: `security-audit`, `sharp-edges`, `semgrep`, `/insecure-defaults:audit`, then
  `fp-check` before reporting anything.
- Bugs: `systematic-debugging`. Start with a failing test that reproduces the bug.

## Housekeeping

- Log command failures to `.learnings/ERRORS.md` and user corrections to
  `.learnings/LEARNINGS.md`, using the existing entry format (`LRN-YYYYMMDD-NNN`).
- `.agents/mcp_config.json` is gitignored and may contain auth tokens. Never commit or
  print it.
- Commit or push only when asked.
