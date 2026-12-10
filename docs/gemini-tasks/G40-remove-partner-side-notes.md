# G40 — Remove the partner side (keep the data) — Notes

Skills used: incremental-implementation, test-driven-development, code-review-and-quality, code-simplification, debugging-and-error-recovery, security-and-hardening, doubt-driven-development, nestjs-best-practices, api-and-interface-design, database-migration, prisma-client-api, supabase-postgres-best-practices, nextjs-app-router-patterns, vercel-react-best-practices, frontend-ui-engineering, ui-typography, ci-cd-and-automation, deprecation-and-migration

## 1. What was removed

### API (`apps/api`)
- **Module wiring (`src/app.module.ts`)**: Dropped `CashModule` and `DriversModule` imports and registrations (`DispatchModule` was already unmounted; `src/drivers/`, `src/dispatch/`, and `src/cash/` were already deleted). Kept `JobsModule`.
- **Domain events (`src/events.ts`)**: Removed `OffersCreated`, `OffersClosed`, `DispatchFailed`, and `CashHandoverDecided` event constants and payload interfaces, unused `CashHandoverStatus` / `DispatchLeg` imports, and `byPartner` from `IntakeRecordedEvent`.
- **Auth (`src/auth/auth.service.ts`, `src/auth/auth.service.spec.ts`)**: Set `APP_ROLES[ClientApp.PARTNER] = []` and rejected empty `APP_ROLES[app]` at the top of `startSession` (and checked `byPhone` active status + role allowance before relinking `firebaseUid`) so every `PARTNER` session attempt — including by a `Role.DRIVER` user — fails with `403 WRONG_APP`.
- **CORS & environment (`src/config/env.ts`, `src/config/env.spec.ts`, `.env.example`)**: Removed `PARTNER_APP_ORIGINS`, `PARTNER_APP_DEV_ORIGIN`, and `withPartnerOrigins`; `CORS_ORIGINS` is now the sole CORS allow-list (deduplicated). Removed partner comments and `http://localhost:3003` from `apps/api/.env.example`.
- **Admin settings & dashboard (`src/admin/admin.dto.ts`, `src/admin/admin.controller.ts`, `src/admin/admin.service.ts`, `src/admin/admin.service.spec.ts`)**:
  - Removed the 9 retired dispatch/partner/cash fields (`dispatchMode`, `singlePartnerId`, `dispatchLeadMinutes`, `dispatchBatchSize`, `offerTimeoutSeconds`, `dispatchRetryMinutes`, `driverMaxActiveLegs`, `driverLocationMaxAgeMinutes`, `cashSoftCapPaise`) from `UpdateSettingsDto` and `BusinessSettingsDto`. Because global `ValidationPipe` runs with `whitelist: true` and `forbidNonWhitelisted: true`, `PATCH /v1/admin/settings` with `{ "dispatchMode": "AUTO" }` returns `400`.
  - Explicitly mapped only the 24 active fields in `toSettingsDto` so historical database columns on `BusinessSettings` do not leak into responses.
  - Removed `SINGLE_PARTNER` / `isActivePartner` validation from `AdminController.updateSettings` and `AdminService`.
  - Removed `Events.DispatchFailed` from `DASHBOARD_EVENTS`, and removed `needsAttention` (`dispatchFailedAt` count) and `driversOnline` (`driverProfile` count) from `DashboardDto` and `AdminService.computeDashboard`.
- **Notifications & push (`src/notifications/notifications.listener.ts`, `src/notifications/release-2-2-copy.ts`, `src/notifications/push.service.ts`, `src/orders/reschedule-copy.ts`)**:
  - Removed `cashHandoverDecided`, `offersCreated`, and `dispatchFailed` handlers and `handoverDecidedCopy` import.
  - Removed partner-targeted notifications in `orderRescheduled` (`partnerRescheduleCopy`) and `statusChanged` (`order_cancelled` to drivers, `task_removed`, `task_assigned`).
  - Simplified `intakeRecorded` to use `intakeCopy` directly and removed unused `pickupPhotosCopy`, `partnerRescheduleCopy`, and `PushMessage.urgent` (`order_offers` Android channel).
  - Kept every customer and admin notification.
