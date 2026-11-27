#!/usr/bin/env bash
# Host nginx + Let's Encrypt in front of the compose edge (127.0.0.1:EDGE_PORT). Run as root. Idempotent.
# Env: API_HOST (required), ACME_EMAIL (required), EDGE_PORT=8080, DRY_RUN=1
set -euo pipefail

API_HOST="${API_HOST:-}"; ACME_EMAIL="${ACME_EMAIL:-}"
EDGE_PORT="${EDGE_PORT:-8080}"; DRY_RUN="${DRY_RUN:-0}"
TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/deploy/edge-nginx/smartfinance.conf.template"
CONF=/etc/nginx/conf.d/smartfinance.conf

die() { echo "[edge-nginx] ERROR: $*" >&2; exit 1; }
log() { echo "[edge-nginx] $*"; }
run() { if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }

[ "$(id -u)" -eq 0 ] || die "must run as root"
[ -n "$API_HOST" ] || die "API_HOST is required"
[ -n "$ACME_EMAIL" ] || die "ACME_EMAIL is required"
[[ "$API_HOST" =~ ^[A-Za-z0-9.-]+$ ]] || die "API_HOST looks invalid"
[[ "$EDGE_PORT" =~ ^[0-9]+$ ]] || die "EDGE_PORT must be numeric"
[ -f "$TEMPLATE" ] || die "template not found: $TEMPLATE"

reload() { run nginx -t; run systemctl reload-or-restart nginx; }
install_conf() {  # stdin -> $CONF
  if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] write $CONF"; cat >/dev/null; else cat >"$CONF"; fi
}

http_only() {
  install_conf <<EOS
server {
    listen 80;
    listen [::]:80;
    server_name ${API_HOST};
    server_tokens off;
    location /.well-known/acme-challenge/ { root /var/www/certbot; }
    location / {
        proxy_pass http://127.0.0.1:${EDGE_PORT};
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 60s;
        client_max_body_size 1m;
    }
}
EOS
}

run mkdir -p /var/www/certbot
run rm -f /etc/nginx/sites-enabled/default
log "step 1: HTTP-only config"; http_only; reload

log "step 2: certificate"
if ! run certbot certonly --webroot -w /var/www/certbot -d "$API_HOST" -m "$ACME_EMAIL" \
     --agree-tos --non-interactive --keep-until-expiring; then
  die "certbot failed; HTTP-only config left in place. Usual cause: DNS for $API_HOST does not point to this server yet (or port 80 blocked)."
fi

log "step 3: TLS config"
if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] render template -> $CONF"
else API_HOST="$API_HOST" EDGE_PORT="$EDGE_PORT" envsubst '${API_HOST} ${EDGE_PORT}' <"$TEMPLATE" >"$CONF"; fi
reload

log "step 4: renewal"
run systemctl enable --now certbot.timer
if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] write reload-nginx.sh hook"; else
  install -D -m 755 /dev/stdin /etc/letsencrypt/renewal-hooks/deploy/reload-nginx.sh <<'EOS'
#!/bin/sh
systemctl reload nginx
EOS
  certbot renew --dry-run
fi
log "done: https://$API_HOST"
