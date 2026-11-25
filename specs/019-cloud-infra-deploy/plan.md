# Implementation Plan: Cloud Infrastructure, Deployment & Observability

**Branch**: `019-cloud-infra-deploy` (`sprint5/chore/*`, from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

Idempotent provisioning script for an Ubuntu 24.04 VPS (hardening, UFW, Docker, Git, k3s), host Nginx + certbot TLS edge, a Helm chart for all workloads and data stores with NetworkPolicies and a migrations hook, SOPS/age secrets, a GitHub Actions deploy pipeline (staging auto, production with approval, `--atomic` rollback, manual rollback), kube-prometheus-stack with provisioned dashboards and alerts, Loki + Grafana Alloy, and cron-driven encrypted Postgres backups with a restore drill. Decisions in [research.md](research.md).

## Technical Context

Bash, Ubuntu 24.04, k3s (stable channel, Traefik disabled), ingress-nginx, Helm 3, helm-secrets + SOPS + age, kube-prometheus-stack, Loki, Grafana Alloy, certbot, age, GitHub Actions · Testing: `shellcheck`, `bats` for scripts, `helm lint` + `kubeconform` + `helm unittest`, kind-based chart smoke in CI, `promtool check rules` + rule unit tests, staging smoke tests, restore drill · Constraints: INV-4 (no AI ingress), INV-5 (DB roles), no secrets in git.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[devops]` tasks plus one `[front]` (flavors) and `[back]` (Secure cookies, metrics wiring check) |
| Art. II §2 | PASS | No API contract change |
| Art. VII | N/A | No user-facing UI |
| INV-4/5 | PASS | NetworkPolicies deny ingress→ai; separate DB roles per service |

## Project Structure

```text
scripts/ops/{provision.sh,harden-ssh.sh,setup-ufw.sh,install-k3s.sh,setup-edge-nginx.sh,backup-postgres.sh,restore-postgres.sh,backup-keys.sh}
scripts/ops/tests/*.bats
deploy/inventory/production.env.example
deploy/edge-nginx/{smartfinance.conf,snippets/tls.conf}
deploy/helm/smartfinance/{Chart.yaml,values.yaml,values-staging.yaml,values-production.yaml,templates/**,tests/**}
deploy/helm/secrets/{staging,production}.enc.yaml  (.sops.yaml at repo root)
deploy/observability/{kube-prometheus-stack.values.yaml,loki.values.yaml,alloy.values.yaml,rules/*.yaml,dashboards/*.json}
.github/workflows/{deploy.yml,rollback.yml,chart-ci.yml}
docs/ops/{server.md,runbook.md,backups.md,observability.md}
deploy/README.md
apps/mobile/lib/core/config/flavors.dart
```

## Complexity Tracking

| Item | Why needed | Simpler option rejected because |
|---|---|---|
| Host Nginx in front of k3s ingress | Rubric #23 wants certbot + crontab; keeps cluster ports private | cert-manager in-cluster doesn't satisfy the certbot/crontab criterion literally |
| k3s + Compose both installed | #5 requires Docker/Compose; #36 requires K8s | Choosing one loses points |
