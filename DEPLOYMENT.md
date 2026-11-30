# NatyTraining — Production Deployment Guide

This guide walks through deploying NatyTraining to a **fresh Ubuntu server** (22.04 or
24.04 LTS) using Docker, a host nginx reverse proxy, and a free Let's Encrypt TLS
certificate.

- **Domain:** `example.com`
- **Frontend (Qwik SSR):** served at `https://example.com/naty/`
- **Backend (Spring Boot API):** proxied at `https://example.com/naty/api/`
- **Database (PostgreSQL):** internal only, never exposed to the internet

---

## 1. Architecture

```
                 Internet (443/80)
                        │
                        ▼
        ┌───────────────────────────────┐
        │     host nginx + Let's Encrypt │   (TLS termination, reverse proxy)
        └───────────────────────────────┘
            │ /naty/api/            │ /naty/
            ▼ (strip prefix)        ▼ (keep path)
   127.0.0.1:8080            127.0.0.1:3000
   ┌────────────┐           ┌────────────┐
   │  backend   │           │  frontend  │   Docker containers
   │ Spring Boot│           │ Qwik SSR   │   (compose network: naty-network)
   └─────┬──────┘           └────────────┘
         │ jdbc (internal network only)
         ▼
   ┌────────────┐
   │ postgres   │   db-data named volume
   └────────────┘
```

Key points:

- Only nginx is reachable from the internet. The `backend` and `frontend` containers
  publish their ports on `127.0.0.1` only; `db` publishes nothing.
- The browser talks to the backend through nginx at the **same origin**
  (`/naty/api`), so there are no CORS round-trips.
- The frontend is **built** with base path `/naty/`, so all asset and route URLs carry
  that prefix and the SSR server answers on the full path.
- Flyway runs the database migrations automatically the first time the backend starts,
  so the schema and seed data are created for you — no manual SQL step.

### Files this deployment uses

| File | Purpose |
|------|---------|
| [docker-compose.prod.yml](docker-compose.prod.yml) | Production stack (db + backend + frontend) |
| [.env.prod.example](.env.prod.example) | Template for secrets/config → copy to `.env.prod` |
| [frontend/Dockerfile.prod](frontend/Dockerfile.prod) | Builds the Qwik SSR Node image |
| [server/training/Dockerfile.prod](server/training/Dockerfile.prod) | Builds the Spring Boot jar image |
| [deploy/nginx/example.com.conf](deploy/nginx/example.com.conf) | nginx site config |

---

## 2. Prerequisites

1. A server running Ubuntu 22.04/24.04 LTS with root or `sudo` access and a public IP.
2. **DNS**: point the domain at the server **before** requesting the certificate.
   Create these records at your DNS provider:

   | Type | Name | Value |
   |------|------|-------|
   | A | `example.com` | `<your.server.ip>` |
   | A | `www` | `<your.server.ip>` |

   Verify propagation from your laptop:

   ```bash
   dig +short example.com
   ```

   It must return your server's IP before you run Certbot (step 9).

---

## 3. Initial server hardening

SSH in as root (or a sudo user) and run:

```bash
# Update the system
sudo apt update && sudo apt upgrade -y

# Create a non-root deploy user (skip if you already have one)
sudo adduser deploy
sudo usermod -aG sudo deploy

# (Recommended) copy your SSH key to the new user, then log back in as `deploy`
```

Enable the firewall — allow SSH and web traffic only. The app ports (3000/8080) stay
closed because they're bound to loopback.

```bash
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
sudo ufw status
```

---

## 4. Install Docker Engine + Compose plugin

Install from Docker's official repository (the `docker compose` v2 plugin is included):

```bash
# Remove any old/distro versions
sudo apt remove -y docker docker-engine docker.io containerd runc 2>/dev/null || true

# Add Docker's official GPG key and repo
sudo apt update
sudo apt install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install
sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Run docker without sudo (log out/in afterwards for it to take effect)
sudo usermod -aG docker $USER
```

Verify:

```bash
docker --version
docker compose version
docker run --rm hello-world
```

> BuildKit is the default builder in modern Docker, which is what the multi-stage
> `Dockerfile.prod` files expect.

---

## 5. Install nginx

```bash
sudo apt install -y nginx
sudo systemctl enable --now nginx
```

Browsing to `http://<your.server.ip>/` should now show the nginx welcome page.

---

## 6. Get the code onto the server

```bash
# Install git if needed
sudo apt install -y git

# Clone the repository (use your repo URL)
cd ~
git clone https://github.com/ENG3-GRP3/naty-training.git
cd naty-training
```

> For a private repo, use a deploy key or a `https://<token>@github.com/...` URL.

---

## 7. Configure environment secrets

Create `.env.prod` from the template and fill in **real** values:

```bash
cp .env.prod.example .env.prod
nano .env.prod
```

