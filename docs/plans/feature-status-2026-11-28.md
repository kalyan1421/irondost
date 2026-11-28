# IronDost feature status — 28 November 2026

Checked against the code on `claude/determined-kalam-a325dc` (customer 2.1.0+105), not just the plans' own claims.
Sources: customer-app-plan, laundry-first-plan, customer-app-ui-refresh, customer-app-release,
review-2026-11-14 (FEATURES-PLAN, CUSTOMER-UI-PLAN, AREA-AND-ORDER-RULES-PLAN, FIXES, RELEASE-CHECKLIST, features.csv),
design critiques, and the 28 Nov iPhone audit. Owner decisions for what comes next are in
[release-2.2-plan.md](release-2.2-plan.md).

## Done

| Area | Feature |
|---|---|
| App | v1 scope: OTP and Google sign-in, addresses with map pin, catalogue, basket, time windows, Razorpay or cash on delivery, tracking, inbox, account, account deletion |
| App | Price-change approval; order problem reports with photos; reschedule pickup (2 changes) |
| App | Outside-area "Tell me when you're here"; ₹30 travel charge with an "add ₹X more" nudge; window "Full" capacity |
| App | Care note with 3 photos and laundry chips; laundry-first Home, booking and Welcome |
| App | UI refresh: Basket tab, service tiles, SVG artwork; checkout contact row; summary above payment |
| App (2.1.0) | WhatsApp help; store rating prompt; first-pickup checklist; Firebase Analytics funnel and Play install referrer; App Links / Universal Links (/get, /offers, /o, /r); illustrated order stages; campaign push links and images in the inbox |
| Admin | Payments ledger and CSV export; undelivered-push alerts; issue queue with ownership and remedy; outside-area page; check-address tool; phone-order override reason; "Checked by hand · ready" step |
| API | Trust core, reschedule, travel, area and care-note migrations (up to `20261117120000_care_notes`) |
| Website | Laundry-first hero, /laundry, prices; 3 laundry blog posts; llms.txt |

## In progress (now)

| Work | Where |
|---|---|
| 28 Nov audit fixes, phases 1–3 (missed pickup, headers, footers, Help padding, section gaps, consistency, checklist and stage polish) | 3 agents on separate branches, then merged here |
| Admin notification centre (segmented campaign pushes) | parallel session (API + admin) |
| Website `/get`, `/r`, `/o` fallbacks and `.well-known` files | parallel session (web) |

## Partial

| Feature | What's left |
|---|---|
| Deep links | Owner adds the Android `assetlinks.json` SHA-256 (Play Console → App signing) and turns on Associated Domains for the App ID |
| Funnel analytics | Server-side funnel and admin page (insights); privacy policy and Play Data safety updates |
| Wash/dry sub-step pushes | Needs sub-steps recorded (wash batch log) |
| Missed-pickup state | Helper exists; the UI is being wired by the audit-fix agents |

## Pending

| Area | Feature | 2.2? |
|---|---|---|
| App + API | Referral reward: ₹50 off for the friend, ₹50 code for the referrer after the friend's first delivery; personal code and "Invite friends"; code sent at checkout | Yes |
| App + API + Admin | In-app order rating (1–5★, ≤3★ opens Report a problem, admin averages) | Yes |
| App | Crashlytics | Yes |
| API + Admin + App | Turnaround per service (ironing 20 h, laundry 48 h, dry clean 72 h) | Yes |
| Admin + App | Pickup count and photos (intake receipt) | Yes |
| App | Share or download the receipt | Yes |
| App + API | Notification settings (offers on/off) | Yes |
| App | Telugu translation | Yes |
| Admin | Insights: repeat/lapsed, on-time rate, orders by locality, funnel | Yes |
| App (iOS) | Notification Service Extension for campaign images | Yes (owner creates the target) |
| Admin data | ₹50 off ₹200+ first-order promo; support number 79934 34932 + support email | Yes (owner) |
| App | Prices before sign-in | No (not chosen) |
| Ops | Partner app | No (admin on the phone for now) |
| Admin | Wash batch / machine log; partner cash settlement; staff roles; catalogue import | Later |
| App | Hindi; express service, narrow windows, return address, repeat pickups, live map, wallet, subscriptions, B2B | Later / deferred |
| Website | Neighbourhood pages | Later |
| Store/marketing | Laundry category order and Wash & Fold prices; store listing text and laundry screenshots; Google Business Profile; Instagram push; WhatsApp broadcast | Owner |

## Release gates still open (from the release checklist)

Production database backup and a migration rehearsal; APNs production key; live Razorpay keys and webhook; Maps release SHA-1;
TalkBack/VoiceOver pass; policy review; dependency hardening (16 high findings, not re-checked).

## Ops

Order ID001001 (pickup 4 Nov, still "Booked") is a test order: cancel it in admin; no refund needed.
