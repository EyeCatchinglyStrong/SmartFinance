#!/usr/bin/env bash
# Use a fresh disposable emulator. Select it with ANDROID_SERIAL if needed.
set -euo pipefail
if [[ $# != 1 || ! $1 =~ ^[1-9][0-9]{0,5}$ ]]; then
  echo "Usage: $0 COUNT (1..999999)" >&2
  exit 2
fi
if [[ $(adb shell getprop ro.kernel.qemu | tr -d '\r') != 1 ]]; then
  echo 'Select a running Android emulator. Refusing to seed this device.' >&2
  exit 1
fi

for ((i=1; i<=$1; i++)); do
  # The bundled Mellat template accepts this synthetic debit. Vary the
  # amount so rapid inserts do not collapse into duplicate transactions.
  body="برداشت از حساب 0001 مبلغ $((123000+i)) ریال فروشگاه SFTEST006-$i"
  if ! result=$(adb shell "content insert --uri content://sms/inbox --bind address:s:+98200033 --bind read:i:1 --bind body:s:'$body'" 2>&1) ||
      [[ -n $result ]]; then
    # Android's content tool can print provider errors and still exit zero.
    echo "Insert $i failed: $result" >&2
    exit 1
  fi
done
echo "Seeded $1 synthetic messages."
