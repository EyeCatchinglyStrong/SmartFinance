# OWASP ZAP scans

SmartFinance scans its own running stack with [OWASP ZAP](https://www.zaproxy.org/) so web and API weaknesses show up before a release (FR-057, grading rubric #41). This page explains what is scanned, how to read a report, and the rule for keeping the evidence in the repository.

## What is scanned

The nightly workflow `.github/workflows/nightly.yml` (002 T047) starts the local Compose stack with `make stack-up` and runs two scans against the edge proxy:

| Scan | Target | What it covers |
|---|---|---|
| API scan | `http://localhost:8080/api/docs/openapi.yaml` | Every path in the sealed `openapi.yaml`, including `/api/healthz` |
| Baseline scan | `http://localhost:8080/` | Passive checks on the edge: headers, cookies, information leaks, `/api/docs` |

Both scans read their rule overrides from `.zap/rules.tsv`. Neither opens GitHub issues on its own.

## Reading a report

Each run uploads an HTML report and a Markdown report as workflow artifacts. Open the HTML one first, then the Markdown one for text you can paste into a PR.

Every finding is an alert with a risk level:

| Risk | What to do |
|---|---|
| High | Fix it, or justify it in writing (see below). A High finding with no fix and no justification blocks the sprint evidence. |
| Medium | Triage within the sprint. Fix it, or record why it does not apply. |
| Low | Fix when convenient. |
| Informational | Read it once. No action is required. |

For each alert the report gives the affected URL, the evidence ZAP saw, and a solution hint. Check that the URL is part of the stack you intended to scan before you trust the finding.

## The per-sprint commit rule

At least once per sprint, commit a dated copy of the latest report:

1. Download the Markdown report from the most recent successful nightly run.
2. Save it as `docs/security/zap/YYYY-MM-DD.md` (the date of the run).
3. Check it for real financial data before committing. The stack uses synthetic data only, so a report should contain none. If a finding quotes something that looks real, stop and tell the team.
4. Fix every High finding, or justify it. Write the justification in the report file (what it is, why it is acceptable, who agreed) and, once `docs/security/dependency-review.md` exists, in its review log as well.

This committed history is the evidence for rubric #41.

## Handling false positives

A false positive is an alert that is wrong for this system, for example a header ZAP expects that the edge intentionally does not send on a static page. To silence one:

1. Confirm it is a false positive by reproducing the request and reading the response.
2. Add one line to `.zap/rules.tsv`: the ZAP rule id, `IGNORE`, and the reason, separated by tabs.
3. Explain the reason in the PR description and ask for review. Do not add a rule only to make a run green.

```text
10020<TAB>IGNORE<TAB>Static placeholder page; framing is blocked by the CSP frame-ancestors directive
```

(The line above is an example of the format, not a real rule. Use a real TAB between the columns.)

Do not use `IGNORE` for a real finding. If the risk is accepted, use `INFO` or `WARN` and keep the justification in the committed report instead.

## Running a scan by hand

Start the stack, then run the same two scans with the ZAP Docker images, passing `-c .zap/rules.tsv`. The exact commands live in `nightly.yml` once T047 lands. Use only the local stack as a target, never a shared or production host.