- **Orders (`src/orders/order.dto.ts`, `src/orders/orders.service.ts`, `src/orders/admin-orders.controller.ts`, `src/orders/intake.ts`, `src/orders/intake.spec.ts`)**:
  - Removed `PickupPhotosDto`, `AdminOrdersQuery.driverId`, and `AdminOrdersQuery.dispatchFailed` (and their `where` clauses in `OrdersService.adminList`).
  - Removed `Events.OffersClosed` emissions in `reschedule()` and `transition()` (while keeping `tx.dispatchOffer.updateMany` to cancel any historical `PENDING` offer rows in PostgreSQL) and `byPartner` on `Events.IntakeRecorded`.
  - Removed unused `pickupPieceCount` and `canAddPickupPhotos` helpers (and their unit tests in `intake.spec.ts`).
  - Updated the `USE_ASSIGN_ENDPOINT` error text on `AdminOrdersController.changeStatus` so it does not reference the removed `/v1/admin/orders/:id/assign` route.
- **Realtime (`src/realtime/realtime.gateway.ts`, `src/realtime/realtime.gateway.spec.ts`)**: Rejected `Role.DRIVER` socket connections, broadcast order updates only to `[ADMIN_ROOM, userRoom(ref.customerId)]`, and removed driver rooms, `removedDriverId` emits, `onOffers`, and `onOffersClosed`.
- **Uploads, payments & user devices (`src/uploads/uploads.controller.ts`, `src/payments/payments.controller.ts`, `src/payments/payments.module.ts`, `src/payments/payments.service.ts`, `src/users/users.service.ts`, `src/users/users.service.spec.ts`)**:
  - Removed `DriverUploadsController` (`/v1/driver/uploads/pickup-photos`, `/v1/driver/uploads/delivery-photos`).
  - Removed `DriverPaymentsController` (`/v1/driver/orders/:id/payments/upi-shop`), `RecordUpiShopDto`, and `PaymentsService.recordUpiShop`.
  - Stopped querying `prisma.driverProfile` in `UsersService.me()` (always returning `driver: null`) and rejected `Role.DRIVER` / `ClientApp.PARTNER` in `UsersService.registerDevice` with `403 WRONG_APP`.
- **Demo script & E2E tests (`scripts/demo-data.mjs`, `test/app.e2e-spec.ts`)**:
  - Updated `demo-data.mjs` to walk sample orders via `/v1/admin/orders/:id/status` without creating or assigning partners.
  - Added the `describe('partner side retired')` regression suite first in `test/app.e2e-spec.ts` (`GET /v1/driver/tasks` → 404, `GET /v1/admin/drivers` → 404, `GET /v1/admin/cash-handovers` → 404, removed driver upload/payment routes → 404, `PATCH /v1/admin/settings` with `{ dispatchMode: 'AUTO' }` → 400 and retired keys omitted from `GET /v1/admin/settings`, `DRIVER` user starting a `PARTNER` session → `403 WRONG_APP`, and retired partner origins excluded from CORS).
  - Removed partner/driver/cash/offer e2e suites and updated remaining staff pickup/delivery tests to seed any historical `DRIVER` or pending `UPI_SHOP` rows via Prisma instead of deleted endpoints.

