# Gaffer Web bridge

A minimal service that keeps, for up to 24 hours, the **encrypted** summary the app sends to Gaffer on the Web (`docs/web.md`). It cannot read the content: it only stores the packet, checks the owner (hash of the `ownerToken`) and delivers it to the browser.

- Code: `server.mjs` (Node 22, no dependencies). Tests: `node --test server.test.mjs`.
- Production: VPS at `/opt/gaffer-bridge`, `docker compose up -d --build`, listening only on `127.0.0.1:3110`, published by Caddy at `https://gaffer.byescaleira.com/bridge/` (site block, `handle /bridge/*`). The site's `Cache-Control` is conditional (`?Cache-Control`) so it does not overwrite the bridge's `no-store`.
- Update: copy `server.mjs`, `Dockerfile` and `compose.yaml` to `/opt/gaffer-bridge` and run `docker compose up -d --build`. Sessions are kept in memory: restarting erases the sessions, and the app resends on the next cycle.

## Adjustments without a restart

| Field | Default | Does |
| --- | --- | --- |
| `enabled` | `true` | `false` pauses: `PUT`, `GET` and `DELETE` answer `503 {"error":"paused"}` with `Retry-After: 60`; `/bridge/health` stays `200` with `"paused": true`. |
| `maxSnapshots` | `5000` | Above this, new sessions get `503 {"error":"full"}`. |
| `readPerMinute` | `120` | `GET` per IP per minute. |
| `writePerMinute` | `60` | `PUT` and `DELETE` per IP per minute. |
| `maxBody` | `1048576` | Bytes per packet (`413` above). |
| `ttlHours` | `24` | Validity (up to 24), also applied to sessions already stored. |

The configuration lives in `/data/config.json` (volume `data`) and comes back after a restart.

## Control port

- `0.0.0.0:3111` **inside** the container, only on the Docker network `gaffer-control` (alias `gaffer-bridge`); it is not published on the host or in Caddy.
- Starts only with `BRIDGE_ADMIN_TOKEN` (32+ characters) in `/opt/gaffer-bridge/.env` (chmod 600). Every call uses `Authorization: Bearer <token>`.
- `GET /internal/stats`: stored sessions, approximate bytes, per-minute counters for the last hour (`reads`, `writes`, `deletes`, `notFound`, `rateLimited`, `unavailable`), totals, memory, uptime and configuration.
- `GET /internal/config` and `PUT /internal/config` (partial JSON; `400 {"error":"invalid_value","field":…}` if something is outside the limit).

See from inside the VPS:

```bash
cd /opt/gaffer-bridge && set -a && . ./.env && set +a
docker compose exec bridge wget -qO- --header "Authorization: Bearer $BRIDGE_ADMIN_TOKEN" http://127.0.0.1:3111/internal/stats
```
