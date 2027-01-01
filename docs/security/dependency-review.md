# Dependency and security scan review

How SmartFinance finds known vulnerabilities in its dependencies and code, what we do about
each finding, and how to accept a finding on purpose. Written for task 002 T015 (FR-058,
grading rubric #43). The tool list follows `specs/002-ci-cd-local-env/research.md` R11.

## 1. Scanners and triggers

| Scan | Tool | Runs on | Fails the build on | Status |
|---|---|---|---|---|
| Secrets | `gitleaks` with `--redact` | every PR and push | any finding | planned, job `security` (002 T026) |
| Go dependencies | `govulncheck ./...` in `services/core` | core changes and nightly | any vulnerability the code actually calls (govulncheck reports reachable ones only) | planned (002 T026, nightly T047) |
| Python dependencies | `scripts/ci/dep-scan-python.sh` (`uv export` into `pip-audit`) | AI service changes and nightly | any vulnerable pinned package that has a fix version | script merged; CI wiring planned |
| Dart dependencies | `osv-scanner` on `apps/mobile/pubspec.lock` | mobile changes and nightly | HIGH or CRITICAL with a fix | planned |
| Static analysis | `semgrep` with `p/golang`, `p/python`, `p/secrets` | code changes | ERROR severity | planned (002 T026) |
| Container images | Trivy | image publish | CRITICAL with a fix | planned |
| Workflows | `actionlint` and `zizmor --min-severity medium` | `.github/**` changes and every PR | any finding | planned (002 T028) |
| Dependency updates | Dependabot, weekly | Saturday, Asia/Tehran | opens grouped PRs, never fails a build | active (`.github/dependabot.yml`) |

"Planned" means the policy applies from the day the job lands. Until then, run the tool by hand
before a release and log anything you accept in section 5.

## 2. Severity policy

| Severity | What we do |
|---|---|
| CRITICAL, with a fix | Block the merge. Fix or upgrade in the same PR. |
| HIGH, with a fix | Block the merge. Fix within 3 working days; if the fix needs a larger change, suppress for at most 14 days and open an issue. |
| HIGH or CRITICAL, no fix yet | Do not block. Log it, check whether the vulnerable code path is reachable, and add a mitigation if it is. Review again every week. |
| MEDIUM | Fix in the next regular dependency update, or within 30 days. |
| LOW | Fix when convenient, or leave to Dependabot. |
| Secret found by gitleaks | Always blocks. Treat the secret as leaked: rotate it first, then remove it from the code. Rewriting history alone is not enough. |

`pip-audit` reports no severity, so the Python scan fails on every finding that has a fix.
That is stricter than the table and is on purpose.

## 3. Triage steps

1. **Read the finding.** Note the advisory ID (GHSA, CVE, PYSEC, GO-), the package, the version
   in use and the fixed version.
2. **Check reachability.** For Go, `govulncheck` already says whether our code calls the
   function. For other ecosystems, search for the vulnerable API in our code.
3. **Fix first.** Upgrade to the fixed version (`go get`, `uv lock --upgrade-package`,
   `flutter pub upgrade`). Run the tests. A merged Dependabot PR counts.
4. **If no fix exists or the upgrade is risky,** suppress the finding for a limited time
   (section 4) and open an issue that links the advisory.
5. **Record it** in the table in section 5, whether you fixed it or suppressed it.
6. **Never suppress a secret finding.** Rotate it.

## 4. Suppressing a finding

A suppression always has an **owner** (a person, not a team) and an **expiry date** at most
90 days away. Expired suppressions are removed in the next review.

| Tool | Where | Format |
|---|---|---|
| Trivy | `.trivyignore` at the repo root | `CVE-2025-0000 exp:2027-01-31` with a comment line above it naming the owner and the reason |
| osv-scanner | `osv-scanner.toml` at the repo root | `[[IgnoredVulns]]`, `id = "GHSA-xxxx-xxxx-xxxx"`, `ignoreUntil = 2027-01-31`, `reason = "owner: <name>, <why>"` |
| pip-audit | `PIP_AUDIT_IGNORE` in `scripts/ci/dep-scan-python.sh`'s environment (space-separated IDs) | one ID per entry, with a comment next to it in the workflow file: `# owner: <name>, expires 2027-01-31` |
| govulncheck | none | govulncheck has no suppression list. Fix the finding, or write down why the code is not affected in section 5. |
| gitleaks | never | Rotate the secret. An allowlist entry for a false positive needs a review comment from a second person. |

Example `.trivyignore` entry:

```
# owner: <name>. No fixed image yet; the library is not loaded at runtime. Review by 2027-01-31.
CVE-2025-0000 exp:2027-01-31
```

## 5. Reviewed findings

One row per finding that was reviewed, fixed or suppressed. Newest first.

| Date | Scanner | Advisory | Package and version | Decision | Owner | Expires | Link |
|---|---|---|---|---|---|---|---|
| 2027-01-02 | semgrep 1.186, `p/security-audit` | `dynamic-urllib-use-detected` | `services/ai/scripts/e2e_smoke.py` | False positive, kept: both URLs it is called with are constants in the same file, on 127.0.0.1 | Roham Izadidoost | | 001/T095 |

`p/python` and `p/secrets` found nothing in `services/ai` on that day (295 files). semgrep skips
`tests/` unless `.semgrepignore` says otherwise, so the tests were scanned separately.
