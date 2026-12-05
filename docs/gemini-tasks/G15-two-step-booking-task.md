# Task G15: Two-step booking — basket + address + times on one screen, then checkout (`apps/customer`)

Branch `gemini/two-step-booking`, worktree `Code/irondost-g15` (based on `feat/guest-browsing`, app 2.4.1+112). Coder: Gemini. Reviewer: Claude. Dart only: ships as a Shorebird patch.

Owner request, 5 Dec 2026: booking is three screens today (Basket → Choose pickup time → Checkout). Make it **two**:
1. **Review basket** — items, promo, bill, **pickup address with Change**, and the **pickup + delivery time pickers**, all on one scrolling screen.
2. **Checkout** — everything summarised, contact number, care note, note for the partner, payment choice, Place order (as today).

## Read first
- `lib/features/basket/basket_screen.dart` (`BasketScreen`, `_Footer`, `_MinOrderNotice`, `QuoteBill` use).
- `lib/features/schedule/schedule_screen.dart`: `ScheduleScreen.build` shows how `SchedulePicker`, `ExpressSwitch`, `_Caption`/`turnaroundNote`, `ScheduleLoading`, `ScheduleLoadFailure`, `ScheduleNothingOpen`, `showDeliverySheet` are put together; `scheduleProvider`, `scheduleChoiceProvider`, `expressOfferProvider` in `schedule.dart` / `express.dart`.
- `lib/features/checkout/checkout_screen.dart` (`_Where`, its `changePickup`).
- `lib/features/addresses/addresses_screen.dart` (`showAddressPicker`), `selectedAddressProvider`, `lib/design/widgets/address_card.dart`.
- `lib/app/routes.dart`, `lib/app/router.dart` (~110), `lib/app/redirect.dart`.
- Callers of the old route: `lib/features/home/first_pickup.dart` (~100), `lib/features/orders/order_detail_screen.dart` `bookAgain` (~518).
- Tests: `test/features/checkout_screen_test.dart`, `home_screen_test.dart` (~245), `care_note_screen_test.dart`, `test/app/redirect_test.dart`, `test/l10n/telugu_screens_test.dart`, `test/goldens/basket_golden_test.dart`, `checkout_golden_test.dart`, and any schedule tests (`grep -rln "ScheduleScreen\|Routes.schedule" test`).

## 1. Basket screen becomes step 1
Order of sections in the `ListView` (keep existing widgets):
1. Items (`_Items`), promo row, min-order notice — unchanged.
2. **Pickup address** — new section header "Pickup address" (existing key `checkoutScreenPickupAddress`). A compact card: address label (title) + formatted address · landmark (body, 2 lines max), and a "Change" text button (`checkoutScreenChange`) that calls `showAddressPicker(context)`. With no address yet: a button "Add address" that opens the address flow used elsewhere (`homeScreenAddAddress` key; push `Routes.addresses`). If the address is not served, show the same not-served notice the checkout uses (move `_NotServed` to a shared file, e.g. `lib/features/checkout/not_served.dart`, and use it in both places).
3. **Pickup and delivery** — section header (existing `scheduleScreenTitle` text or a new key `basketScreenWhen` "Pickup and delivery"/"పికప్ మరియు డెలివరీ", x-needs-review). Under it, exactly what `ScheduleScreen` shows today: `scheduleProvider.when(loading: ScheduleLoading, error: ScheduleLoadFailure(onRetry…), data: empty ? ScheduleNothingOpen : SchedulePicker(…ExpressSwitch…, turnaround caption))`. Make these widgets usable inside a parent `ListView`: `SchedulePicker` and the loading/failure/empty widgets must not create their own scroll view or `Expanded` when embedded — add an `embedded: true` flag (or extract the body into a non-scrolling `ScheduleSection` widget) rather than nesting scrollables. Keep `ScheduleScreen` compiling for now only if something still needs it; otherwise delete it and its route (see 3).
4. Bill (`QuoteBill`), free-travel hint, final-amount note — at the bottom, as the summary before continuing.

Load the time slots only once the basket has items (no request for an empty basket).

## 2. Basket footer
- Short of the minimum order: "Add ₹X more" as today.
- Otherwise the button is **"Continue to checkout"** (new key `basketScreenContinueCheckout`, Telugu "చెక్అవుట్‌కి కొనసాగండి", x-needs-review). Enabled only when the quote can be placed, not loading, an address is chosen and served, and the schedule is complete (`schedule.isComplete`). When disabled because no time is picked, tapping the area should not be needed: show a one-line muted hint above the button "Choose a pickup time to continue" (new key `basketScreenPickTimeHint`) and, on tap of the disabled-looking button, scroll the time section into view (`Scrollable.ensureVisible` with a `GlobalKey` on the section). Keep the stacked layout rule for large text.
- Tapping pushes `Routes.checkout`.

## 3. Routes
- `Routes.checkout` becomes `'/basket/checkout'`. Register it as a full-screen route over the tabs exactly like the old schedule/checkout pair (look at how `/basket/schedule` is declared outside the shell in `router.dart`).
- Remove the `/basket/schedule` screen route. Keep `Routes.schedule` only as a **redirect to `Routes.basket`** (so old deep links/notifications still land somewhere sensible); update `redirect.dart` and its tests so signed-out users hitting `/basket/checkout` still go to welcome, and guests still reach only `book` and `bookSearch`.
- `first_pickup.dart`: `slot` step → `Routes.basket` (the times are there); `careNote` step → `basket && slot ? Routes.checkout : (basket ? Routes.basket : Routes.book)`.
- `bookAgain` in `order_detail_screen.dart`: `router.go(Routes.basket)`, preselect the earliest pickup, then `router.push(Routes.checkout)` (no schedule push). Back from checkout lands on the basket with the window chosen.

## 4. Checkout is step 2
- `_Where`: the pickup and delivery rows' "Change" go back to the basket (`context.canPop() ? context.pop() : context.go(Routes.basket)`) — the basket screen keeps the scroll position near the time section if practical (not required). Address "Change" stays the picker sheet. Delivery "Change" may stay `showDeliverySheet`.
- Nothing else changes on checkout (contact number, estimate/bill, care note, note, payment choice, Place order, all error dialogs).
- Title stays "Checkout". Optionally show a small step label in both app bars: "Step 1 of 2" / "Step 2 of 2" (new keys `bookingStepOf` with placeholders `{step}` `{total}`; Telugu "దశ {step} / {total}") as a caption under the title.

## Rules
- Work only in this worktree. No new packages. Tokens only.
- Strings in both `app_en.arb` and `app_te.arb` (Telugu new keys marked for review the same way other new keys are). Don't edit generated `app_localizations*.dart`.
- Keep the analytics events that fired on the schedule screen (search `analytics` in `schedule_screen.dart`/`schedule.dart`): fire them from the basket's time section instead.
- 200% text and Telugu must still fit: no fixed heights.
- Tests: move/adapt schedule tests to the basket screen (time section renders, footer disabled until a time is chosen, Continue pushes checkout); checkout "Change" pops to basket; redirect tests for the new paths; `first_pickup` routing; `bookAgain` lands on checkout over basket. Leave golden PNGs to Claude, but update golden test code if routes/finders change.
- Write notes to `docs/gemini-tasks/G15-two-step-booking-notes.md` with what changed, open questions, and a "Skills used" line.
