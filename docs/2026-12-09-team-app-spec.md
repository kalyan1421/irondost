# IronDost Admin app (iOS + Android) — spec (PRD) v2

Date: 9 Dec 2026 · v2 after owner feedback · Build plan: `docs/2026-12-09-team-app-build-plan.md`

**Owner decisions (9 Dec):** one app, **one role: admin**. No separate partner routes, no partner login, **no job
offers**. The admin does every update on an order, including every pickup and delivery step, from the app. The partner
website (partner.irondost.in) is not needed.

## 1. Problem

- The shop is run from the web admin (`apps/admin`, 25 screens). On a phone, out at a pickup or delivery, it is hard to
  use: tables, small buttons, no push alerts.
- Pickup and delivery steps (picked up, at workshop, out for delivery, delivered with code, proof photo, cash/UPI) live
  in a second product, the partner website, with its own login and job-offer flow the shop does not want.
- Result: two tools for one small team, and steps done late or skipped.

## 2. Goals

| # | Goal | Measure |
|---|---|---|
| G1 | Run the whole shop from the phone | In a 1-week trial every daily task (new order, items, every status step, payment, dues, issue reply) is done in the app, no laptop |
| G2 | One tool | Partner website switched off; 0 logins to it after launch |
| G3 | Steps recorded on time | 95% of pickups/deliveries marked within 10 min of happening (status timestamps vs. call/visit time in the trial) |
| G4 | Owner never misses a new order or issue | Push alert within 1 min for new order, new issue, payment to confirm |
| G5 | Quality | Crash-free sessions ≥ 99.5%; every screen has widget tests; end-to-end flow (create → pick up → workshop → deliver → paid) passes on iOS and Android |

## 3. Non-goals

- **No roles inside the app.** Every signed-in staff member sees the same app. (The API still checks roles; non-admin numbers cannot sign in.)
- **No partner features as a separate area**: no partner login, no job offers, no accept/reject, no online/offline switch, no partner location tracking.
- **No AI features** (owner rule).
- **No offline queue.** Clear "no connection" state and retry; no edits stored offline.
- **Web admin is not deleted** in v1 (it keeps working for desk use; nothing new is built there).

## 4. User

One user type: **shop admin** — two accounts, both SUPER_ADMIN. Bottom bar:

**Today** · **Orders** · **New order** · **More** · **Me**

- **Today** — work board in time order: to pick up, at workshop, ready to deliver, out for delivery; plus alerts
  (payments to confirm, open issues, dues). Each card has Call, Directions and the next-step button.
- **Orders** — list, search, filters, order detail with every action.
- **More** — customers, payments, dues, issues, catalogue & prices, promotions, banners, campaigns, referrals, insights,
  outside-area requests, notification log, settings, staff, app versions, audit log.

## 5. User stories

1. As the admin, I want a push alert for each new order, new issue and payment to confirm, so I act at once.
2. As the admin, I want today's pickups and deliveries in time order with Call and Directions, so I can plan the day.
3. As the admin at the customer's door, I want one big next-step button (Picked up → At workshop → Out for delivery → Delivered), so steps are quick and in order.
4. At pickup, I want to take photos of the clothes and edit the items list, so the order and price are right.
5. At delivery, I want to enter the customer's 4-digit code (or give a reason if they can't), take a proof photo, and record cash or UPI, so the order closes paid.
6. As the admin, I want to create an order for a walk-in or phone customer, with their address.
7. As the admin, I want to edit items and prices, cancel, refund, waive dues and deliver with dues, as in the web admin.
8. As the admin, I want to confirm or reject UPI payments and see who owes money.
9. As the admin, I want to reply to and resolve customer issues.
10. As the admin, I want to change prices, promotions, banners, campaigns and settings from the phone.
11. As the owner (super admin), I want to add/remove staff, manage app versions and read the audit log.
12. Edge: no network mid-step → clear retry, never a double submit (use the order revision).
13. Edge: a staff number that is removed is signed out at its next request.

## 6. Requirements

### P0 — must ship

