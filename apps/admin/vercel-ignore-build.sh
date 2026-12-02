#!/usr/bin/env bash
# Vercel "Ignored Build Step" for the admin (Project → Settings → Git → Ignored Build Step → Custom:
#   bash vercel-ignore-build.sh
# with the project's root directory set to apps/admin).
#
# Vercel's contract: exit 0 = SKIP this build, exit 1 = BUILD it.
#
# Production builds (VERCEL_ENV=production, i.e. pushes to main) wait for the CI workflow's admin job on the same commit
# and build only if it succeeded. Preview builds always build: they never reach admin.irondost.in.
# It fails closed: if GitHub cannot be asked (rate limit, outage) or the job does not finish in time, production is
# not rebuilt and the previous deployment stays live. Redeploy from the Vercel dashboard once CI is green.
#
# Optional Vercel env var GITHUB_CHECKS_TOKEN: a fine-grained, read-only token for this repository ("Checks: read"
# is enough). Without it the GitHub API allows 60 unauthenticated requests an hour per IP, shared with other builds.
set -u

if [ "${VERCEL_ENV:-}" != "production" ]; then
  echo "Preview build (${VERCEL_ENV:-unknown}): building without waiting for CI."
  exit 1
fi

owner="${VERCEL_GIT_REPO_OWNER:-}"
repo="${VERCEL_GIT_REPO_SLUG:-}"
sha="${VERCEL_GIT_COMMIT_SHA:-}"
if [ -z "$owner" ] || [ -z "$repo" ] || [ -z "$sha" ]; then
  echo "Missing VERCEL_GIT_* variables; cannot look up CI. Skipping the production build."
  exit 0
fi

check_name="Admin (typed client, typecheck, lint, tests, build)" # the admin job's name in .github/workflows/ci.yml
url="https://api.github.com/repos/$owner/$repo/commits/$sha/check-runs?check_name=$(node -p 'encodeURIComponent(process.argv[1])' "$check_name")"
auth=()
[ -n "${GITHUB_CHECKS_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_CHECKS_TOKEN")

deadline=$(( $(date +%s) + ${CI_WAIT_SECONDS:-900} ))
while [ "$(date +%s)" -lt "$deadline" ]; do
  body=$(curl --silent --fail --max-time 20 -H "Accept: application/vnd.github+json" ${auth[@]+"${auth[@]}"} "$url") || body=
  if [ -z "$body" ]; then
    echo "GitHub API did not answer; retrying."
  else
    # The latest run of the check on this commit: "<status> <conclusion>".
    state=$(printf '%s' "$body" | node -e '
      let s = ""; process.stdin.on("data", d => (s += d)).on("end", () => {
        const runs = (JSON.parse(s).check_runs || []).sort((a, b) => (b.started_at || "").localeCompare(a.started_at || ""));
        const r = runs[0];
        console.log(r ? `${r.status} ${r.conclusion || "-"}` : "none -");
      });')
    echo "CI admin job on ${sha:0:7}: $state"
    case "$state" in
      "completed success") echo "CI passed: building production."; exit 1 ;;
      completed*) echo "CI admin job did not pass: skipping the production build."; exit 0 ;;
    esac
  fi
  sleep 30
done

echo "CI admin job did not finish in time: skipping the production build."
exit 0