Generate strong secrets:

```bash
openssl rand -base64 24   # POSTGRES_PASSWORD
openssl rand -base64 48   # JWT_SECRET_KEY
openssl rand -base64 33   # AUTH_SECRET (Auth.js / @auth/qwik)
```

Your `.env.prod` should look like:

```dotenv
POSTGRES_DB=naty_training
POSTGRES_USER=naty
POSTGRES_PASSWORD=<the-generated-db-password>

JWT_SECRET_KEY=<the-generated-jwt-secret>
AUTH_SECRET=<the-generated-auth-secret>

PUBLIC_ORIGIN=https://example.com
BASE_PATH=/naty/
PUBLIC_API_URL=https://example.com/naty/api
```

> `AUTH_SECRET` is **required** — the `@auth/qwik` plugin runs on every SSR request
> and the frontend returns `500 (MissingSecret)` without it. If you later enable the
> GitHub login provider, also set `AUTH_GITHUB_ID` / `AUTH_GITHUB_SECRET` and add them
> to the `frontend` service environment.

> `APP_TIME_ZONE` is optional. It is the zone the audit timeline and its PDF report are
> told in, and defaults to `America/Sao_Paulo`.

> `DEMO_DATA` is optional and defaults to `false`. Set it to `true` only on a demo server,
> **before** migration V26 is first applied: it adds fictional companies and tasks, plus
> accounts (one of them ADMIN) whose password is published in the repository. Never set it
> where the data is real.

> `.env.prod` contains secrets — keep it out of git (add it to `.gitignore`) and
> restrict it: `chmod 600 .env.prod`.

---

## 8. Build and start the stack

```bash
docker compose --env-file .env.prod -f docker-compose.prod.yml up -d --build
```

This builds three images and starts the containers. The first build downloads Maven and
npm dependencies, so it can take several minutes.

Check status and logs:

```bash
docker compose --env-file .env.prod -f docker-compose.prod.yml ps
docker compose --env-file .env.prod -f docker-compose.prod.yml logs -f backend
```

Wait until the backend logs show Flyway applying migrations and Spring Boot started.
Then smoke-test the containers locally on the server (before nginx/TLS):

```bash
curl -I http://127.0.0.1:3000/naty/        # frontend SSR -> 200
curl -i  http://127.0.0.1:8080/auth/signin # backend reachable (405/401/400 is fine)
```

> **`BASE_PATH` and `PUBLIC_API_URL` are baked into the frontend at build time.** If you
> change either, you must rebuild the frontend image:
> `docker compose --env-file .env.prod -f docker-compose.prod.yml up -d --build frontend`.

---

## 9. Configure nginx and obtain the TLS certificate

Install the provided site config:

```bash
sudo cp deploy/nginx/example.com.conf /etc/nginx/sites-available/example.com
sudo ln -s /etc/nginx/sites-available/example.com /etc/nginx/sites-enabled/

# Remove the default site so it doesn't shadow ours
sudo rm -f /etc/nginx/sites-enabled/default

# Validate and reload
sudo nginx -t
sudo systemctl reload nginx
```

At this point `http://example.com/naty/` should already proxy to the app over
plain HTTP. Now add HTTPS with Certbot's nginx plugin:

```bash
sudo apt install -y certbot python3-certbot-nginx

sudo certbot --nginx -d example.com -d www.example.com
```

Certbot will:

- obtain the certificate over the HTTP-01 challenge,
- **edit the site config** to add the `listen 443 ssl` server block,
- offer to redirect HTTP → HTTPS (choose **Redirect**).

Auto-renewal is installed as a systemd timer. Confirm it works:

```bash
systemctl list-timers | grep certbot
sudo certbot renew --dry-run
```

---

## 10. Verify the deployment

From your laptop:

```bash
curl -I https://example.com/naty/
```

Then open **https://example.com/naty/** in a browser:

1. The login page loads over HTTPS with a valid padlock.
2. Open DevTools → Network and log in. The request goes to
   `https://example.com/naty/api/auth/signin` and returns tokens.
3. Navigating the app (dashboard, tarefas, etc.) and logging out all stay under
   `/naty/`.

If login works and the dashboard loads data, you're live. 🎉

---

## 11. Day-2 operations

All commands run from the repo directory. To avoid repeating the flags, you can export:

```bash
alias dcp='docker compose --env-file .env.prod -f docker-compose.prod.yml'
```

**View logs**

```bash
dcp logs -f                 # everything
dcp logs -f backend         # one service
```

**Restart / stop / start**

```bash
dcp restart backend
dcp stop
dcp up -d
```

**Deploy a new version**

```bash
git pull
dcp up -d --build           # rebuild changed images and recreate containers
docker image prune -f       # reclaim space from old layers
```

**Database backup / restore**