### Web admin (`apps/admin`)
- **Navigation & realtime (`src/components/app-sidebar.tsx`, `src/lib/realtime.tsx`)**: Removed `Delivery partners` (`/drivers`) and `Cash handovers` (`/cash-handovers`) links and `'drivers'` query invalidation.
- **Dashboard & dues (`src/app/(app)/page.tsx`, `src/components/dues-dialogs.tsx`, `src/components/notifications-menu.tsx`)**: Removed the `"No partner found"` dispatch-failure query/card and `"Partners online"` KPI tile from Today; removed `["cash-handovers"]` and `["drivers"]` invalidations and partner credit wording from `dues-dialogs.tsx`; removed `"missed pickups"` from the notifications sheet description.
- **Settings (`src/app/(app)/settings/page.tsx`, `src/app/(app)/settings/_components/settings-form.tsx`, `settings-form.test.tsx`)**: Removed `DispatchCard`, `"Cash held by partners"` (`cashSoftCapPaise`), and `"Dispatch"` (`dispatchLeadMinutes`, `dispatchBatchSize`, `offerTimeoutSeconds`, `dispatchRetryMinutes`, `driverMaxActiveLegs`, `driverLocationMaxAgeMinutes`) sections and tests; reworded `pickupCapacityPerSlot` hint for the team.
- **Orders list & order detail (`src/app/(app)/orders/page.tsx`, `_components/order-cards.tsx`, `orders/[id]/page.tsx`, `orders/[id]/_components/*`, `orders/new/_components/*`, `src/lib/order-status.ts`)**:
  - Removed `PartnersCard`, the `drivers` query, the Partner (`driverId`) filter, the `"Needs a partner"` (`attention`) chip, the Partner table column, mobile partner line, and `"No partner found"` badges.
  - Updated `intake-card.tsx` summary from `"What the partner counted at the door..."` to `"Counted at the door. The customer sees this in the app."`.
  - Reworded status labels/hints (`order-status.ts`) and staff copy across `order-actions.tsx`, `delivery-code-card.tsx`, `delivery-photos-card.tsx`, `payments-card.tsx`, `items-card.tsx`, `refunds.tsx`, `payment-step.tsx`, and `area-notice.tsx` for staff/team.
- **Alerts & Insights (`src/app/(app)/notification-deliveries/page.tsx`, `src/app/(app)/insights/page.tsx`, `insights/_components/sections.tsx`)**: Removed `PARTNER` from the app filter dropdown on Undelivered alerts, and removed `OnTimeCard` ("On time by partner") plus the per-partner ratings table on Insights.
- **Types, fixtures & API client tests (`src/lib/api/types.ts`, `src/test/fixtures.ts`, `src/lib/api/client.test.ts`)**: Removed `Driver`, `DispatchMode`, `DriverSummary`, `DispatchLeg`, `CashHandover*` type aliases, `makeDriver`, retired fields in `makeSettings()`, and `/v1/admin/drivers` in `client.test.ts` (replaced with `/v1/admin/staff`).

### Repo configs & living docs
- **CI & Uptime (`.github/workflows/ci.yml`, `.github/workflows/uptime.yml`)**: Removed the `partner` path filter/output, `partner` job, `deploy-partner` job, partner header comment, and `https://irondost-partner.web.app/` uptime check. Kept every other job.
- **Deploy config (`render.yaml`)**: Removed `https://partner.irondost.in,https://irondost-partner.web.app` from `CORS_ORIGINS` and removed the partner comment.
- **Living docs (`README.md`, `apps/admin/README.md`, `docs/ci-cd.md`, `docs/api-deploy-render.md`)**: Removed `apps/partner`, `Dispatch`, `PARTNER_API_URL`, and `irondost-partner` references; documented that pickups and deliveries are performed by staff in the IronDost Admin app (`apps/admin_app`). Left all dated history docs untouched.

---

## 2. What was kept and why

