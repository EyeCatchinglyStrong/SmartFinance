# Curated Claude Code Skills, Plugins & Subagents

A comprehensive directory of vetted **Skills**, **Plugins**, and **Subagents** for **Claude Code** (and Antigravity), tailored specifically for the **SmartFinance** architecture (Go Clean Architecture, Flutter/Android, Python AI Service, and Iranian banking privacy invariants).

---

## 1. Highlighted Utilities: Memory, Navigation, Output & Research

### 🧠 `claude-mem` (Persistent Cross-Session Memory)
- **Repository:** [`thedotmack/claude-mem`](https://github.com/thedotmack/claude-mem)
- **What it does:** Automatically captures project discoveries, architectural decisions, and bug fixes during terminal sessions, compresses them with semantic AI, and injects relevant context into future sessions.
- **Why use it on SmartFinance:** Prevents having to re-explain the local-first SQLite architecture or Layered Clean Architecture rules whenever you start a new Claude Code session.
- **Installation:**
  ```bash
  # Inside Claude Code session:
  /plugin marketplace add thedotmack/claude-mem
  /plugin install claude-mem
  
  # Or via npm/npx:
  npx claude-mem install
  ```

---

### 🕸️ `graphify` (Knowledge Graph & Structural Navigation)
- **Repository / CLI:** [`graphify`](https://github.com/graphify-ai/graphify) / PyPI: `graphifyy`
- **What it does:** Converts code, documentation, ADRs, and schemas into an interactive knowledge graph with Louvain community detection, god-node identification, and AST-level GraphRAG query tools.
- **Why use it on SmartFinance:** Maps cross-service relationships across Go (`services/core`), Flutter (`apps/mobile`), Python (`services/ai`), and ADRs without flooding the context window with massive file greps. Allows querying architecture pathways (`graphify query`, `graphify path`, `graphify explain`) and detects context drift (`graphify update .`).
- **Installation & Common Commands:**
  ```bash
  # Install via uv (recommended):
  uv tool install --upgrade graphifyy

  # Build initial project knowledge graph (generates graphify-out/graph.html and graph.json):
  graphify .

  # Incremental update when code or ADRs change (AST-only, zero LLM cost):
  graphify update .

  # Target queries:
  graphify query "How does mobile SMS ingestion link to core-api transactional outbox?"
  graphify path "SmsCaptureAdapter" "PostgresOutboxRelay"
  graphify explain "ClassifierServicer"
  ```

---

### 🪓 `caveman` (Caveman Mode / Token Saver)
- **Repository:** Julius Brussee / [`caveman`](https://github.com/juliusbrs/caveman)
- **Mantra:** *"Why use many token when few token do trick."*
- **What it does:** Injects a system directive that strips out pleasantries, polite filler words (*"Certainly! I would be glad to help..."*), and redundant conversational prose. The agent responds in concise, telegraphic technical shorthand with code diffs, file links, and key bullets.
- **Why use it on SmartFinance:** Saves 10%–25% of output token costs and speeds up response generation during long coding sprints. Independent benchmarks confirm zero degradation in code correctness.
- **Installation / Activation:**
  Can be activated as a prompt toggle in `CLAUDE.md` or as a plugin:
  ```markdown
  # In CLAUDE.md:
  Respond in concise technical shorthand. Omit conversational filler, pleasantries, and preamble. Prioritize diffs and actionable commands.
  ```

---

### 📉 `ponytail` (YAGNI Minimalist Dev & Live Session Task Board)
- **Repository:** [`DietrichGebert/ponytail`](https://github.com/DietrichGebert/ponytail)
- **Mantra:** *"He says nothing. He writes one line. It works."*
- **What it does:**
  - Enforces senior developer discipline: aggressively questions unnecessary work, prevents over-engineering, avoids adding unneeded dependencies, and ensures 98%+ of risky logic ships with tests while reducing output tokens and costs by 25%–45%.
  - Supports intensity modes: `lite`, `full` (default), and `ultra`.
  - **Live Status Band & Analytics Board:** Injects a live interactive status banner into Claude Code sessions tracking real-time cost, turns, agent elapsed time, code reuse %, and test pass/fail states.
  - **Local Task Board (`board.html`):** Compiles project session metrics into a self-contained, zero-network dark-mode dashboard featuring stacked multi-project cost/token area charts, honeycomb activity heatmaps, and turn-by-turn task histories.
- **Why use it on SmartFinance:** Keeps clean architecture vertical slices lean and minimal, prevents bloated abstractions in `internal/domain`, and provides visibility into session API token costs and dev time across backend, mobile, and AI services.
- **Installation & Common Commands:**
  ```bash
  # Inside Claude Code (run as two separate prompts):
  /plugin marketplace add DietrichGebert/ponytail
  /plugin install ponytail@ponytail

  # Import historical Claude Code sessions into the board:
  /ponytail band import

  # Toggle intensity levels:
  /ponytail [lite | full | ultra | off]

  # Targeted code reviews and debt harvesting:
  /ponytail-review
  /ponytail-audit
  /ponytail-debt
  ```
  *(To view the task board dashboard: click the **`[Board]`** button in the Claude Code prompt band, or open `~/.config/ponytail/band/board.html` in your browser).*

---

### ⚡ `i-have-adhd` (ADHD-Friendly & Action-First Output Engineering)
- **Repository:** [`ayghri/i-have-adhd`](https://github.com/ayghri/i-have-adhd)
- **Mantra:** *"Action first. Steps numbered. No 'Hope this helps!'"*
- **What it does:** Re-engineers how the AI agent responds by eliminating conversational filler, pleasantries, preamble, and vague recaps:
  1. Leads directly with the next concrete action.
  2. Numbers multi-step execution tasks sequentially.
  3. Ends with exactly one clear, actionable next step.
  4. Suppresses conversational tangents and unsolicited background essays.
  5. Caps lists to a strict maximum of 5 items.
  6. Reports errors matter-of-factly with immediate recovery steps.
- **Why use it on SmartFinance:** Accelerates paired engineering sprints during complex backend/mobile debugging by eliminating cognitive overload and keeping replies strictly tactical and execution-focused.
- **Installation:**
  ```bash
  # Inside Claude Code (run as two separate prompts):
  /plugin marketplace add ayghri/i-have-adhd
  /plugin install i-have-adhd@i-have-adhd

  # Or via skills CLI:
  npx skills add ayghri/i-have-adhd
  ```

---

### 👁️ `Agent-Reach` (Universal Live Web & Platform Research Gateway)
- **Repository:** [`Panniantong/Agent-Reach`](https://github.com/Panniantong/Agent-Reach)
- **Mantra:** *"Give your AI agent one-click access to the entire internet."*
- **What it does:** Provides reliable, health-checked access paths for AI agents to scrape, search, and extract live data across the web and platform ecosystems:
  - Web scraping & page reading (Jina Reader, zero API key required).
  - Semantic AI web search via Exa (`mcporter`).
  - Native CLI adapters for developer platforms and social research (GitHub CLI, Twitter/X, Reddit, LinkedIn, YouTube subtitles via `yt-dlp`, RSS).
  - Environment health checks and diagnostics via `agent-reach doctor`.
- **Why use it on SmartFinance:** Accelerates researching third-party Iranian banking APIs, exploring upstream dependency issues (e.g., Flutter Android native bridge, Go 1.22+ clean architecture packages), or fetching live blockchain explorer docs without manual copy-pasting.
- **Installation & Common Commands:**
  ```bash
  # Install CLI package:
  pip install https://github.com/Panniantong/agent-reach/archive/main.zip
  agent-reach install --env=auto

  # Check active tools and health status:
  agent-reach doctor
  ```

---

## 2. Recommended Skills by Technology Stack

Skills are modular playbooks defined in `SKILL.md` format that only load into the LLM context when relevant files are touched.

### A. Go 1.22+ & Clean Architecture (`services/core/`)
| Skill | Source | Purpose |
| :--- | :--- | :--- |
| **`golang-pro`** | `jeffallan/claude-skills` | Enforces modern Go 1.22+ idioms, value vs pointer receivers, explicit error wrapping (`%w`), and stops framework leakage into `internal/domain`. |
| **`golang-testing`** | `skills.sh` | Enforces table-driven tests (`tt := []struct{...}`), `-race` detector, and public seam testing. |
| **`golang-security`** | `skillsdirectory` | Scans for SQL injection, insecure crypto, and verifies PII (card numbers, IBANs) is never logged in `slog`/`zap` outputs. |

**Installation:**
```bash
npx skills add jeffallan/claude-skills --skill golang-pro
npx skills add vercel-labs/agent-skills --skill tdd
```

---

### B. Mobile: Flutter & Dart (`apps/mobile/`)
| Skill | Source | Purpose |
| :--- | :--- | :--- |
| **`flutter/skills`** | `flutter.dev` | Official Flutter instructions: Material 3, Slivers, smooth 60fps list virtualization, and state lifecycle. |
| **`dart-lang/skills`** | `dart.dev` | Modern Dart 3.x patterns: records, pattern matching, sealed classes, and null safety. |
| **`better-layout`** | `agent-skills` | RTL layout rhythm, logical margins (`paddingStart`/`paddingEnd`), and Vazirmatn Persian typography. |

**Installation:**
```bash
npx skills add flutter/skills --skill '*'
```

---

### C. Python 3.12 AI Service (`services/ai/`)
| Skill | Source | Purpose |
| :--- | :--- | :--- |
| **`python-grpc-best-practices`** | Community | Safe `grpcio` channel management, unary deadlines, and interceptor patterns. |
| **`scikit-learn-evals`** | Community | Calibration metrics (Brier score, ECE, isotonic regression) for the CI evaluation suite. |


