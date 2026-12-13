#!/usr/bin/env bash
# Deploy the compose stack to a demo VPS: scripts/demo/deploy.sh <target> <tag> [--skip-smoke] [--dry-run]
# Reads deploy/inventory/<target>.env (override dir with INVENTORY_DIR). Never prints env values.
set -euo pipefail

usage() { echo "usage: $0 <target> <tag> [--skip-smoke] [--dry-run]" >&2; exit 2; }
die() { echo "error: $*" >&2; exit 1; }

target="${1:-}"; tag="${2:-}"
[[ -n "$target" && -n "$tag" ]] || usage
shift 2
SKIP_SMOKE=0; DRY=0
for a in "$@"; do
  case "$a" in
    --skip-smoke) SKIP_SMOKE=1 ;;
    --dry-run) DRY=1 ;;
    *) usage ;;
  esac
done
[[ "$tag" =~ ^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$ ]] || die "invalid tag: $tag"
[[ "$target" =~ ^[A-Za-z0-9_.-]+$ ]] || die "invalid target: $target"

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
inv="${INVENTORY_DIR:-deploy/inventory}/${target}.env"
[[ -f "$inv" ]] || die "inventory file not found: $inv (copy deploy/inventory/demo.env.example)"

set -a; . "$inv"; set +a
IMAGE_TAG="$tag"
for v in SSH_HOST SSH_USER SSH_PORT REMOTE_DIR API_HOST IMAGE_REGISTRY EDGE_PORT; do
  [[ -n "${!v:-}" ]] || die "$v is not set in $inv"
done
[[ -f deploy/compose/.env ]] || die "deploy/compose/.env missing; run: make dev-secrets"

dest="${SSH_USER}@${SSH_HOST}"
sshopts=(-o BatchMode=yes -o ConnectTimeout=8 -p "$SSH_PORT")
scpopts=(-o BatchMode=yes -o ConnectTimeout=8 -P "$SSH_PORT")

run() {
  if ((DRY)); then printf '+'; printf ' %q' "$@"; printf '\n'; else "$@"; fi
}

# Remote paths are quoted for the remote shell.
rd="$(printf '%q' "$REMOTE_DIR")"

echo "== preflight ($target, tag $tag)"
run ssh "${sshopts[@]}" "$dest" true || die "ssh to $dest:$SSH_PORT failed"

# Build deploy-controlled overrides (values never printed).
# If the server already has deploy/compose/.env, preserve its DB/RabbitMQ passwords
# and patch only the deploy-controlled keys in place.
tmp_full="$(mktemp)"; tmp_ov="$(mktemp)"; trap 'rm -f "$tmp_full" "$tmp_ov"' EXIT
chmod 600 "$tmp_full" "$tmp_ov"
keys=(IMAGE_TAG IMAGE_REGISTRY EDGE_BIND EDGE_PORT APP_ENV STACK_HTTP_PROXY STACK_HTTPS_PROXY STACK_NO_PROXY)
EDGE_BIND=127.0.0.1; APP_ENV=staging
pat="^($(IFS='|'; echo "${keys[*]}"))="
for k in "${keys[@]}"; do printf '%s=%s\n' "$k" "${!k:-}"; done >"$tmp_ov"
{ grep -Ev "$pat" deploy/compose/.env || true; cat "$tmp_ov"; } >"$tmp_full"

echo "== sync files"
run ssh "${sshopts[@]}" "$dest" "mkdir -p $rd/deploy/compose $rd/scripts/db"
rsh="ssh -o BatchMode=yes -o ConnectTimeout=8 -p $SSH_PORT"
run rsync -az --delete --exclude=.env --exclude=secrets/ -e "$rsh" deploy/compose/ "$dest:$REMOTE_DIR/deploy/compose/"
run rsync -az -e "$rsh" scripts/db/bootstrap.sql "$dest:$REMOTE_DIR/scripts/db/bootstrap.sql"
if ((DRY)); then
  run scp "${scpopts[@]}" "$tmp_ov" "$dest:$REMOTE_DIR/deploy/compose/.env.overrides"
  run ssh "${sshopts[@]}" "$dest" "patch-or-seed $rd/deploy/compose/.env"
elif ssh "${sshopts[@]}" "$dest" "test -f $rd/deploy/compose/.env"; then
  run scp "${scpopts[@]}" "$tmp_ov" "$dest:$REMOTE_DIR/deploy/compose/.env.overrides"
  run ssh "${sshopts[@]}" "$dest" "set -euo pipefail; f=$rd/deploy/compose/.env; ov=$rd/deploy/compose/.env.overrides; tmp=\$(mktemp); trap 'rm -f \"\$tmp\" \"\$ov\"' EXIT; { grep -Ev $(printf '%q' "$pat") \"\$f\" || true; cat \"\$ov\"; } >\"\$tmp\"; chmod 600 \"\$tmp\"; mv \"\$tmp\" \"\$f\""
else
  run scp "${scpopts[@]}" "$tmp_full" "$dest:$REMOTE_DIR/deploy/compose/.env"
  run ssh "${sshopts[@]}" "$dest" "chmod 600 $rd/deploy/compose/.env"
fi

echo "== deploy"
remote="cd $rd && { [ -f .deployed-tag ] && cp .deployed-tag .deployed-tag.prev || true; } && \
dc() { docker compose -f deploy/compose/compose.yaml --env-file deploy/compose/versions.env --env-file deploy/compose/.env \"\$@\"; } && \
dc pull && dc up -d --no-build --wait --wait-timeout 180 && dc ps && printf '%s\n' $(printf '%q' "$tag") > .deployed-tag"
run ssh "${sshopts[@]}" "$dest" "$remote"

echo "rollback: $0 $target \$(ssh -p $SSH_PORT $dest cat $REMOTE_DIR/.deployed-tag.prev)"

((SKIP_SMOKE)) && exit 0
smoke="scripts/demo/smoke-check.sh"
if [[ ! -x "$smoke" ]]; then echo "== smoke: $smoke not found (other branch); skipping"; exit 0; fi
echo "== smoke"
if ((DRY)); then run "$smoke" "https://${API_HOST}"; exit 0; fi
"$smoke" "https://${API_HOST}" || { echo "smoke check FAILED (stack left up)" >&2; exit 1; }
echo "smoke check passed"