- **PostgreSQL schema & historical data (`apps/api/prisma/schema.prisma`, migrations)**: Completely untouched. All tables (`driver_profiles`, `dispatch_offers`, `cash_handovers`), columns (`pickup_driver_id`, `delivery_driver_id`, `dispatch_failed_at`, `BusinessSettings` dispatch/cash columns), enums (`Role.DRIVER`, `ClientApp.PARTNER`, `OrderStatus.PICKUP_ASSIGNED`, `OrderStatus.DELIVERY_ASSIGNED`, `DispatchLeg`, `DispatchMode`, `OfferStatus`, `CashHandover*`), and historical rows remain intact.
- **`src/jobs/` (`JobsModule`, `JobScheduler`)**: Kept intact because orders, price-adjustment expiry, dues reminders, campaigns, referrals, order issues, and order emails depend on it.
- **`ClientApp.PARTNER` & `Role.DRIVER` enums**:
  - `ClientApp.PARTNER` is kept on `SessionRequestDto` / `RegisterDeviceDto` so old partner installs still parse cleanly and receive `403 WRONG_APP` instead of an opaque enum schema error, and so historical `PushDelivery` rows (`APP_LABEL.PARTNER` in `apps/admin/src/app/(app)/notification-deliveries/delivery-meta.ts`) still render.
  - `Role.DRIVER` is kept on `OrderEventDto.actorRole` and `UserDto.role` because historical order timeline events and user rows carry `DRIVER`, and `apps/admin_app` (`lib/features/orders/widgets/order_detail_cards.dart`) switches over `OrderEventDtoActorRole.driver` when rendering order history.
- **`OrderDto` fields kept for `apps/admin_app` and `apps/customer` (`apps/api/src/orders/order.dto.ts`)**:
  - Checked every field read across `apps/admin_app/lib` and `apps/customer/lib`:
    - Core identity & schedule: `id`, `orderNumber`, `status` (including `PICKUP_ASSIGNED` and `DELIVERY_ASSIGNED`, which `apps/admin_app` switches over exhaustively in `order_detail_cards.dart`, `orders_filter.dart`, and `home_screen.dart`), `source`, `revision`, `pickupDate`, `pickupSlot`, `pickupSlotLabel`, `deliveryDate`, `deliverySlot`, `deliverySlotLabel`, `turnaroundHours`, `deliveryTooSoon`.
    - Customer & addresses: `customer`, `pickupAddress`, `deliveryAddress`, `instructions`, `careNote`, `carePhotoUrls`, `areaOverrideReason`, `capacityOverrideReason`.
    - Basket, pricing & adjustments: `items`, `adjustments`, `subtotalPaise`, `discountPaise`, `deliveryFeePaise`, `isExpress`, `expressFeePaise`, `totalPaise`, `paidPaise`, `refundedPaise`, `refundablePaise`, `travelChargeKept`, `amountDuePaise`, `dueState`, `duesWaivedAt`, `duesWaivedReason`, `promoCode`, `referralCode`, `paymentMethod`, `paymentStatus`, `payments`, `refunds`.
    - Doorstep pickup, workshop & delivery: `allowedNextStatuses`, `intake` (`count`, `note`, `photoUrls`, `photoKeys`, `recordedAt`, `recordedBy`), `delivery` (`photos` with `url`, `takenAt`, `takenBy`), `deliveryCode`, `deliveryCodeLocked`, `deliveredWithoutCodeReason`, `pickedUpAt`, `deliveredAt`, `cancelledAt`, `cancelReason`, `events`, `rating`, `canRate`, `rescheduleCount`, `reschedulesRemaining`, `canReschedule`, `createdAt`, `updatedAt`.
    - Historical assignment columns on `OrderDto`: `pickupDriver`, `deliveryDriver`, and `dispatchFailedAt` were kept (`null` on all new orders, populated on historical rows) because generated `OrderDto` models and test helpers in `apps/admin_app` (`test/test_helpers.dart`) and `apps/customer`, plus list-vs-detail parity assertions in `app.e2e-spec.ts`, construct/deserialize them.
