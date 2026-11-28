#!/usr/bin/env bash
# Generate local/demo secrets for the compose stack. Idempotent: existing files are kept
# unless --force. Never prints secret values. SECRETS_DIR / ENV_FILE override the paths.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
dir="${SECRETS_DIR:-$root/deploy/compose/secrets}"
env_file="${ENV_FILE:-$root/deploy/compose/.env}"
env_example="${ENV_EXAMPLE:-$root/deploy/compose/.env.example}"
force=0
[ "${1:-}" = "--force" ] && force=1

umask 077
mkdir -p "$dir"
chmod 700 "$dir"

# emit NAME: run "$@" into $dir/NAME unless it exists
emit() {
  local name=$1 f
  shift
  f="$dir/$name"
  if [ -e "$f" ] && [ "$force" -eq 0 ]; then
    echo "skipped $name"
    return
  fi
  "$@" >"$f"
  chmod 600 "$f"
  echo "created $name"
}

hex32() { openssl rand -hex 32; }
empty() { :; }

emit jwt_ed25519.pem openssl genpkey -algorithm ed25519
for n in otp_hmac_key phone_pepper feedback_hmac_key kek altcha_key; do
  emit "$n" hex32
done
for n in etherscan_api_key trongrid_api_key; do
  emit "$n" empty
done

if [ -e "$env_file" ] && [ "$force" -eq 0 ]; then
  echo "skipped .env"
else
  : >"$env_file"
  chmod 600 "$env_file"
  while IFS= read -r line || [ -n "$line" ]; do
    while [[ $line == *dev-only-change-me* ]]; do
      pw="$(openssl rand -hex 16)"
      line="${line/dev-only-change-me/$pw}"
    done
    printf '%s\n' "$line" >>"$env_file"
  done <"$env_example"
  echo "created .env"
fi
