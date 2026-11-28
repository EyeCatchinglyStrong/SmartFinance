#!/usr/bin/env bash
# Provision a fresh Ubuntu 24.04 VPS for SmartFinance. Run as root. Idempotent.
# Env: SSH_PUBKEY (required: key string or file path), DEPLOY_USER=deploy, SSH_PORT=22,
#      REMOTE_DIR=/opt/smartfinance, DRY_RUN=1 (print only),
#      SKIP_SERVICES=1 (skip ufw/docker/systemctl/package install; auto-set when no systemd, e.g. containers)
# Only ports 22(SSH_PORT)/80/443 are opened (INV-4).
set -euo pipefail

DEPLOY_USER="${DEPLOY_USER:-deploy}"
SSH_PORT="${SSH_PORT:-22}"
REMOTE_DIR="${REMOTE_DIR:-/opt/smartfinance}"
DRY_RUN="${DRY_RUN:-0}"
SSH_PUBKEY="${SSH_PUBKEY:-}"
if [ -z "${SKIP_SERVICES:-}" ]; then
  [ -d /run/systemd/system ] && SKIP_SERVICES=0 || SKIP_SERVICES=1
fi
PACKAGES=(ca-certificates curl gnupg ufw fail2ban unattended-upgrades nginx certbot python3-certbot-nginx rsync jq gettext-base)

log()  { echo "[provision] $*"; }
warn() { echo "[provision] WARN: $*" >&2; }
die()  { echo "[provision] ERROR: $*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] $*"; else "$@"; fi; }
# write_file PATH MODE  (content on stdin); skips if identical
write_file() {
  local path="$1" mode="$2" tmp; tmp="$(mktemp)"; cat >"$tmp"
  if [ -f "$path" ] && cmp -s "$tmp" "$path"; then rm -f "$tmp"; return 0; fi
  if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] write $path"; rm -f "$tmp"; return 0; fi
  install -D -m "$mode" "$tmp" "$path"; rm -f "$tmp"; log "wrote $path"
}

KEY_LINE=""
guard() {
  [ "$(id -u)" -eq 0 ] || die "must run as root"
  . /etc/os-release 2>/dev/null || true
  if [ "${ID:-}" != ubuntu ]; then die "Ubuntu required (found ${ID:-unknown})"; fi
  [ "${VERSION_ID:-}" = "24.04" ] || warn "tested on Ubuntu 24.04, found ${VERSION_ID:-?}"
  [ -n "$SSH_PUBKEY" ] || die "SSH_PUBKEY is required (key string or file path); refusing to run so we cannot lock ourselves out"
  [[ "$SSH_PORT" =~ ^[0-9]+$ ]] || die "SSH_PORT must be numeric"
  if [ -f "$SSH_PUBKEY" ]; then KEY_LINE="$(grep -m1 -E '^(ssh-|ecdsa-|sk-)' "$SSH_PUBKEY" || true)"; else KEY_LINE="$SSH_PUBKEY"; fi
  [ -n "$KEY_LINE" ] || die "SSH_PUBKEY: no public key found"
  printf '%s\n' "$KEY_LINE" | ssh-keygen -lf /dev/stdin >/dev/null 2>&1 || die "SSH_PUBKEY is not a valid public key"
  log "guard ok (user=$DEPLOY_USER ssh_port=$SSH_PORT dry_run=$DRY_RUN skip_services=$SKIP_SERVICES)"
}

install_packages() {
  [ "$SKIP_SERVICES" = 1 ] && { warn "SKIP_SERVICES: only installing openssh-server"; 
    if ! command -v sshd >/dev/null; then run apt-get update -qq; run env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq openssh-server sudo; fi; return 0; }
  run apt-get update -qq
  run env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${PACKAGES[@]}"
}

install_docker() {
  [ "$SKIP_SERVICES" = 1 ] && { warn "SKIP_SERVICES: docker not installed"; return 0; }
  if dpkg -s docker-ce >/dev/null 2>&1 && dpkg -s docker-compose-plugin >/dev/null 2>&1; then log "docker already installed"; else
    run install -m 0755 -d /etc/apt/keyrings
    [ -s /etc/apt/keyrings/docker.asc ] || run curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    run chmod a+r /etc/apt/keyrings/docker.asc
    write_file /etc/apt/sources.list.d/docker.list 644 <<EOS
deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable
EOS
    run apt-get update -qq
    run env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-compose-plugin
  fi
  if [ ! -e /etc/docker/daemon.json ]; then
    write_file /etc/docker/daemon.json 644 <<'EOS'
{
  "log-driver": "json-file",
  "log-opts": { "max-size": "10m", "max-file": "3" }
}
EOS
  else
    grep -q max-size /etc/docker/daemon.json 2>/dev/null || warn "/etc/docker/daemon.json exists; not touching it. Add json-file max-size=10m max-file=3 manually"
  fi
  run systemctl enable docker
  run systemctl restart docker
}

