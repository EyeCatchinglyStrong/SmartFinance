#!/usr/bin/env bash
# Pre-flight smoke check for the deployed demo server. Total budget ~10s.
# Usage: smoke-check.sh BASE_URL   (or BASE_URL env)
# Env: SMOKE_TOKEN (default demo-smoke), SMOKE_TIMEOUT (per request s, default 4),
#      SMOKE_INSECURE=1 (curl -k)
# Exit 0 only if all 7 checks pass. No `set -e`: every check must run.
set -u

BASE="${1:-${BASE_URL:-}}"
BASE="${BASE%/}"
[ -n "$BASE" ] || { echo "usage: $0 BASE_URL (or set BASE_URL)" >&2; exit 2; }
for t in curl jq; do
  command -v "$t" >/dev/null 2>&1 || { echo "missing required tool: $t" >&2; exit 2; }
done

TOKEN="${SMOKE_TOKEN:-demo-smoke}"
TMO="${SMOKE_TIMEOUT:-4}"
BUDGET=10
START=$SECONDS
CURL_K=(); [ "${SMOKE_INSECURE:-}" = 1 ] && CURL_K=(-k)

if [ -t 1 ]; then G=$'\033[32m'; R=$'\033[31m'; N=$'\033[0m'; else G=""; R=""; N=""; fi

uuid() { uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid; }

now_ms() {
  local ns
  ns=$(date +%s%N 2>/dev/null || true)
  case "$ns" in
    *[!0-9]*|"")
      if command -v python3 >/dev/null 2>&1; then
        python3 -c 'import time; print(int(time.time()*1000))'
      else
        printf '%d\n' "$(( $(date +%s) * 1000 ))"
      fi
      ;;
    *) printf '%d\n' "$(( ns / 1000000 ))" ;;
  esac
}

PASSED=0
BODY=""; CODE="000"; MS=0

# req METHOD PATH [JSON_BODY] -> sets CODE, BODY, MS. Auth header is never printed.
req() {
  local method=$1 path=$2 data=${3:-} left out t0 t1
  left=$(( BUDGET - (SECONDS - START) ))
  if [ "$left" -le 0 ]; then CODE="000"; BODY="global ${BUDGET}s deadline exceeded, skipped"; MS=0; return; fi
  local max=$TMO; [ "$left" -lt "$max" ] && max=$left
  local args=(-sS "${CURL_K[@]}" --max-time "$max" -X "$method"
    -H "Authorization: Bearer $TOKEN" -H "Accept: application/json"
    -o - -w $'\n%{http_code}')
  if [ "$method" = POST ]; then
    args+=(-H "Content-Type: application/json" -H "Idempotency-Key: $(uuid)" --data-binary "$data")
  fi
  t0=$(now_ms)
  out=$(curl "${args[@]}" "$BASE$path" 2>&1)
  t1=$(now_ms)
  MS=$(( t1 - t0 ))
  CODE="${out##*$'\n'}"
  BODY="${out%$'\n'*}"
  case "$CODE" in [0-9][0-9][0-9]) ;; *) BODY="$out"; CODE="000" ;; esac
}

# check NAME OK_CODES JQ_FILTER   (filter may be empty; evaluated with jq -e on BODY)
check() {
  local name=$1 codes=$2 filter=$3 ok=0 c
  for c in $codes; do [ "$CODE" = "$c" ] && ok=1; done
  if [ "$ok" = 1 ] && [ -n "$filter" ]; then
    printf '%s' "$BODY" | jq -e "$filter" >/dev/null 2>&1 || ok=0
  fi
  if [ "$ok" = 1 ]; then
    PASSED=$((PASSED + 1))
    printf '%sPASS%s %-34s HTTP %s %5d ms\n' "$G" "$N" "$name" "$CODE" "$MS"
  else
    printf '%sFAIL%s %-34s HTTP %s %5d ms\n' "$R" "$N" "$name" "$CODE" "$MS"
    printf '     %s\n' "$(printf '%s' "$BODY" | head -c 200 | tr '\n' ' ')"
  fi
}

req GET /healthz
check "1 GET /healthz" 200 ""

req GET /readyz
check "2 GET /readyz (db+ai ok)" 200 '.checks.database=="ok" and .checks.ai=="ok"'

# Checks 3,4,5,7 depend on routes owned by other issues (#854).
req GET /v1/catalog/taxonomy
check "3 GET taxonomy [dep #854]" 200 'has("taxonomy_version")'

req GET /v1/catalog/templates
check "4 GET templates [dep #854]" 200 'has("signature") and has("bundle_version")'

CLASSIFY=$(jq -nc '{taxonomy_version:1,items:[{item_id:"smoke-1",merchant_text:"اسنپ‌فود",merchant_key:"snappfood",direction:"debit",amount_bucket:5,bank_id:"mellat",txn_type:"purchase",locale:"fa"}]}')
req POST /v1/classify "$CLASSIFY"
check "5 POST classify [dep #854]" 200 '.predictions[0] | (.level|type=="string" and length>0) and (.confidence|type=="number" and .>=0 and .<=1) and (.model_id|type=="string" and length>0)'

req GET "/v1/crypto/prices?symbols=USDT,BTC"
check "6 GET crypto/prices" 200 '.usdt_irr_minor | type=="string" and test("^[1-9][0-9]*$")'

# SYNTHETIC DATA: this writes a fake vote (smoke-check), not a real user correction.
FEEDBACK=$(jq -nc '{merchant_text:"اسنپ‌فود",merchant_key:"snappfood",to_category_id:"food",taxonomy_version:1}')
req POST /v1/feedback "$FEEDBACK"
check "7 POST feedback [dep #854] (synthetic)" "200 202" ""

echo "$PASSED/7 passed"
[ "$PASSED" -eq 7 ]
