"""T031. From apps/mobile, with a fresh disposable Google APIs emulator:

patrol build android --debug --target integration_test/ingestion_test.dart --dart-define=SYNTHETIC_INBOX=true
python integration_test/sms_capture.py emulator-5554

Uses debug APKs and the emulator's sqlite3. Never clears existing application data.
"""

import re
import subprocess
import sys
import time

APP = "ir.smartfinance.smartfinance"
TEST = APP + ".capture.SmsCaptureTest#"
RUNNER = APP + ".test/pl.leancode.patrol.PatrolJUnitRunner"
# Synthetic account alert matching bank-mellat.account_alert.v1.
BODY = "00000000001234 مبلغ: 800000- مانده: 12000000".encode("unicode_escape").decode()


def adb(*args, timeout=30):
    return subprocess.check_output(
        ["adb", "-s", sys.argv[1], *args], timeout=timeout, encoding="utf-8"
    ).strip()


def instrument(test):
    output = adb(
        "shell", "am", "instrument", "-w", "-e", "syntheticInbox", "true",
        "-e", "class", test, RUNNER, timeout=120,
    )
    if "OK (1 test)" not in output:
        raise RuntimeError(output)
    print("Passed", test)


def send(sender):
    # force-stop would suppress SMS broadcasts. Instrumentation has exited.
    stop_deadline = time.monotonic() + 5
    while True:
        adb("shell", "am", "kill", APP)
        if not adb("shell", f"pidof {APP} || true"):
            break
        if time.monotonic() >= stop_deadline:
            raise RuntimeError("App still running before SMS")
        time.sleep(0.2)
    started = time.monotonic()
    if adb("emu", "sms", "send", sender, BODY) != "OK":
        raise RuntimeError("Emulator rejected synthetic SMS")
    return started


def main():
    if len(sys.argv) != 2 or not re.fullmatch(r"emulator-\d+", sys.argv[1]):
        sys.exit("Specify a disposable emulator serial")
    if adb("shell", "getprop", "ro.kernel.qemu") != "1":
        sys.exit("Requires an emulator")
    if adb("shell", "getprop", "sys.boot_completed") != "1":
        sys.exit("Wait for the emulator to finish booting")
    if not adb("shell", "command -v sqlite3 || true"):
        sys.exit("The emulator needs sqlite3")
    if adb("shell", "pm", "list", "packages", APP):
        sys.exit("Use a fresh emulator without SmartFinance installed")
    for apk in ("apk/debug/app-debug.apk", "apk/androidTest/debug/app-debug-androidTest.apk"):
        adb("install", "-t", "build/app/outputs/" + apk, timeout=180)
    # Launch the Patrol APK once so Android can deliver broadcasts to the package.
    adb("shell", "am", "start", "-W", "-n", APP + "/.MainActivity")
    adb("shell", "input", "keyevent", "KEYCODE_HOME")
    adb("shell", "pm", "grant", APP, "android.permission.RECEIVE_SMS")
    instrument(TEST + "prepare")

    started = send("+19995550123")
    # Require evidence of delivery so a dropped SMS cannot pass the negative case.
    while not adb("shell", f"pidof {APP} || true"):
        if time.monotonic() - started > 30:
            raise TimeoutError("Rejected sender did not wake receiver")
        time.sleep(0.2)
    # Give the receiver its broadcast window before instrumentation kills it.
    time.sleep(10)
    instrument(TEST + "rejectedSenderLeftNoTrace")

    started = send("+98200033")
    # WorkManager 2.10 stores SUCCEEDED as 2. Read only completion metadata
    # without starting instrumentation (which would kill the worker).
    query = (
        "SELECT count(*) FROM WorkSpec WHERE state=2 AND "
        f"worker_class_name='{APP}.capture.InboxWorker'"
    )
    database = "no_backup/androidx.work.workdb"
    while True:
        count = adb("shell", f'run-as {APP} sqlite3 -readonly {database} "{query}"', timeout=5)
        elapsed = time.monotonic() - started
        if elapsed >= 30:
            raise TimeoutError("InboxWorker did not finish in 30 seconds")
        if count == "1":
            break
        time.sleep(0.25)
    print(f"SC-003 background completion observed after {elapsed:.2f}s")
    instrument(TEST + "acceptedSenderWasProcessed")
    instrument(APP + ".MainActivityTest")


if __name__ == "__main__":
    main()
