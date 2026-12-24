# SmartFinance admin portal

Run the commands below from `apps/admin_web` using the Flutter SDK pinned in
`.tool-versions`. The deployed application lives at `/admin/` and calls
`/api/admin/v1/` on the same origin. Flutter supplies Persian text direction.
The HTML host keeps the default coordinate origin for browser accessibility.

## Local checks

```sh
flutter pub get
dart run tool/generate.dart
dart analyze lib packages test tool
flutter test
flutter build web --no-web-resources-cdn
npm ci
npm test
```

The generator reads the existing OpenAPI document and writes the Dart HTTP
request builders in `packages/smartfinance_admin_api`. The session layer owns
the in-memory bearer token. The browser handles the HttpOnly refresh cookie.

The default Playwright test serves the compiled files on loopback, intercepts
admin requests and uses synthetic fixtures. Chrome must be installed. Set
`CHROME_CHANNEL=chromium` for Playwright's Chromium. The test uses the
accessibility tree to exercise the browser UI.

## Compose check (018/T030)

The live variant publishes a bundle. Use only an isolated disposable local
Compose stack with synthetic data. The edge service must serve this build at
`https://localhost/admin/` with a trusted test certificate, locally hosted
CanvasKit and a working API proxy. When stripping the API prefix, the proxy
must also rewrite the refresh cookie path from `/admin/v1/auth` to
`/api/admin/v1/auth`. This is part of the deployment handoff for 018/T034.

Seed a passing proposal and an enrolled test publisher with the initial
password already changed. Supply ADMIN_TEST_EMAIL, ADMIN_TEST_PASSWORD and
ADMIN_TEST_TOTP_HEX (hex-encoded test seed) through the test environment.
Set ADMIN_COMPOSE=1 and run `npm test`. The test waits for a new TOTP period
before the publish step. Keep test credentials out of Git and logs.

## Visual checks

The design references are A01, A02, A03, c25, c26 and c28 in
`docs/design-system/screens`. The PNGs in `test/goldens` are Flutter-rendered
regression baselines using synthetic data. Compare visible changes with
the design references before updating them. The A01, A02 and A03 tests use
a 1440 by 900 viewport. Dialog tests also cover conflicts and TOTP validation.
