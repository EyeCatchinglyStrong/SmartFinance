# Production & Staging Server Record (019 T001 / T004 / T005)

> Populated after `scripts/ops/provision.sh` and `scripts/ops/setup-edge-nginx.sh` run on the VPS.
> Never commit private keys, passwords, or real user PII.

## 1. Host Summary

| Field | Value |
|---|---|
| Provider / Region | _TBD (human input)_ |
| OS | Ubuntu 24.04 LTS |
| Public IP | _TBD_ |
| Domain | `api.<DOMAIN>`, `admin.<DOMAIN>`, `grafana.<DOMAIN>` |
| Timezone | `Asia/Tehran` |
| k3s Version | _TBD_ |
| Docker Version | _TBD_ |

## 2. Firewall Verification (`ufw status verbose`)

```text
# Paste output of `sudo ufw status verbose` here (only SSH, 80/tcp, 443/tcp open — INV-4).
```

## 3. External Port Scan (`nmap -Pn -sT <VPS_IP>`)

```text
# Paste output of external nmap scan confirming no DB/Redis/RabbitMQ/AI ports exposed.
```

## 4. TLS Certificates & SSL Labs Grade

| Host | Issuer | Expires | SSL Labs Grade |
|---|---|---|---|
| `api.<DOMAIN>` | Let's Encrypt | _TBD_ | _TBD (target A/A+)_ |
| `admin.<DOMAIN>` | Let's Encrypt | _TBD_ | _TBD_ |
| `grafana.<DOMAIN>` | Let's Encrypt | _TBD_ | _TBD_ |

## 5. Operator Access

- SSH as `deploy` user (key-only; root login and password auth disabled).
- CI deploys use the restricted forced-command key mapped to `/usr/local/bin/sf-deploy`.
