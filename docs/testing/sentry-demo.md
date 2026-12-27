# Error tracking with Sentry: demo

Evidence for rubric item 27 (Error Tracking with Sentry) and spec 001 T097.
Error tracking is optional at runtime: with `SENTRY_DSN` empty the services log
`error tracking disabled` and run normally.

## What exists

| Service | Sentry project | Platform | SDK wired in code | Test error shown |
|---|---|---|---|---|
| core-api | `smartfinance-core` | go-gin | yes (001 T088) | yes, see below |
| ai-api, ai-worker | `smartfinance-ai` | python | yes (001 T089) | pending, see below |
| mobile | `smartfinance-mobile` | flutter | no (001 T090) | pending T090 |

Backend, AI and mobile errors go to separate projects, so they stay apart in
the Sentry panel.

## What a report contains

- the error message and the stack trace with the failing line marked in-app
- the `request_id` and `route` tags (the route template, never the concrete URL)
- no request body, headers, cookies or crypto addresses: `BeforeSend` strips
  request data and applies the redactor (FR-054, FR-055)

## Reproduce the core test error

Never commit the DSN. Keep it in your shell or in a local `.env` (gitignored).

```bash
# 1. read the DSN of the core project (needs `sentry auth login` once)
export SENTRY_DSN="$(sentry dsn list <org>/smartfinance-core | grep -oE 'https://[^ │]+' | head -1)"

# 2. run core-api outside production
APP_ENV=local HTTP_ADDR=127.0.0.1:18080 go run ./services/core/cmd/api

# 3. raise the deliberate error (registered only when APP_ENV is not production)
curl -i http://127.0.0.1:18080/v1/_examples/error     # 500, problem+json

# 4. find it in Sentry (arrives within about 30 seconds)
sentry issue list <org>/smartfinance-core --query "Sentry test error" --period 1h
```

The message is `Sentry test error <unix nanoseconds>`, so each run is a separate
event that is easy to find.

## Reproduce an AI service test error

The AI service has no RPC that fails on purpose. This reports one error the way `serve`
does, with the same scrubbing:

```bash
export SENTRY_DSN="$(sentry dsn list <org>/smartfinance-ai | grep -oE 'https://[^ │]+' | head -1)"

cd services/ai && uv run python - <<'PY'
import logging
from smartfinance_ai.config import get_settings
from smartfinance_ai.observability.errors import setup_error_tracking

flush = setup_error_tracking(get_settings(), "ai-api")
try:
    raise RuntimeError("Sentry test error, card 6037991122334455")
except RuntimeError:
    logging.getLogger("smartfinance_ai").exception("test error")
flush()
PY
```

The card number is invented and must arrive as `****-****-****-4455`. In compose, set
`SF_AI_SENTRY_DSN` to send the AI service's errors to a project of their own; without it
they go where `SENTRY_DSN` points, told apart by the `service` tag.

## Result for core-api (2026-11-25)

- `GET /v1/_examples/error` answered 500 (RFC 7807 problem, no internal detail).
- The event arrived as issue `SMARTFINANCE-CORE-1`, level fatal, platform go,
  with the stack ending at `(*ExamplesController).TestError`.
- The frames are readable (source file and line, `[in-app]` marks the project's code).

### Screenshots

Take these from the Sentry panel and save them in `docs/testing/screenshots/`.
Check each one before committing: the stack trace shows the file paths of the
machine that ran the service, and Sentry may show a location derived from the
IP address. Crop or blur anything personal.

| Evidence | File |
|---|---|
| Issue page with the title, stack trace and tags | `sentry-core-issue.png` |
| Alert rule "new issue" with its notification action | `sentry-core-alert-rule.png` |
| The notification email (or Telegram message) for the test error | `sentry-core-notification.png` |
| Project list with the three projects | `sentry-projects.png` |

## Still to do

- AI service: trigger one error as above and add its screenshots.
- Mobile app: after 001 T090 adds `sentry_flutter`, trigger one error and add its screenshots.
- Production: set `SENTRY_DSN`, a low trace sample rate, `environment` and `release` in the deployment (019).
