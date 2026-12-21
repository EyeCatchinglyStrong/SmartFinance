# Android background capture

If expected bank alerts stop appearing, open SmartFinance and check the
capture settings first. Confirm the selected source still has SMS permission
or notification access. Check that the bank app can display notifications.
Use synthetic alerts on an emulator for testing. Never send message bodies
or screenshots containing account details to support.

If capture works only while SmartFinance is open, check the following
device settings. Names vary by Android version. Change only SmartFinance.
Allowing more background activity may increase battery use.

- Samsung One UI — Open Settings → Battery → Background usage limits.
  Remove SmartFinance from Sleeping apps or Deep sleeping apps. If necessary,
  add it to Never sleeping apps.
- Xiaomi MIUI or HyperOS — Open Settings → Apps → Permissions → Background
  autostart and allow SmartFinance. In the app's Battery saver settings,
  try No restrictions.
- Other Android devices — Open App info → Battery and check whether
  background use is restricted. Restore the previous option if changing it
  does not help.

Reopen SmartFinance, lock the device and wait for the next expected alert.
Check the ledger before entering a transaction manually to avoid duplicates.

## Dashboard integration

Read captureAgeDaysProvider from lib/ingestion/capture_status.dart and
invalidate it on resume. It returns whole elapsed days since the newest
pending capture. Acknowledgement removes processed messages. An empty
queue, unavailable plugin or invalid timestamp gives null. Suppress the
tip in those cases. A stale queue can also indicate delayed processing.
Do not infer that the user disabled capture or that the phone blocked it.
