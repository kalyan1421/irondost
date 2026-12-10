# CI/CD

One workflow, `.github/workflows/ci.yml`.

| When | What runs |
| --- | --- |
| Pull request | Checks only: API (typecheck, lint, unit, e2e, OpenAPI contract), admin, admin app (when changed), website, customer app |
| Push to `main` | The same checks, then a deploy for each app whose files changed, after that app's checks pass |
| Actions → CI → Run workflow (on `main`) | Checks, then deploys the website and the API |

| App | Deploys to | Job |
| --- | --- | --- |
| Website `apps/web` | Firebase Hosting, project `irondost-app` (irondost-app.web.app, irondost.in, irondost.com, irondost.shop) | `deploy-web` |
| Admin `apps/admin` | Vercel project `irondost-admin` (admin.irondost.in), through Vercel's GitHub link: production from `main`, a preview per pull request. Root directory `apps/admin`, install `pnpm install --frozen-lockfile --filter @laundry/admin...`, Node 24. Production builds can wait for CI: see "Admin deploys wait for CI" below | Vercel, not this workflow |
| API `apps/api` | Render service `irondost-api`, through its deploy hook | `deploy-api` |

Deploy jobs use the GitHub environment `production`. To approve each deploy by hand, open Settings → Environments → production and add yourself under "Required reviewers".

## Secrets (GitHub → Settings → Secrets and variables → Actions)

