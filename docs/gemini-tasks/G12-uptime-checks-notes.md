# Task G12 Notes: Uptime checks and admin smoke test

## Summary of changes

- Added `.github/workflows/uptime.yml` — scheduled (`*/30 * * * *`) and manual (`workflow_dispatch`) live-service checks with `$GITHUB_STEP_SUMMARY` reporting and automated GitHub issue tracking (`uptime` label, colour `#d73a4a`).
- Added `.github/workflows/admin-deploy-smoke.yml` — post-deploy smoke check triggered on `deployment_status` when `state == 'success'` and `deployment.environment == 'Production'` (Vercel production deploys; preview deploys are ignored).
- Updated `docs/ci-cd.md` with the post-deploy admin check and a new **Uptime checks** section.

## What each check does

### 1. Scheduled & manual uptime checks (`.github/workflows/uptime.yml`)

All five checks go through a single `check <name> <url> <expect>` bash helper (`curl --silent --show-error --location --connect-timeout 15 --max-time <timeout>`), retrying up to **3 attempts**, **20 s** apart:

| Check | Service | URL | Timeout | Pass criteria |
| --- | --- | --- | --- | --- |
| `API /v1/health` | `API` | `https://irondost-api-8nwz.onrender.com/v1/health` | 90 s | HTTP 200 and JSON `.status == "ok" and .database == "ok"` (`jq -e`) |
| `API /v1/config` | `API` | `https://irondost-api-8nwz.onrender.com/v1/config` | 90 s | HTTP 200 |
| `website` | `website` | `https://irondost.in/` | 30 s | HTTP 200 and body contains `IronDost` |
| `partner` | `partner` | `https://irondost-partner.web.app/` | 30 s | HTTP 200 and body contains `IronDost Partner` |
| `admin` | `admin` | `https://admin.irondost.in/login` | 30 s | HTTP 200 (following redirects) |

- **Step summary:** Every run writes a Markdown table (`Check | URL | HTTP | Result`) stamped in IST to `$GITHUB_STEP_SUMMARY`.
- **Issue lifecycle:**
  - On failure, ensures the `uptime` label (`#d73a4a`) exists, checks open issues for exact title `Uptime: <service> is down`, and either opens that issue (with failed check(s), HTTP code, IST timestamp and workflow run URL) or adds a comment if an open issue with that title already exists. Both API checks map to service `API` so a full API outage opens a single `Uptime: API is down` issue rather than two.
  - When all checks pass and any open `uptime` issue exists, comments `"Back up at <time IST>"` and closes it (if one service recovers while another remains down, the recovered service's open issue is also commented and closed).
  - The job exits `1` whenever any check fails so failed runs are visible in GitHub Actions.

### 2. Post-deploy admin smoke check (`.github/workflows/admin-deploy-smoke.yml`)

- Triggered on `deployment_status`.
- Runs only when `github.event.deployment_status.state == 'success'` and `github.event.deployment.environment == 'Production'` (preview deployments are skipped).
- Fetches `<target_url>/login` (following redirects, up to 3 attempts, 10 s apart, 30 s max-time) using the `check` helper and fails the job if it does not return HTTP 200.

## How to silence checks if a service is intentionally down

1. **Planned maintenance across one or more services (recommended):**
   - In GitHub: **Actions → Uptime → `⋯` → Disable workflow** (or `gh workflow disable uptime.yml`).
   - No scheduled runs will execute, so neither failed runs nor issue comments will fire.
   - When maintenance finishes, re-enable and verify immediately: **Actions → Uptime → Enable workflow → Run workflow** (or `gh workflow enable uptime.yml && gh workflow run uptime.yml`).

2. **Mute notifications for a single ongoing outage without disabling checks:**
   - Leave the workflow enabled so other services stay monitored.
   - Once `Uptime: <service> is down` is opened, click **Unsubscribe** on that issue thread to mute the 30-minute repeat comments. **Do not close the issue manually while the service is still down**, or the next run will open a new issue. When the service comes back up, the workflow will comment `"Back up at <time IST>"` and close the issue automatically.

3. **Decommissioning or taking a single service offline long-term:**
   - Comment out or remove that service's `check ...` line in `.github/workflows/uptime.yml` on `main`, and close any open `Uptime: <service> is down` issue.

## Reviewer checklist (for Claude)

- Run `actionlint .github/workflows/uptime.yml .github/workflows/admin-deploy-smoke.yml`.
- After merge to `main`, trigger `gh workflow run uptime.yml` (or Actions → Uptime → Run workflow) and verify the run summary table.
