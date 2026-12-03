# Task G12: uptime checks and an admin smoke test (`.github/workflows`)

Branch `gemini/uptime-checks`, worktree `Code/irondost-g12`. Coder: Gemini. Reviewer: Claude. No app release needed.

## What exists (read first)
`.github/workflows/ci.yml` already smoke-tests right after each deploy from `main`:
- website (`https://irondost-app.web.app/`, `https://irondost.in/`, body contains "IronDost"), ~line 262;
- partner app (`https://irondost-partner.web.app/`, body contains "IronDost Partner"), ~line 306;
- API on Render (`https://irondost-api-8nwz.onrender.com`: `GET /v1/config` 200, `GET /v1/catalog` ≥ 1 category), ~line 370.

Missing:
1. The **admin** deploys through Vercel's own GitHub link (comment at the top of `ci.yml`), so nothing checks it after a deploy. Production admin: `https://admin.irondost.in` (also `https://irondost-admin-sayn.onrender.com` is an old address; ignore it).
2. Nothing checks the live services **between** deploys. The API runs on Render's free plan and can be suspended or crash without anyone noticing until a customer complains.

## Build
1. New workflow `.github/workflows/uptime.yml`:
   - `on: schedule` every 30 minutes (`*/30 * * * *`) and `workflow_dispatch`.
   - One job, `ubuntu-latest`, `permissions: { contents: read, issues: write }`, `timeout-minutes: 10`, `concurrency` so runs don't pile up.
   - Checks (each retried up to 3 times, 20 s apart; the API's first call may take ~50 s to wake on Render free, so use `--max-time 90` for the API):
     - API `GET /v1/health` → 200 and JSON `status` = `ok` and `database` = `ok` (use `jq`);
     - API `GET /v1/config` → 200;
     - website `https://irondost.in/` → 200 with "IronDost";
     - partner `https://irondost-partner.web.app/` → 200 with "IronDost Partner";
     - admin `https://admin.irondost.in/login` → 200 (follow redirects).
   - Write a short table of results to `$GITHUB_STEP_SUMMARY`.
   - On any failure: open a GitHub issue titled `Uptime: <service> is down` with label `uptime` (create the label if missing, colour `d73a4a`), body = which check failed, HTTP code, time (IST). If an **open** issue with that title already exists, add a comment instead of opening another. Use `gh` with `GH_TOKEN: ${{ github.token }}`.
   - When everything passes and an open `uptime` issue exists, comment "Back up at <time IST>" and close it.
   - Pin `actions/checkout` by full commit SHA the same way `ci.yml` does (copy the exact `uses:` line from `ci.yml`); no other third-party actions.
2. **Admin smoke test after a Vercel deploy:** add a job (in `uptime.yml` or a new `admin-deploy-smoke.yml`) on `deployment_status` where `github.event.deployment_status.state == 'success'` and `github.event.deployment.environment == 'Production'`: fetch `github.event.deployment_status.target_url` + `/login` and fail if not 200. Preview deployments are ignored.
3. Keep the scripts readable: one small bash function `check <name> <url> <expect>` reused by every check rather than five copies.
4. Add a short section "Uptime checks" to `docs/ci-cd.md`: what runs, how often, where failures show up (issues labelled `uptime`), how to run it by hand.

## Rules
- Work only in this worktree. The repository is public: no secrets, tokens or private URLs in the files. Only the public addresses above.
- Least privilege (`ci.yml` sets `permissions` per job; follow that).
- You can't run commands. Claude will lint the YAML (`actionlint`) and run it with `workflow_dispatch` after merge.

## Done when
`actionlint` passes on both workflows, `docs/ci-cd.md` updated, and `docs/gemini-tasks/G12-uptime-checks-notes.md` written (what each check does, how to silence it if a service is intentionally down). List the files you changed at the end.
