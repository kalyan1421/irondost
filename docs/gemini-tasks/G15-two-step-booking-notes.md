# G15 notes: two-step booking (coded by Claude, Gemini quota was out)

## What changed (apps/customer)
- Basket (step 1) now holds items, promo, min-order notice, **Pickup address** (card + Change, or Add an address; shared `NotServed` notice), **Pickup and delivery** (the old schedule body, embedded) and the bill. Footer: "Add Rs X more", else "Continue to checkout" (`basketScreenContinueCheckout`). The button is dimmed until the quote can be placed, an address is chosen and served, and a time is complete. While only the time is missing, a hint (`basketScreenPickTimeHint`) shows above it and a tap scrolls the times into view (list is moved down screen by screen if the section is not built yet; header is kept alive).
- `ScheduleScreen` and its footer are gone. `ScheduleSection` (schedule_screen.dart) wraps loading / failure / nothing-open / `SchedulePicker`; those got an `embedded` flag (Column, no scroll view). In embedded mode each piece is wrapped in `Semantics(container: true)`: without it the whole column merged into ONE screen-reader node (found by the tests).
- `lib/features/checkout/not_served.dart`: `NotServed` moved out of checkout and used by both screens.
- Routes: `Routes.checkout = '/basket/checkout'` (top-level, over the tabs). `Routes.schedule` stays only as a router redirect to `Routes.basket`. `redirect.dart` needed no change (everything except guest routes already goes to welcome when signed out); tests added.
- `first_pickup.dart`: slot -> basket, careNote -> checkout when a slot is done else basket. Basket is a tab, so these now `go(basket)` (then push checkout) instead of pushing a second copy of the tabs.
- `bookAgain`: go(basket), preselect earliest pickup, push(checkout).
- Checkout: "Change" on pickup time pops to basket (falls back to go(basket)); the two "review basket" problem dialogs now pop once (checkout sits directly over the basket, it used to pop twice); "Step 2 of 2" caption, toolbar height 72. Basket shows "Step 1 of 2" (not on the empty basket).
- Strings (en + te, te marked `TODO te review`): basketScreenWhen, basketScreenContinueCheckout, basketScreenPickTimeHint, bookingStepOf. `basketScreenChoosePickupTime` is still used on checkout's no-schedule state. `scheduleScreenTitle` is now unused by the app but kept.
- Analytics: `slotPicked` is logged by `ScheduleChoiceController.pickPickup`, so it fires from the basket with no extra code.

## Tests
- New test helper `SchedulePage` (helpers.dart) wraps `ScheduleSection` for the picker tests (schedule, full windows, express, turnaround, a11y, telugu, audit capture). "Continue" assertions there became `canContinue` (schedule complete); the real footer is covered in new basket tests (disabled until a time, hint, push to checkout, scroll into view, unserved / no address, 200% text).
- Checkout tests: Change on pickup goes to basket, Step 2 caption. Router/redirect tests for `/basket/checkout` and the schedule redirect. first_pickup and home (Repeat last order) tests follow the new routes.
- Goldens regenerated: `basket.png`, `checkout.png` only. Basket golden test now supplies an address and a picked slot.

## Open questions / unsure
- `dart format` was NOT run on existing files: the repo is not format-clean (long lines), so formatting would have rewritten hundreds of unrelated lines. Only `not_served.dart` is formatted. New code follows the surrounding style.
- Nested-scroll check was by tests only, not on a device.
- Delivery "Change" on checkout still opens the delivery sheet (allowed by the brief).

Skills used: planning-and-task-breakdown, incremental-implementation, test-driven-development, frontend-ui-engineering (a11y semantics), code-review-and-quality.
