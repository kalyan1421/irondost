# IronDost Partner

The web app for IronDost delivery partners, at **https://partner.irondost.in**. A partner signs in with their mobile
number and an SMS code, goes online, accepts jobs, and marks each pickup and delivery done. It is mobile-first, works
in English and Telugu, and can be added to the home screen, where it opens like an app.

It is its own Next.js app: partners never download admin code. Plan: `docs/2026-11-30-partner-web-app-plan.md`.

## Screens

| Screen | Route | What it does |
|---|---|---|
| Sign in | `/sign-in` | Mobile number (+91, 10 digits starting 6–9) → 6-digit SMS code → `POST /v1/auth/session { app: "PARTNER" }` |
| Today | `/` | Online / Offline switch, new job offers, then **Pickups** and **Deliveries** in time order |
| New job | overlay | Full-screen card with Accept / Reject and a countdown, a sound and a vibration |
| Order | `/order?id=…` | Customer, Call, address, Directions, instructions, items, payment, and one big button for the next step |
| Done | `/done` | Jobs and cash collected on a day (to hand over at the shop), and recent orders |
| Me | `/me` | Name, phone, language, the shop's support number, sign out |

Next step on an order: Picked up → Dropped at workshop → (workshop) → Out for delivery → Delivered. Delivered asks for
the customer's 4-digit code, then "Cash collected ₹X?" when money is due. **Partners never count items at pickup**
(owner rule): the workshop checks the pieces in admin.

## Run it locally

The API must be running (see the repo README) with `AUTH_DEV_BYPASS=true`, and `http://localhost:3003` in its
`CORS_ORIGINS`.

```bash
cp .env.example .env.local            # set NEXT_PUBLIC_AUTH_DEV_BYPASS=true to sign in without SMS
pnpm --filter @laundry/partner dev    # http://localhost:3003
```

Sign in with a partner's number added in admin → *Delivery partners* (`pnpm --filter @laundry/api demo` creates some).
Location needs `localhost` or HTTPS; on a phone on the same Wi-Fi, use Chrome's remote debugging port forwarding.

Checks (the same ones CI runs):

```bash
pnpm --filter @laundry/partner gen:api     # types from packages/contracts/openapi.json; commit any change
pnpm --filter @laundry/partner typecheck
pnpm --filter @laundry/partner lint
pnpm --filter @laundry/partner test        # vitest: next-step logic, sections, money/dates, error messages
pnpm --filter @laundry/partner build       # static export to out/
```

## Environment

All variables are `NEXT_PUBLIC_*` and are baked in at build time (it is a static site). Put them in `.env.local` for
development and `.env.production` for a deploy build; both are gitignored. See `.env.example`.

| Variable | Value |
|---|---|
| `NEXT_PUBLIC_API_URL` | The API, no trailing slash (production: the same URL the admin uses) |
| `NEXT_PUBLIC_FIREBASE_API_KEY`, `_AUTH_DOMAIN`, `_PROJECT_ID`, `_APP_ID` | The same Firebase project and web app as the admin |
| `NEXT_PUBLIC_AUTH_DEV_BYPASS` | `true` only on a developer machine |

## How it is built

| Concern | Choice |
|---|---|
| Hosting | Static export (`output: "export"`): plain files in `out/` on Firebase Hosting. No server code, no route handlers, no middleware; the order page takes `?id=` instead of a dynamic segment. |
| Sign-in | Firebase phone OTP with invisible reCAPTCHA, as in the admin (`src/lib/auth`). Firebase keeps the partner signed in on the phone. |
| API | `src/lib/api/partner-api.ts`: one typed function per call, Bearer Firebase ID token, errors as `ApiError` with the API's `code`. Types come from the generated `schema.d.ts`; fields not in the contract yet are in `pending-types.ts`. |
| Live updates | Socket.IO at `/v1/realtime` (token in the handshake). `offer.created`, `offer.closed` and `order.updated` refresh the lists they affect; while the socket is down, lists poll every 30 s. |
| Location | While online and the page is visible, `PUT /v1/driver/location` every 60 s. A web page cannot send it in the background; admin shows "Stale location". |
| Words | `src/i18n/en.ts` and `te.ts`, one dictionary per language (a test checks they have the same keys). The choice is saved on the phone. |
| Formatting | `src/lib/format.ts`: paise → "₹1,250", dates and times in IST. |
| Design | Light theme from `packages/design-tokens` (royal `#1F4FD1` primary); logo and icons copied from `packages/brand`. Every touch target is at least 48 px. |
| Install | `src/app/manifest.ts` (name "IronDost Partner", short name "Partner", standalone) and `public/sw.js`, which caches the app shell only, never API responses. |

When the API's new partner fields ship in `packages/contracts/openapi.json`, run `gen:api` and delete what
`src/lib/api/pending-types.ts` says to delete.

## Deploy (Firebase Hosting)

The site is `irondost-partner`, a second Hosting site in the `irondost-app` Firebase project (the website is the
`irondost-app` site). CI only checks this app; deploys are run by hand from this folder:

```bash
cp .env.example .env.production   # fill in the production values once
pnpm --filter @laundry/partner run deploy   # next build && firebase deploy --only hosting --project irondost-app
```

(`run` matters: plain `pnpm deploy` is a different, built-in pnpm command.)

One-time setup:

1. **Create the site**: Firebase console → Hosting → *Add another site* → `irondost-partner`
   (or `firebase hosting:sites:create irondost-partner --project irondost-app`). It is served at
   `https://irondost-partner.web.app` straight away.
2. **Custom domain**: Hosting → `irondost-partner` → *Add custom domain* → `partner.irondost.in`. Add the DNS records
   Firebase shows (TXT to verify, then A records, or the CNAME it offers) at the domain registrar for `irondost.in`.
   The certificate follows within a few hours.
3. **Sign-in domain**: Firebase console → Authentication → Settings → *Authorized domains* → add
   `partner.irondost.in` (and `irondost-partner.web.app` to test there). Phone sign-in fails on a domain not listed.
4. **API**: add `https://partner.irondost.in` (and `https://irondost-partner.web.app`) to the API's `CORS_ORIGINS`
   (`render.yaml`), and redeploy the API.

`firebase.json` serves pages with `no-cache` (so a new deploy shows at once), `/_next/static` for a year (the files are
content-hashed), and allows location for this site only (`Permissions-Policy: geolocation=(self)`). After a deploy,
partners get the new version the next time they open the app.