| ID | Requirement | Acceptance |
|---|---|---|
| R1 | Flutter app `apps/admin_app` (iOS + Android), same stack as the customer app (Riverpod, go_router, dio, firebase_auth, socket_io_client), shared design tokens, English only | Builds on both; flavours staging and prod |
| R2 | Phone OTP sign-in; only ADMIN / SUPER_ADMIN accepted; one shell for all | A customer or old partner number gets "This number is not staff" |
| R3 | Generated API client from `packages/contracts/openapi.json` | `gen:api` in CI, no hand-written DTOs |
| R4 | Live updates (Socket.IO `order.updated`) and push (FCM/APNs) to admin phones | Board refreshes without pull; alert arrives with app closed |
| R5 | Today board with Call, Directions, next-step button | Every status step reachable in ≤ 2 taps from Today |
| R6 | **Delivery steps by admin**: picked up (with pickup photos + items edit), at workshop, out for delivery, delivered (code or reason, proof photo, cash or UPI at the door) | Same rules as the partner flow today (pay-after-delivery G26–G29, dues) |
| R7 | Orders list, filters, search, order detail with all web admin actions; New order | Parity checklist against `apps/admin/src/app/(app)/orders/*` |
| R8 | Payments + UPI confirm, dues, issues, customers | Parity checklists |
| R9 | Catalogue, promotions, banners, campaigns, referrals, insights, outside-area, notification log, settings, staff, app versions, audit | Parity checklists; super-admin-only actions show the API's message if an ADMIN tries |
| R10 | Crashlytics, analytics events, update prompt (reuse customer G10) | |
| R11 | Tests: unit + widget for every screen, golden tests for Today and Order detail, integration test for the full order flow | CI green; ≥ 80% coverage on `lib/` logic |

**API changes needed (task G31)** — today these exist only on the partner (DRIVER) endpoints:

- Admin can mark **picked up / at workshop / out for delivery** on any order **without assigning a partner first**
  (today PENDING → PICKED_UP needs PICKUP_ASSIGNED; the admin becomes the actor).
- Admin **pickup photos** and **delivery proof photos** (photoKeys on the admin status call, admin upload prefix).
- Admin **UPI at the door** (today `POST …/upi-shop` is DRIVER only) — or record it as an already-confirmed UPI payment.
- Push tokens for admin devices; `ClientApp.ADMIN_APP` for sessions and version checks.
- Partner-only parts (offers, partner cash handover) stay in the API untouched but unused.

### P1 — fast follow

Biometric unlock; route map of today's stops; share order slip (PDF); Shorebird code push for this app.

### P2 — later

Offline queue; workshop checklist screen.

## 7. Success metrics

- Week 1–2: owner + staff use the app daily (100%); 0 partner-website logins; crash-free ≥ 99.5%; push delivered ≤ 1 min.
- Month 1: missed pickups (issues of type MISSED_PICKUP) −50%; median order time (created → delivered) down vs. the 2 weeks before.

## 8. Decided by the owner (9 Dec)

| Question | Answer |
|---|---|
| Store name | **IronDost Admin** |
| Store listing | **Public** in the App Store and Play Store |
| Staff accounts | **2 accounts only, both SUPER_ADMIN** |
| Old partner screens (Delivery partners, Cash handovers, Dispatch) | **Removed** — not in the app; removed from the web admin too |
| Partner website (partner.irondost.in, `apps/partner`) | **Deleted** — task G40, after the admin app can do every delivery step (so deliveries never stop) |
| Dispatch | Settings → dispatch mode **MANUAL** (no partner offers are sent) |

## 9. Timeline (about 5 weeks)

1. **Foundation** (week 1): app shell, sign-in, API client, realtime, push, CI; API changes (G31)
2. **Run the day** (week 2): Today board, order detail, all delivery steps, payments at the door
3. **Orders & money** (week 3): orders list, new order, payments, dues, issues, customers
4. **Everything else** (week 4): catalogue, marketing screens, settings, staff, app versions, audit
5. **Release** (week 5): full-flow tests on both phones, TestFlight + Play internal, 1-week owner trial, switch off partner website
