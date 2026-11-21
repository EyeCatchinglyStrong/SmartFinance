# Quickstart & Validation: Performance (020)

```bash
make dev-up PROFILE=perf          # reference environment overlay
make perf-seed                    # synthetic devices, users, replica, spaces
make perf-baseline                # k6 10/50/100/200 VUs → docs/performance/results/<sha>/
make perf-compare A=perf-baseline B=HEAD   # charts + tables for the report
cd services/core && go test -bench=. -benchmem ./... | tee /tmp/bench.txt && benchstat old.txt new.txt
```
1. Check `/metrics` on core-api internal port; route labels are templates.
2. Baseline committed and tagged `perf-baseline` before optimization PRs.
3. After optimizations, `report.md` shows before/after per endpoint and NFR status.

## Measured
(SC-001 … SC-004 summarized here from `docs/performance/report.md`)