| Secret | Where it comes from |
| --- | --- |
| `FIREBASE_SERVICE_ACCOUNT_IRONDOST_APP` | Run `firebase init hosting:github` in `apps/web` once. It creates the service account and stores this secret for you. Answer "no" when it offers to write workflow files, because they already exist. Or: Google Cloud console → IAM → Service accounts → create one with "Firebase Hosting Admin" and "API Keys Viewer", make a JSON key, and paste the whole JSON |
| `RENDER_DEPLOY_HOOK_API` | Render → irondost-api → Settings → Deploy Hook. Copy the URL and treat it as a secret |
| `RENDER_API_KEY` (optional) | Render → Account settings → API Keys. Lets `deploy-api` follow the exact deploy to "live" and fail if the build fails. Pair it with the repository **variable** `RENDER_SERVICE_ID_API` (the `srv-…` id in the service's dashboard URL) |
| `DATABASE_BACKUP_URL`, `BACKUP_PASSPHRASE` | Daily encrypted database backup: see [db-backup-restore.md](db-backup-restore.md) |

The admin's `NEXT_PUBLIC_*` values live in Vercel's Production environment; Vercel's own build reads them. The website needs no secrets beyond the Firebase key: it has no environment variables except `NEXT_PUBLIC_SITE_URL`, which the workflow sets.

## Admin deploys wait for CI (needs a one-time Vercel setting)

Vercel builds the admin straight from GitHub, so on its own it does not wait for this workflow. `apps/admin/vercel-ignore-build.sh` closes that gap for production: on a production build (a push to `main`) it polls GitHub for the CI job "Admin (typed client, typecheck, lint, tests, build)" on the same commit, for up to 15 minutes, and lets Vercel build only if that job succeeded. If the job failed, never finished in time, or GitHub could not be reached, the build is skipped and the previous production deployment stays live (it fails closed). Preview builds are not gated.

**It is not enforced until you switch it on:** Vercel → project `irondost-admin` → Settings → Git → Ignored Build Step → Behavior "Run my custom command" (or "Custom") → `bash vercel-ignore-build.sh`. The root directory is already `apps/admin`, so the path is relative to it.

Optional: add a Vercel environment variable `GITHUB_CHECKS_TOKEN` (Production only), a fine-grained GitHub token limited to this repository with read-only "Checks" access. Without it the script uses GitHub's unauthenticated limit (60 requests an hour per IP, shared with everyone building on that Vercel machine), and a rate-limited build is skipped, not deployed.

If a production build was skipped because CI was slow, redeploy that commit from the Vercel dashboard once CI is green.

Belt and braces (also dashboard-only, not in this repo):
- GitHub → Settings → Rules → add a branch ruleset for `main` that requires the CI status checks (at least the admin, API, customer and website jobs) and pull requests. Then nothing reaches `main` without passing CI in the first place, which protects every app, not just the admin.
- Vercel → Settings → Deployment Protection protects *who can view* preview deployments; it does not gate deploys on CI. Do not rely on it for that.

## Checks after each deploy

| Job | What it checks (the job fails if any check fails) |
| --- | --- |
| `deploy-api` | With `RENDER_API_KEY` and `RENDER_SERVICE_ID_API` set: follows the deploy id from the hook until Render reports `live` (fails on `build_failed`, `update_failed`, `canceled`...). Without them: waits 5 minutes. Then, within 10 minutes in total, `/v1/health` must report `ok` for the API and the database, `/v1/config` must return 200 and `/v1/catalog` at least one category |
| `deploy-web` | `https://irondost-app.web.app/` and `https://irondost.in/` return 200 and contain "IronDost" |
| `smoke` (`.github/workflows/admin-deploy-smoke.yml`) | Runs on `deployment_status` when `state == 'success'` and `environment == 'Production'` (Vercel production deploys; previews are ignored): `<target_url>/login` returns 200 |

Limitation: `/v1/health` has no version or commit field, so without the Render API key the API check proves only that *a*
healthy API is serving, which may still be the previous version if the new deploy failed. Set `RENDER_API_KEY` to close
that gap (or, later, add the commit to `/v1/health`).

## Uptime checks

`.github/workflows/uptime.yml` checks the live services every 30 minutes (`*/30 * * * *`):

- **API** (`https://irondost-api-8nwz.onrender.com`): `GET /v1/health` returns 200 with `{"status":"ok","database":"ok"}`, and `GET /v1/config` returns 200 (90 s timeout per attempt so Render's free instance can wake)
- **Website** (`https://irondost.in/`): returns 200 and contains "IronDost"
- **Admin** (`https://admin.irondost.in/login`): returns 200 (following redirects)

Pickups and deliveries run in the IronDost Admin phone app (`apps/admin_app`), which talks directly to the API above; there is no separate partner web app to deploy or monitor.

Each check retries up to 3 times, 20 s apart, and writes a result table to the run summary.

- **Where failures show up:** GitHub issues labelled `uptime` (`Uptime: <service> is down`), recording which check failed, the HTTP code and the time in IST. If an open issue with that title already exists, repeat failures add a comment instead of opening another issue. When all checks pass again, the workflow comments `"Back up at <time IST>"` and closes any open `uptime` issue.
- **Run by hand:** Actions → **Uptime** → **Run workflow** (or `gh workflow run uptime.yml`). To silence alerts during planned maintenance, disable **Uptime** under Actions and re-enable it afterwards.

## Other workflows and checks

| What | Where | Blocking? |
| --- | --- | --- |
| Migration drift: migrations replayed into a scratch database must equal `schema.prisma` | `api` job, `pnpm --filter @laundry/api db:drift` | Yes |
| `pnpm audit --prod --audit-level high` | `audit` job, counts in the run summary | Yes, since 4 Dec 2026 (#50 cleared the backlog). Fix a new advisory with a bump or a scoped `overrides` entry in `pnpm-workspace.yaml` |
| CodeQL (javascript-typescript) | `.github/workflows/codeql.yml`, pushes, pull requests and weekly. Results: Security → Code scanning | Only if a branch ruleset requires it |
| Dependabot (actions, npm, pub; weekly, minor and patch grouped) | `.github/dependabot.yml` | No, it opens pull requests |
| Daily encrypted database backup | `.github/workflows/db-backup.yml`, [db-backup-restore.md](db-backup-restore.md) | n/a |

All workflows give `GITHUB_TOKEN` only `contents: read` by default, and every action is pinned to a commit SHA.

## Careful with the API

The API applies database migrations when its container starts. A merge to `main` that adds a migration changes the production database as soon as `deploy-api` runs. Before merging, run the "Database backup" workflow by hand and wait for it to succeed (see [db-backup-restore.md](db-backup-restore.md); migrations must be expand-then-contract), read the migration and follow `docs/ui-ux-audit/review-2026-11-14/RELEASE-CHECKLIST.md`. Render's own auto-deploy should stay off (`autoDeploy: false` in `render.yaml`), so this workflow is the only path to production.
