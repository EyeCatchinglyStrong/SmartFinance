# Planning sync scripts

Keep the spec-kit task lists (`specs/0NN-*/tasks.md`) mirrored on GitHub and Jira. Both scripts are **idempotent**: they create what's missing, update what changed, and remove duplicates left by dropped network requests. Re-run them after editing any `tasks.md` or `docs/planning/sprint1-assignments.csv`.

| Script | Target | Needs |
|---|---|---|
| `github_issues_sync.py` | One GitHub issue per task (`[NNN] T###: …`), labels (domain, `feature:NNN-name`, `type:task`, `priority:P#`, `blocked:design`), one milestone per feature | `gh auth login` with access to the repo |
| `jira_sync.py` | One Epic per feature, one Task per task with labels, priority, story points, assignee (from the assignments CSV), link to the GitHub issue | `JIRA_EMAIL` + an API token file |

```bash
# GitHub
python3 scripts/planning/github_issues_sync.py . --dry-run   # preview
python3 scripts/planning/github_issues_sync.py .

# Jira (token from id.atlassian.com → Security → API tokens)
mkdir -p ~/.config/smartfinance && chmod 700 ~/.config/smartfinance
# save the token into ~/.config/smartfinance/jira-token (chmod 600) — never commit it, never paste it in chat
export JIRA_EMAIL=you@example.com
python3 scripts/planning/jira_sync.py discover          # read-only: types, fields, users, sprints
python3 scripts/planning/jira_sync.py sync --dry-run
python3 scripts/planning/jira_sync.py sync              # create missing
python3 scripts/planning/jira_sync.py sync --update     # also push changed text/labels/assignees to existing tasks
```

Limit a run to some features and point links at another branch (both scripts):

```bash
# Sprint 3–5 features only, linking to specs on main; Jira tasks land in the backlog (no --sprint)
SPECKIT_FEATURES=012-021 SPECS_BRANCH=main python3 scripts/planning/github_issues_sync.py .
SPECKIT_FEATURES=012-021 SPECS_BRANCH=main python3 scripts/planning/jira_sync.py sync
```

Notes:
- Sizes and owners come from `docs/planning/sprint1-assignments.csv`, then `docs/planning/next-tasks.csv` (012–021, owners empty → unassigned).
- Assignees are matched by surname (tolerates spellings like Rastegar/Rastgar). People without a Jira account are left unassigned; invite them, then run `sync --update`.
- Story points come from the task size in the assignments CSV: S 1, M 2, M+/L 3, L+ 5, design 1, data 3.
- The Jira key mapping is cached in `~/.config/smartfinance/jira-map.json`, but the script rebuilds it from Jira (JQL on the `speckit` label) on every run, so the cache can be deleted safely.