```bash
# Backup (timestamped)
dcp exec db pg_dump -U naty naty_training > backup_$(date +%F).sql

# Restore
cat backup_2026-06-22.sql | dcp exec -T db psql -U naty -d naty_training
```

**Open a psql shell**

```bash
dcp exec db psql -U naty -d naty_training
```

The database lives in the `db-data` Docker volume and survives container rebuilds.
`dcp down` keeps it; **`dcp down -v` deletes it** — don't use `-v` in production unless
you intend to wipe the database.

---

## 12. Troubleshooting

| Symptom | Likely cause / fix |
|---|---|
| `502 Bad Gateway` on `/naty/` | Frontend container not up. `dcp ps`, `dcp logs frontend`. |
| `500` on every page, log says `MissingSecret` | `AUTH_SECRET` not set. Add it to `.env.prod` and `dcp up -d frontend`. |
| Assets 404, page unstyled | Frontend built with the wrong base. Confirm `BASE_PATH=/naty/` in `.env.prod`, then rebuild: `dcp up -d --build frontend`. |
| Login lands on `/dashboard` (404), or `/images/*` 404 | Running an old frontend image from before the `withBase()` fixes. Rebuild the frontend: `dcp up -d --build frontend`. |
| Login returns network error | API base wrong. Confirm `PUBLIC_API_URL=https://example.com/naty/api` (absolute, same-origin), rebuild frontend. Check `dcp logs backend`. |
| Backend `Connection refused` to db | DB still starting / wrong creds. The compose healthcheck gates startup; check `dcp logs db` and the `POSTGRES_*` values. |
| Certbot fails the challenge | DNS not pointing at the server yet, or port 80 blocked. `dig +short example.com`, `sudo ufw status`. |
| Flyway "migration checksum mismatch" | A migration file changed after being applied. Restore from backup or repair; do not edit applied migrations. |
| Flyway "Migration checksum mismatch for migration version 21" (or another V21 complaint) on a **dev** database | Three different files have been V21: the quiz module (now `V23`, renamed in `edf4dc7`), Google sign-in (now `V24`) and forgot-password (still V21). A database that applied one of the first two keeps it as V21. Check with `docker exec naty-db psql -U naty -d naty_training -c "select version, script from flyway_schema_history where version = '21'"`. Recreating containers keeps the data volume, so reset it explicitly: `docker compose down`, `docker volume rm naty-training_db-data`, `docker compose up --build`. Production (`master`) never applied a V21, so it is unaffected. |
| Changed a secret in `.env.prod`, no effect | Recreate containers: `dcp up -d` (rebuild frontend if a build-arg changed). |

---

## 13. Summary of code changes made for production

The repo was adjusted so it can be served under `/naty` behind nginx. These changes are
**backward compatible** with local development (defaults keep dev working):

- [frontend/vite.config.ts](frontend/vite.config.ts) — `base` now reads the `BASE_PATH`
  env var (defaults to `/`). Qwik City derives its router base from this.
- [frontend/src/utils/api.ts](frontend/src/utils/api.ts) — `API_URL` reads
  `PUBLIC_API_URL` (defaults to `http://localhost:8080`); the login redirect uses
  `import.meta.env.BASE_URL`.
- [frontend/src/components/auth/login-form.tsx](frontend/src/components/auth/login-form.tsx)
  — uses the shared `API_URL` instead of a hardcoded one.
- [frontend/src/components/navbar/navbar.tsx](frontend/src/components/navbar/navbar.tsx)
  — logout redirect honours the deploy sub-path.
- **Sub-path-aware links, redirects and assets** — Qwik only prefixes its own
  hashed build assets with the base path; hand-written absolute paths are left
  alone. A [withBase()](frontend/src/utils/base-path.ts) helper now wraps every
  hard-coded route and asset path so they resolve under `/naty/`:
  the post-login `nav()` and navbar/profile links, the server-side auth-guard
  redirect in [(protected)/layout.tsx](frontend/src/routes/(protected)/layout.tsx),
  the `<img>`/favicon paths in login-form, navbar, page-loading and
  [router-head.tsx](frontend/src/components/router-head/router-head.tsx). Without
  this, login sent users to `/dashboard` (404) and `/images/*` assets 404'd.
- [frontend/src/entry.node-server.tsx](frontend/src/entry.node-server.tsx) +
  [frontend/adapters/node-server/vite.config.ts](frontend/adapters/node-server/vite.config.ts)
  — Qwik **Node server adapter** for production SSR, plus `build.server`/`serve` scripts
  in [frontend/package.json](frontend/package.json).
- [server/training/src/main/resources/application.yml](server/training/src/main/resources/application.yml)
  — JWT secret is now overridable via the `JWT_SECRET_KEY` env var.

Local development is unchanged — keep using
[docker-compose.yml](docker-compose.yml) (`docker compose up`).
