# Demo deploy runbook

The stack (`deploy/compose/compose.yaml`) never changes per VPS or registry. Only
`deploy/inventory/<target>.env` does (SSH_*, REMOTE_DIR, API_HOST, ACME_EMAIL, IMAGE_REGISTRY, EDGE_PORT, STACK_*_PROXY).

## Prerequisites
- VPS with Ubuntu 24.04, a sudo-capable login, your SSH public key.
- A DNS A record for `API_HOST`, or `api.<ip>.sslip.io` (no DNS needed).
- Locally: docker, rsync, ssh, `gh` (or a GitHub token with `write:packages`).

## Order
1. Provision (hardening, docker, deploy user, firewall 22/80/443):
   `DEPLOY_USER=deploy SSH_PUBKEY="$(cat ~/.ssh/id_ed25519.pub)" SSH_PORT=22 REMOTE_DIR=/opt/smartfinance ./scripts/ops/provision.sh`
   (also `DRY_RUN=1`, `SKIP_SERVICES=1`).
2. Host nginx + Let's Encrypt in front of the edge container:
   `API_HOST=api.1.2.3.4.sslip.io ACME_EMAIL=you@example.com EDGE_PORT=8080 ./scripts/ops/setup-edge-nginx.sh`
3. Generate passwords locally (creates `deploy/compose/.env`): `make dev-secrets`
4. `cp deploy/inventory/demo.env.example deploy/inventory/demo.env` and fill it in (git-ignored).
5. Push images (below), then `./scripts/demo/deploy.sh demo <tag>`
6. Smoke check (deploy.sh runs it; or by hand): `./scripts/demo/smoke-check.sh https://<API_HOST>`

`deploy.sh` rsyncs only `deploy/compose/` and `scripts/db/bootstrap.sql` (no git on the server), builds the
server `.env` from your local one (overriding IMAGE_TAG, IMAGE_REGISTRY, EDGE_BIND=127.0.0.1, EDGE_PORT,
APP_ENV=staging, STACK_* proxies), then `pull` and `up -d --wait`. Use `--dry-run` to print every command,
`--skip-smoke` to skip the check.

**Deploy from one machine only.** `deploy.sh` overwrites the server's `.env` with the one built from your local `deploy/compose/.env`. If a second teammate runs it with different generated passwords (`make dev-secrets`), the database and RabbitMQ passwords no longer match the existing volumes and the stack fails to authenticate. Pick one deployer laptop for the demo.

## Images
```
gh auth token | docker login ghcr.io -u <user> --password-stdin   # token needs write:packages
make images-push IMAGE_TAG=<tag>
```
- Changing registry = edit `IMAGE_REGISTRY` in the inventory file only.
- Build where gcr.io and proxy.golang.org are reachable; build args `GOPROXY`, `RUNTIME_IMAGE`, etc. exist for mirrors.
- Never ship a `RUNTIME_IMAGE=scratch` image to the demo: no CA certificates (HTTPS to crypto/LLM providers
  fails) and no /tmp (compose only adds a /tmp tmpfs for the worker).

## T-12h freeze
1. Tag the release: `git tag midterm-demo-v1`; build and push images with that tag.
2. Deploy once: `./scripts/demo/deploy.sh demo midterm-demo-v1`
3. Smoke from the uni Wi-Fi and from a mobile hotspot (different networks, different DNS).
4. No more deploys after this. Any change needs an explicit decision by the team.

## Rollback
```
ssh -p <port> <user>@<host> cat <REMOTE_DIR>/.deployed-tag.prev
./scripts/demo/deploy.sh demo <that tag>
```
The previous tag is kept in `.deployed-tag.prev`, the current one in `.deployed-tag` (deploy.sh prints the hint).

## Reset data
`./scripts/demo/reset-demo.sh` (owned by another teammate, see issue #855).

## Checks
- Ports: `nmap -Pn <host>` must show only 22, 80, 443. Postgres, Redis, RabbitMQ and the edge bind 127.0.0.1.
- `curl -fsS https://<API_HOST>/readyz`

## Iran egress
If the server needs an outbound proxy set `STACK_HTTP_PROXY`, `STACK_HTTPS_PROXY`, `STACK_NO_PROXY` in the
inventory file; deploy.sh writes them into the server `.env`. `SF_AI_EMBEDDING_HUB_URL` is baked into the
image at build time, so no Hugging Face call happens at runtime.

## Troubleshooting
| Symptom | Check |
|---|---|
| `/readyz` degraded | `docker compose ... logs ai-service` (and core); usually DB password or missing LLM/embedding config |
| 502 from host nginx | edge container not up, or EDGE_PORT differs between inventory and `setup-edge-nginx.sh` |
| Certificate fails | DNS: `dig +short <API_HOST>` must be the VPS IP; port 80 must be open |
| `up --wait` times out | `docker compose ... ps`, then logs of the unhealthy service; stack stays up |
| `pull` denied | package is private: `docker login ghcr.io` on the server, or make the package public |
| ssh preflight fails | SSH_PORT/SSH_USER in inventory, key loaded in ssh-agent |

Compose shortcut on the server: `cd <REMOTE_DIR> && docker compose -f deploy/compose/compose.yaml --env-file deploy/compose/versions.env --env-file deploy/compose/.env <cmd>`
