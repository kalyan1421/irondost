# Tasks

## Active

- [ ] **Admin app (Flutter, iOS + Android): one admin role does everything, incl. all pickup and delivery steps** - no partner login, no job offers
  - Spec: docs/2026-12-09-team-app-spec.md · Plan: docs/2026-12-09-team-app-build-plan.md
  - Gemini codes, Claude briefs, tests, reviews, rates (gemini-dashboard/ratings.json)
- [x] **G30: scaffold apps/admin_app** - merged #72 (9 Dec), English only, rated 5·5·4
- [x] **G31: API: admin does every delivery step, proof photos, UPI at door** - week 1, merged #73 (9 Dec), rated 5·4·5
- [x] **G32: sign-in, shell, API client, realtime, push** - week 1 - merged #74 (9 Dec); needs APNs key for admin iOS app
- [x] **G33 + G34: Today board, order detail, all delivery steps** - G33 merged #75 (10 Dec); G34 merged #76 (pickup + delivery with photos; API now accepts the pickup count on PENDING orders). Follow-up: deliver-with-dues can't save proof photos - fixed in PR #91 (API takes photoKeys, app sends them; 11 Dec)
- [x] **G35 + G36: orders, new order, payments, dues, issues, customers** - G35 merged #77, G36 merged #78 (10 Dec). G36 also fixed the iOS keyboard not closing on tap outside
- [x] **G37 + G38: catalogue, marketing, settings, staff, audit** - week 4 - G37 merged #79, G38 merged #80 (10 Dec)
- [ ] **G39: full-flow tests, public App Store + Play release** - week 5 - code merged #81 (10 Dec): goldens, on-device flows, Play signing, store copy. Store upload waits for owner (reviewer account, public vs unlisted)
- [x] **G40: delete partner website + old partner screens, retire partner API** - merged #82 (10 Dec), API live without partner endpoints. Firebase site irondost-partner + partner.irondost.in domains deleted 10 Dec. Owner: remove partner DNS records at the registrar; drop partner origins from Render CORS_ORIGINS if set
- [x] **G41: customer 2.4.3: Sign in with Apple + Google on iPhone (phone needed before first order), team wording instead of partner (en+te), cached item photos** - merged #85 (10 Dec). Firebase Apple provider enabled for com.irondost.customer. Sign-in placement fix merged #86. 2.4.3+114 built 10 Dec: iOS uploaded to App Store Connect, Android .aab built + Shorebird release + Crashlytics symbols. Owner: upload the .aab in Play Console, attach iOS 114 to 2.4.3 and submit; test a real Apple and Google sign-in
- [x] **Customer design audit (docs/2026-12-10-customer-design-audit.md)** - Phase 1 + F1/F5 merged #87, Phase 2 merged #88 (10 Dec). Phase 3 merged #89 (11 Dec; also moved the plain pushed screens onto the tab background in dark mode). F2 ("our team" in customer pushes, live on the API) + F3 (FAQ times per service) merged #90 (11 Dec). Shorebird patch 2 of 2.4.3+114 (Phases 1–3 + F3, release icons kept; branch patch/2.4.3-114-p2) promoted to **stable** on Android and iOS 11 Dec, not previewed on a phone first; roll back with `shorebird patches rollback --release-version=2.4.3+114 --patch-number=2` if needed. iOS patches on this release share only ~48% of Dart code with the build (patch 1 the same), so part runs in the interpreter; check the next store build's link percentage. Owner: F4, set the support email in admin → Settings to irondost5@gmail.com (production shows a personal address); have the new Telugu FAQ line checked; new icons need the next store build
- [x] **Folder cleanup: agent worktrees in Code/ removed, merged branches deleted** - 2026-12-14. Patch states tagged `customer-2.4.3+114-patch1` / `-patch2`; patch 2 build files (aab, ipa, xcarchive, mapping, Dart symbols) kept in `_Archive/Irondost-release-artifacts/customer-2.4.3+114/`. The 10 Dec iOS store-build archive was lost with worktree irondost-g40

## Waiting On

- [ ] **Confirm the live catalogue prices** - for owner; production catalogue equals the repo's placeholder seed
  - Correcting them later would reprice any order whose items are edited, until B1 ships
- [ ] **Choose the response clock and the approval window** - for owner; placeholders are 4 hours and 12 hours
  - Customers will see these as promises
- [ ] **Go-ahead to run the balanced review sample (E1 to E6)** - for owner; plan in replica/plans/entrepreneur-plan.md
- [ ] **Fix the store-listing wording** - for owner; "Available in Hyderabad" and the unreleased iOS subtitle "in a day" (replica/brand.md)
- [ ] **Run trademark and handle searches for IronDost** - for owner or a trademark lawyer

## Someday

- [ ] **Wallet and referral rewards** - parked until an accountant decides the rules; tested ledger schema is on file
- [ ] **WhatsApp: click-to-chat link now, official API later** - quick win, no database change
- [ ] **Public price list and neighbourhood pages on the website** - small, high trust value
- [ ] **Telugu and Hindi** - fonts and catalogue translations first

## Done

- [x] ~~Competitor study: top competitors, design teardown, parity, fix plan, architecture, tested schema~~ (2026-11-07) - replica/README.md
- [x] ~~Next.js upgraded 16.3.8 to 16.4.5 in admin and web; critical advisories 2 to 0~~ (2026-11-07) - replica/plans/decisions.md
- [x] ~~Scope decisions recorded: Trust core first, Flutter partner app, wallet parked, balance the review sample~~ (2026-11-07)
- [x] ~~Backend, build and review-research plans written~~ (2026-11-07) - replica/plans/
- [x] ~~Trust core B0 to B4: updateItems tests, quoted prices, price-change approval, customer uploads, problem reports~~ (verified in code 2026-12-09)
- [x] ~~Partner web app (partner.irondost.in)~~ (PR, Nov 30) - to be replaced by the Team app
- [x] ~~Customer 2.4.2: guest browsing, home refresh, two-step booking~~ (2026-12-05) - PR #57
- [x] ~~Pay after delivery G26 to G29~~ (2026-12-05) - PR #58
- [x] ~~Delivery G9, order emails G8, pickup photos G7, update prompt G10, uptime G12, golden tests G13~~ (2026-12-02/03)
- [x] ~~Crashlytics and analytics in the customer app~~ (release 2.2)
- [x] ~~Minimum order ₹200, free pickup~~ (2026-12-05)
- [x] ~~Admin app decisions: IronDost Admin, public listing, 2 super admin accounts, partner screens + website removed~~ (2026-12-09)