- **`BusinessSettingsDto` & `DashboardDto` fields kept for `apps/admin_app`**:
  - Kept all 24 active `BusinessSettingsDto` fields read by `apps/admin_app/lib/features/more/settings_screen.dart` (`minOrderPaise`, `deliveryFeePaise`, `freeDeliveryAbovePaise`, `expressEnabled`, `expressTurnaroundHours`, `expressSurchargePercent`, `expressMinFeePaise`, `morningSlotStart`, `morningSlotEnd`, `noonSlotStart`, `noonSlotEnd`, `eveningSlotStart`, `eveningSlotEnd`, `slotCutoffMinutes`, `minTurnaroundHours`, `serviceCenterLatitude`, `serviceCenterLongitude`, `serviceRadiusKm`, `servicePincodes`, `pickupCapacityPerSlot`, `issueFirstResponseHours`, `orderEmailEnabled`, `orderEmailRecipients`, `orderEmailSubject`, `orderEmailConfigured`).
  - Kept all active `DashboardDto` fields read by `apps/admin_app/lib/features/home/home_screen.dart` (`ordersToday`, `pickupsToday`, `deliveriesToday`, `collectedTodayPaise`, `collectedLast7DaysPaise`, `collectedLast30DaysPaise`, `refundsDue`, `openIssues`, `overdueIssues`, `pendingAdjustments`, `undeliveredAlerts`, `byStatus`, `dailyOrders`).
- **`UserDto.offersPush` & `MeDto.driver` (`apps/api/src/users/user.dto.ts`)**:
  - `UserDto.offersPush` is used by `apps/customer` notification preferences (`/v1/me/notification-settings`) and required by `apps/admin_app/test/test_helpers.dart` (`UserDto(..., offersPush: false)`).
  - `MeDto.driver` (`DriverProfileDto | null`, now always `null` without querying `driverProfile`) is kept so generated `MeDto` constructors in `apps/customer` and `apps/admin_app` stay source-compatible.
- **`AdminUpiPaymentsController` (`confirm-upi` / `reject-upi`)**:
  - Kept so staff can still settle or reject any historical `CREATED` `UPI_SHOP` payment rows in dues (covered by `app.e2e-spec.ts` and `payments-card.test.tsx`), while no new pending `UPI_SHOP` rows can be created now that `POST /v1/driver/orders/:id/payments/upi-shop` is gone (staff UPI payments capture immediately via `collectedUpi` or `POST /v1/admin/orders/:id/payments/upi`).
- **`InsightsDto` (`onTime.partners`, `ratings.partners`) & `AdminRatingsQuery.driverId`**:
  - Kept on the API contract so historical partner attribution in `/v1/admin/insights` and `/v1/admin/ratings` (tested in `app.e2e-spec.ts`) and generated `InsightsDto` models in `apps/admin_app` remain intact, while the web admin Insights page (`apps/admin`) no longer renders the retired partner breakdown tables (matching `apps/admin_app`).

---

## 3. Skills used

From `$HOME/.gemini/skills/INDEX.md`:
- **Always for coding tasks**:
  - `incremental-implementation` (`/Users/kalyan/.gemini/skills/incremental-implementation/SKILL.md`)
  - `test-driven-development` (`/Users/kalyan/.gemini/skills/test-driven-development/SKILL.md`)
  - `code-review-and-quality` (`/Users/kalyan/.gemini/skills/code-review-and-quality/SKILL.md`)
  - `code-simplification` (`/Users/kalyan/.gemini/skills/code-simplification/SKILL.md`)
  - `debugging-and-error-recovery` (`/Users/kalyan/.gemini/skills/debugging-and-error-recovery/SKILL.md`)
  - `security-and-hardening` (`/Users/kalyan/.gemini/skills/security-and-hardening/SKILL.md`)
  - `doubt-driven-development` (`/Users/kalyan/.gemini/skills/doubt-driven-development/SKILL.md`)
- **NestJS / API / Prisma / Postgres**:
  - `nestjs-best-practices` (`/Users/kalyan/.agents/skills/nestjs-best-practices/SKILL.md`)
  - `api-and-interface-design` (`/Users/kalyan/.gemini/skills/api-and-interface-design/SKILL.md`)
  - `database-migration` (`/Users/kalyan/.gemini/skills/database-migration/SKILL.md`)
  - `prisma-client-api` (`/Users/kalyan/.agents/skills/prisma-client-api/SKILL.md`)
  - `supabase-postgres-best-practices` (`/Users/kalyan/.agents/skills/supabase-postgres-best-practices/SKILL.md`)