create_user() {
  if id "$DEPLOY_USER" >/dev/null 2>&1; then log "user $DEPLOY_USER exists"; else
    run adduser --disabled-password --gecos "" "$DEPLOY_USER"
  fi
  run usermod -aG sudo "$DEPLOY_USER"
  # passwordless sudo: account has no password and logs in by key only
  write_file "/etc/sudoers.d/90-$DEPLOY_USER" 440 <<EOS
$DEPLOY_USER ALL=(ALL) NOPASSWD:ALL
EOS
  if getent group docker >/dev/null; then run usermod -aG docker "$DEPLOY_USER"; fi
}

install_key() {
  local home ak; home="$(getent passwd "$DEPLOY_USER" | cut -d: -f6 || true)"; home="${home:-/home/$DEPLOY_USER}"
  ak="$home/.ssh/authorized_keys"
  if [ "$DRY_RUN" = 1 ]; then echo "[dry-run] install key into $ak (700/600)"; return 0; fi
  install -d -m 700 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "$home/.ssh"
  touch "$ak"
  grep -qxF "$KEY_LINE" "$ak" || printf '%s\n' "$KEY_LINE" >>"$ak"
  chown "$DEPLOY_USER:$DEPLOY_USER" "$ak"; chmod 600 "$ak"
  grep -qxF "$KEY_LINE" "$ak" || die "key install verification failed"
  log "authorized_keys ok for $DEPLOY_USER"
}

harden_sshd() {
  # safety: root/password login are only disabled once the deploy key is verified installed
  if [ "$DRY_RUN" != 1 ]; then
    local home; home="$(getent passwd "$DEPLOY_USER" | cut -d: -f6)"
    grep -qxF "$KEY_LINE" "$home/.ssh/authorized_keys" 2>/dev/null || die "deploy key not installed; refusing to harden sshd"
  fi
  local f=/etc/ssh/sshd_config.d/99-smartfinance.conf
  write_file "$f" 644 <<'EOS'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
MaxAuthTries 3
EOS
  [ "$DRY_RUN" = 1 ] && { echo "[dry-run] sshd -t && reload ssh"; return 0; }
  mkdir -p /run/sshd
  if ! sshd -t; then rm -f "$f"; die "sshd -t failed; removed drop-in, sshd NOT reloaded"; fi
  if [ "$SKIP_SERVICES" = 1 ]; then warn "SKIP_SERVICES: sshd not reloaded"; else systemctl reload ssh 2>/dev/null || systemctl reload sshd; fi
}

setup_ufw() {
  [ "$SKIP_SERVICES" = 1 ] && { warn "SKIP_SERVICES: ufw not configured"; return 0; }
  run ufw default deny incoming
  run ufw default allow outgoing
  run ufw allow "${SSH_PORT}/tcp"   # SSH first, before enabling
  run ufw allow 80/tcp
  run ufw allow 443/tcp
  run ufw --force enable
}

setup_misc() {
  write_file /etc/fail2ban/jail.d/sshd.local 644 <<EOS
[sshd]
enabled = true
port = $SSH_PORT
maxretry = 5
bantime = 1h
EOS
  write_file /etc/systemd/journald.conf.d/99-smartfinance.conf 644 <<'EOS'
[Journal]
SystemMaxUse=1G
EOS
  run install -d -m 755 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "$REMOTE_DIR"
  [ "$DRY_RUN" = 1 ] || chown "$DEPLOY_USER:$DEPLOY_USER" "$REMOTE_DIR"
  [ "$SKIP_SERVICES" = 1 ] && return 0
  run systemctl enable --now fail2ban unattended-upgrades
  run systemctl restart fail2ban
  run systemctl restart systemd-journald
}

summary() {
  [ "$DRY_RUN" = 1 ] && { log "dry-run complete, nothing changed"; return 0; }
  echo "==== checklist ===="
  [ "$SKIP_SERVICES" = 1 ] || ufw status verbose || true
  sshd -T 2>/dev/null | grep -E 'permitrootlogin|passwordauthentication' || true
  docker --version 2>/dev/null || echo "docker: not installed"
  docker compose version 2>/dev/null || echo "compose: not installed"
  echo "TEST a new ssh session as $DEPLOY_USER on port $SSH_PORT BEFORE closing this one."
}

guard
install_packages
install_docker   # before create_user: the docker group must exist to add the deploy user
create_user
install_key
harden_sshd
setup_ufw
setup_misc
summary
