# CI/CD

One workflow, `.github/workflows/ci.yml`.

| When | What runs |
| --- | --- |
| Pull request | Checks only: API (typecheck, lint, unit, e2e, OpenAPI contract), admin, website, customer app |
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

The admin's `NEXT_PUBLIC_*` values live in Vercel's Production environment; Vercel's own build reads them. The website needs no secrets beyond the Firebase key: it has no environment variables except `NEXT_PUBLIC_SITE_URL`, which the workflow sets.

## Admin deploys wait for CI (needs a one-time Vercel setting)

Vercel builds the admin straight from GitHub, so on its own it does not wait for this workflow. `apps/admin/vercel-ignore-build.sh` closes that gap for production: on a production build (a push to `main`) it polls GitHub for the CI job "Admin (typed client, typecheck, lint, tests, build)" on the same commit, for up to 15 minutes, and lets Vercel build only if that job succeeded. If the job failed, never finished in time, or GitHub could not be reached, the build is skipped and the previous production deployment stays live (it fails closed). Preview builds are not gated.

**It is not enforced until you switch it on:** Vercel → project `irondost-admin` → Settings → Git → Ignored Build Step → Behavior "Run my custom command" (or "Custom") → `bash vercel-ignore-build.sh`. The root directory is already `apps/admin`, so the path is relative to it.

Optional: add a Vercel environment variable `GITHUB_CHECKS_TOKEN` (Production only), a fine-grained GitHub token limited to this repository with read-only "Checks" access. Without it the script uses GitHub's unauthenticated limit (60 requests an hour per IP, shared with everyone building on that Vercel machine), and a rate-limited build is skipped, not deployed.

If a production build was skipped because CI was slow, redeploy that commit from the Vercel dashboard once CI is green.

Belt and braces (also dashboard-only, not in this repo):
- GitHub → Settings → Rules → add a branch ruleset for `main` that requires the CI status checks (at least the admin, API, partner and website jobs) and pull requests. Then nothing reaches `main` without passing CI in the first place, which protects every app, not just the admin.
- Vercel → Settings → Deployment Protection protects *who can view* preview deployments; it does not gate deploys on CI. Do not rely on it for that.

## Careful with the API

The API applies database migrations when its container starts. A merge to `main` that adds a migration changes the production database as soon as `deploy-api` runs. Before merging, read the migration and follow `docs/ui-ux-audit/review-2026-11-14/RELEASE-CHECKLIST.md`. Render's own auto-deploy should stay off (`autoDeploy: false` in `render.yaml`), so this workflow is the only path to production.
