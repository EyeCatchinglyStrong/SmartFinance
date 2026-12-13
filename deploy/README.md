# SmartFinance Kubernetes Deployment Guide (019 T012, Rubric #36)

This directory contains the Helm chart (`deploy/helm/smartfinance`), Dockerfiles (`deploy/docker`), host edge nginx template (`deploy/edge-nginx`), and local/demo Compose stack (`deploy/compose`).

## 1. Install Order (Zero to Running Cluster)

1. **Provision host & k3s** (Traefik disabled):
   ```bash
   sudo SSH_PUBKEY=/path/to/key.pub scripts/ops/provision.sh
   ```
2. **Ingress (`ingress-nginx`)** on localhost NodePort behind host TLS nginx:
   ```bash
   helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
   helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
     --namespace ingress-nginx --create-namespace \
     --set controller.service.type=NodePort \
     --set controller.service.nodePorts.http=30080
   ```
3. **Observability (`kube-prometheus-stack` + Loki/Alloy)**:
   ```bash
   helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
     --namespace monitoring --create-namespace \
     -f deploy/observability/kube-prometheus-stack.values.yaml
   ```
4. **Secrets (SOPS + age)**:
   Decrypt `deploy/helm/secrets/<env>.enc.yaml` via `helm secrets` (or create `smartfinance-secrets` in the `smartfinance` namespace).
5. **Application & Data Stores (`smartfinance` chart)**:
   ```bash
   helm upgrade --install smartfinance deploy/helm/smartfinance \
     --namespace smartfinance --create-namespace \
     -f deploy/helm/smartfinance/values-staging.yaml \
     --set image.tag=v0.1.0 \
     --atomic --timeout 5m
   ```

## 2. Environment Values

| Environment | Values File | `core-api` Replicas | PDB `minAvailable` | Postgres PVC |
|---|---|---:|---:|---:|
| Staging | `deploy/helm/smartfinance/values-staging.yaml` | 2 | 1 | 20Gi |
| Production | `deploy/helm/smartfinance/values-production.yaml` | 3 | 2 | 50Gi |

> **Rule**: Never deploy `image.tag=latest`; the chart templates and `helm unittest` reject mutable tags.

## 3. Common `kubectl` Commands

```bash
# Watch rollout & pod health
kubectl -n smartfinance get pods,pdb,ingress,netpol

# Tail structured JSON logs
kubectl -n smartfinance logs -l app.kubernetes.io/component=core-api -f

# Check pre-upgrade migration job logs
kubectl -n smartfinance logs job/smartfinance-migrations-1 -c core-migrate
kubectl -n smartfinance logs job/smartfinance-migrations-1 -c ai-migrate

# Rollback to a previous Helm revision
helm -n smartfinance history smartfinance
helm -n smartfinance rollback smartfinance <REVISION> --wait
```
