#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH" LOG="$tmp/commands"
cat > "$tmp/adb" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  'shell getprop ro.kernel.qemu') echo "$EMULATOR" ;;
  'shell content insert '*)
    echo "$*" >> "$LOG"
    echo "${RESPONSE:-}" ;;
  *) exit 2 ;;
esac
EOF
chmod +x "$tmp/adb"
export EMULATOR=1
bash seed-sms-inbox.sh 3
[[ $(grep -c 'content://sms/inbox.*address:s:+98200033.*body:s:' "$LOG") == 3 ]]
[[ $(sort -u "$LOG" | wc -l) == 3 ]]
for count in 0 -1 1.5 abc; do
  if bash seed-sms-inbox.sh "$count"; then exit 1; fi
done
if EMULATOR=0 bash seed-sms-inbox.sh 1; then exit 1; fi
[[ $(wc -l < "$LOG") == 3 ]]
if RESPONSE='Error while accessing provider' bash seed-sms-inbox.sh 2; then exit 1; fi
[[ $(wc -l < "$LOG") == 4 ]]
