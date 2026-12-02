# Load tests (k6)

`customer-flow.js` simulates customers: open the app, browse prices, quote a basket, check pickup and delivery slots, and about 1 in 5 place a cash order. Three stages of 2 minutes: 10, 25 and 50 customers at once. Each simulated customer has its own dev sign-in number and its own `X-Forwarded-For` IP, so per-IP rate limits behave as they do for real customers.

**Never run it against the live API.** It needs `AUTH_DEV_BYPASS=true`, which production refuses.

## Run against a staging API on this Mac with Render's free limits

1. Put a staging database URL in `apps/api/.env.staging` (git-ignored; use Supabase's **session pooler** address, IPv4) with `NODE_ENV=test`, `AUTH_DEV_BYPASS=true`, `PORT=4020`.
2. Migrate and load data: `prisma migrate deploy`, `prisma/seed.ts` with a test `SEED_SUPER_ADMIN_PHONE`, the rate card (`scripts/rate-card-sql.mjs`), and a service area in `business_settings`.
3. Build and run with the free plan's limits:
   ```bash
   docker build -f apps/api/Dockerfile -t irondost-api:staging .
   docker run -d --name irondost-staging --cpus=0.1 --memory=512m -p 4020:4020 \
     --env-file apps/api/.env.staging -e JOBS_POLL_SECONDS=60 -e TRUST_PROXY_HOPS=1 irondost-api:staging
   ```
   Start-up takes 75–100 s on 0.1 CPU; wait for `/v1/health`.
4. `k6 run -e BASE=http://localhost:4020 apps/api/load-tests/customer-flow.js`

Thresholds: p95 under 2 s and errors under 1% per stage. On 2 Dec 2026 the free plan met the error target but not p95 above about 10 users, because 0.1 CPU is the limit (see the Build and Audit page).