- **Next.js / React / Frontend**:
  - `nextjs-app-router-patterns` (`/Users/kalyan/.agents/skills/nextjs-app-router-patterns/SKILL.md`)
  - `vercel-react-best-practices` (`/Users/kalyan/.agents/skills/vercel-react-best-practices/SKILL.md`)
  - `frontend-ui-engineering` (`/Users/kalyan/.gemini/skills/frontend-ui-engineering/SKILL.md`)
  - `ui-typography` (`/Users/kalyan/.agents/skills/ui-typography/SKILL.md`)
- **CI/CD & Deprecation**:
  - `ci-cd-and-automation` (`/Users/kalyan/.gemini/skills/ci-cd-and-automation/SKILL.md`)
  - `deprecation-and-migration` (`/Users/kalyan/.gemini/skills/deprecation-and-migration/SKILL.md`)

---

## 4. Anything unsure / follow-up for contract regeneration

1. **Contract & generated client regeneration (to be run by Claude)**:
   - `packages/contracts/openapi.json` (`pnpm --filter @laundry/api openapi`)
   - `apps/admin/src/lib/api/schema.d.ts` (`pnpm --filter @laundry/admin gen:api`)
   - `apps/admin_app/lib/data/api` and `apps/customer/lib/data/api` (`dart run swagger_parser && dart run build_runner build -d`): Checked `apps/admin_app/test/test_helpers.dart` directly — `testDashboardJson` and settings test fixtures build raw JSON maps (so `fromJson` ignores extra keys after `DashboardDto` and `BusinessSettingsDto` regenerate without the retired fields), while `testAdminUser()` passes `offersPush: false` to `UserDto(...)` (kept on `UserDto`).
2. **Historical cancellation note (`TRAVEL_KEPT_NOTE`)**:
   - Kept `TRAVEL_KEPT_NOTE = 'Travel charge kept: partner had already travelled'` in `apps/api/src/orders/orders.service.ts` because `apps/api/test/app.e2e-spec.ts` asserts exact equality on that event note string (`'Nobody home. Travel charge kept: partner had already travelled'`). Reworded the web admin checkbox label in `order-actions.tsx` to `"Keep the travel charge (team already travelled)"`.

## Claude review (10 Dec 2026)

- Claude deleted the partner app, partner-only web admin screens and the API `drivers`, `dispatch`, `cash` modules first (Gemini cannot delete files); Gemini fixed every reference. First run hit the Gemini quota after writing the tests; the rerun did the rest.
- Red check: the new API tests (404 for retired routes, settings refuse dispatch fields, PARTNER sign-in → WRONG_APP, no partner CORS, no dispatch job) failed on main.
- Fixed: removed the old `recordUpiShop` spec block (partner-only; the admin UPI path stays); an e2e assertion expected the database to refuse 6 code attempts — the real check is 0–100, so it now tests 101; web admin order-card test still expected the partner name; admin app settings test built a DTO with removed fields.
- Reworded leftover partner copy in the web admin (address hint, payment mix hints, login blurb, care note, record cash). Timeline and notification-log labels for old DRIVER/PARTNER records are kept: they describe history.
- Checked against the live customer app: order responses keep `pickupDriver`, `deliveryDriver`, `dispatchFailedAt`; the customer client regenerates with no change.
- Contract: 29 partner endpoints removed; DashboardDto drops `driversOnline`/`needsAttention`; settings drop dispatch/driver/cash-cap fields (database columns kept).
- Results: API typecheck + lint clean, 557 unit + 221 e2e pass; admin app analyze clean, 158 tests + 6 goldens; customer app 982 tests; web admin typecheck, lint, 115 tests, build.
