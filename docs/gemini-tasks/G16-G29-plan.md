# Plan: G16–G29 (OTP without Firebase SMS, Cashfree, pay after delivery)

Source: report `reports/SMS payments and COD for IronDost.md` (5 Dec 2026) and the Build and Audit page ("OTP, payments and pay after delivery"). Owner decisions 5 Dec 2026: WhatsApp-first login codes with VerifyNow SMS backup (no DLT), Cashfree as an individual with Razorpay kept as fallback, pay-after-delivery with cash or UPI at the door, no COD fee. G14 and G15 (home refresh, two-step booking) are done.

Order and dependencies. A task starts only when everything it depends on is merged.

| Task | Area | Depends on | Needs from owner | Ships as |
|---|---|---|---|---|
| **G28** dues rules, reminders, receipts, overrides, rider cash cap, shop-QR payments | API | none | nothing | API deploy |
| **G26** partner "Collect payment" screen, cash held and cap | Partner PWA | G28 | nothing | PWA deploy |
| **G27** customer "Pay after delivery", dues banner and block, receipt | Customer app | G28 | nothing | Shorebird patch |
| **G29** dues list, cash held, shortages, payment mix | Admin | G28 | nothing | admin deploy |
| **G25** per-order Cashfree payment link, webhook, status endpoint; partner QR from the link | API + Partner | G21–G24 | Cashfree account | API + PWA deploy |
| **G16** OTP module: WhatsApp then SMS fallback, API checks code, mints Firebase custom token, App Review test number, abuse limits | API | none | Meta WhatsApp number + template, VerifyNow key | API deploy |
| **G17** customer login switched to API OTP (no native plugin, so a patch) | Customer | G16 | — | Shorebird patch |
| **G18** partner and admin login switched | Partner, Admin | G16 | — | PWA deploys |
| **G19** admin channel settings and kill switch back to Firebase | Admin + API | G16 | — | deploy |
| **G20** remove Firebase phone auth after 30 stable days | all | G17–G19 | — | store release |
| **G21** migration: CASHFREE provider, generic provider id columns | API | none | — | API deploy |
| **G22** Cashfree adapter, webhook, re-check job | API | G21 | Cashfree keys | API deploy |
| **G23** Cashfree SDK in the customer app (native code: needs a store build, e.g. 2.5.0) | Customer | G22 | — | store release |
| **G24** admin gateway switch (Razorpay / Cashfree) | Admin + API | G22 | — | deploy |

Build now, with no outside accounts: **G28 → (G26, G27, G29 in parallel)**. Build later when the owner's accounts exist: G16–G25.

## Rules for every task (house rules)
- One git worktree and branch per task, based on the current default line; Claude reviews. Gemini's quota was out on 5 Dec 2026, so Claude writes the code until the owner says to go back.
- Money is integer paise. IST for "today". Public repo: test data only (example.com, +91 90000 0000x).
- Prisma migrations are created against a throwaway local database, never `laundry_v2_dev` beyond its own dev use, never a remote database. Regenerate `packages/contracts/openapi.json`, admin/partner `gen:api` and the customer Dart client after API changes.
- Strings: customer `app_en.arb` + `app_te.arb` (Telugu marked for review), partner `en.ts` + `te.ts`.
- Tests alongside every change. Notes file per task: `docs/gemini-tasks/G<n>-…-notes.md`.
