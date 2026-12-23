# IronDost website

The public site for IronDost: what the service is, how it works, support, and the pages the app stores require
(privacy policy, terms, cancellation and refunds, how to delete your account). Next.js App Router, Tailwind 4, no database and no
client-side JavaScript beyond what Next ships and the Google tag (see Analytics): every page is built once and served as static files.

```bash
pnpm --filter @laundry/web dev      # http://localhost:3002
pnpm --filter @laundry/web build    # production build
pnpm --filter @laundry/web lint
pnpm --filter @laundry/web test
pnpm --filter @laundry/web typecheck
```

## Pages

| Path | What it is |
|---|---|
| `/` | Home: hero with the app, how it works, services, tracking and offers, service area, questions, download |
| `/support` | Call and email, and what to have ready |
| `/privacy`, `/terms`, `/cancellation` | The policies, from `packages/legal/legal.json` (same text as the app) |
| `/delete-account` | How to delete an account in the app or by asking us (required by Google Play) |
| `/sitemap.xml`, `/robots.txt` | Generated |

`/privacy`, `/terms` and `/cancellation` keep the paths the previous site used, so existing store listings still work.

## Settings

Copy `.env.example` to `.env.local`.

| Variable | Meaning |
|---|---|
| `NEXT_PUBLIC_SITE_URL` | The public address. Used for link previews, canonical links and the sitemap. Set it in production. |
| `NEXT_PUBLIC_PLAY_STORE_URL` | Defaults to the live `com.irondost.customer` Play listing. |
| `NEXT_PUBLIC_APP_STORE_URL` | Defaults to the live App Store listing (id 6819166862). Set it to an empty value to show "iPhone: coming soon". |
| `NEXT_PUBLIC_GA_ID` | Google Analytics measurement ID. Production builds default to the website's stream (`G-X6TM4CTCX8`), `next dev` to none. Set it to an empty value to load no analytics. |

The phone number, email and company name are in `src/lib/site.ts`.

## Analytics

`src/components/site-analytics.tsx` loads the Google tag and reports to the same Google Analytics property as the apps
(Firebase project `irondost-app`, web app "IronDost Website"). It sends:

| Event | When | Extra |
|---|---|---|
| `page_view` | Every page, including moves between pages without a reload | |
| `play_store_tap` | A Google Play link is tapped | `install_source` and `install_campaign`, from the link's install referrer |
| `app_store_tap` | An App Store link is tapped | |
| `whatsapp_tap` | A `wa.me` link is tapped | |

- Any new store or WhatsApp link is counted by its address (`src/lib/analytics.ts`); nothing to add on the page.
- The site sends page views for moves between pages itself, so the stream does not need Enhanced measurement → Page views →
  **Page changes based on browser history events**. With it on, nothing was counted twice in testing (December 2026).
- The tag is never loaded on `/r/<code>` and `/o/<id>`: those addresses hold an invite code (part of a friend's name) and an
  order number. `/app` (the QR code page) sends phones straight to the store and is not counted either.
- Advertising features are off, and visitors in the EEA, the UK and Switzerland get no analytics cookies. The privacy policy
  says how this works: change it in the same release as the tag.

## Content you will change

- **Policy text:** edit `packages/legal/legal.json` only (see its README), then run `dart run tool/gen_legal.dart` in `apps/customer`.
  The text needs review by whoever is responsible for the business before release.
- **Screenshots** in `public/screens` are the app's own, resized to 540 px wide from `apps/customer/store/ios`.
  Replace them when the app's look changes.
- **Logos and icons** come from `packages/brand`. After rebuilding the brand, copy `logo/svg/irondost-logo.svg`,
  `irondost-logo-reverse.svg`, `irondost-mark.svg`, `irondost-logo-tagline.svg` into `public/brand/`, and
  `icons/web/favicon.ico`, `favicon.svg` (as `icon.svg`), `apple-touch-icon.png` (as `apple-icon.png`) and
  `social/og-image-1200x630.png` (as `opengraph-image.png`) into `src/app/`.

## Deleting accounts on request

The delete-account page tells people who cannot open the app to email or call. Staff then open the customer in the admin and use
**Delete account** on the profile card (`DELETE /v1/admin/customers/:id`). It erases the same data as the in-app deletion, refuses while
orders are in progress, and records who did it in the audit log. Check the person is who they say they are before deleting.

## Deploying

The site is a static export (`output: "export"`), so `pnpm build` writes plain files to `out/`. It is served by Firebase Hosting from the
`irondost-app` project (site `irondost-app`, **https://irondost-app.web.app**). `firebase.json` and `.firebaserc` here point at that
project only. Always deploy from this folder, because other Firebase projects on the same machine may be the CLI's default.

```bash
pnpm --filter @laundry/web deploy                                  # builds for https://irondost.in and deploys
SITE_URL=https://irondost-app.web.app pnpm --filter @laundry/web deploy   # only to preview on the Firebase address
```

CI deploys the same way on a push to `main` (`.github/workflows/ci.yml`, `NEXT_PUBLIC_SITE_URL=https://irondost.in`).

`NEXT_PUBLIC_SITE_URL` is baked in at build time (canonical links, link previews, sitemap), so rebuild whenever the address changes.
`irondost.in` is the custom domain on Firebase Hosting; `www.irondost.in` redirects to it (301), so the app declares only the apex
for App Links and Universal Links (`docs/deep-links.md`).

Before launch: review the policy text and confirm the contact details.
