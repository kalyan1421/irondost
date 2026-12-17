# Customer app QA on a real phone, 17 Dec 2026

Build 2.4.3+115 and the polish branch `feat/welcome-onboarding-polish`, tested on a Redmi Android phone with the production API and a test account. The test was read-only: no order was placed, paid or deleted. Gemini reviewed 15 screenshots for a second opinion, and every Gemini point was checked against the code or live data before it was accepted.

## Fixed on this branch (each has a test that failed before the fix)

| # | Where | Problem | Fix | Test |
|---|---|---|---|---|
| 1 | Map, location off | The map opens on central Hyderabad. Android reports the map settling there before anyone touches it, so the app looked it up and said "We're not in Kachiguda yet" to someone who had chosen nothing. | Ignore the map settling on its opening view until a place is chosen. | `map_pin_controller_test.dart` |
| 2 | Map, location blocked | With a place showing, "Use my current location" did nothing when location was blocked. | Show the "Location is blocked for IronDost in Settings" notice with Turn on above the place. | `map_pin_controller_test.dart` (`locateFailed`) |
| 3 | Price list | Switching service tabs kept the old scroll position, so Ironing opened mid-list. | Each service gets its own list, starting at the top. | `catalogue_test.dart` |
| 4 | Home, Popular prices | Prices sat on uneven lines (a two-line name pushed its price down) and were the faintest text on the card. | Cards share one height with the price pinned under the name; the price is bold and dark. | `home_screen_test.dart` |
| 5 | Basket under ₹200 | The top said "Add ₹125 more to book. The minimum order is ₹200" and the bottom said "Add ₹125 more of clothes and travel is free", as if a ₹75 order could go with a travel charge. | Below the minimum only the minimum-order notice shows. | `basket_screen_test.dart` |
| 6 | Time window, Express | "Express · back tomorrow" stayed the same for a Sunday pickup, which comes back Monday. | "Express · back the next day". The Telugu line still says "tomorrow" and needs a human rewrite. | `express_test.dart` |

Earlier on the same branch: the welcome screen redesign, a press dip on buttons, haptics, an animated count in the stepper, empty-state art on Orders, and `compileSdk = 37` (Android builds from `main` fail without it since the `flutter_local_notifications` 23 bump).

## Open: needs the owner's or a designer's call

| Where | What we saw | Suggestion |
|---|---|---|
| Home banner | "₹25* washed & ironed" is the Wash & Fold shirt price. A Wash & Iron shirt is ₹35. | Change the banner image to ₹35, or say "washed & folded". Banner art is server content, not app code. |
| Home | SAVE10 shows twice: in the hero banner and again under Offers. | Keep it in one place. |
| Home | Service tile says "Blankets & curtains"; the price list tab and Popular prices say "Home & Bulky". | Use one name. |
| Home, Offers | "Your ₹500+ order is 10% off · Up to ₹50 · Min. order ₹500" says ₹500 twice; "Valid till 16 Jan" has no year. | Shorten to "10% off orders of ₹500+, up to ₹50". |
| Home, first-pickup checklist | "Notifications on" counts as a required step, and the card fills almost half the first screen when a basket is already started. | Make notifications optional; shrink the card to one row once the basket has items. |
| Onboarding | The map says "Step 2 of 2", then a third screen (Address details) follows. | Count it as part of step 2, or say "Step 2 of 3". |
| Onboarding, map | The Android location prompt appears with no explanation first. | Show one line of why before asking. |
| Map, address card | Shows a raw Plus Code ("9FPP+2M5 …") and repeats "India, L. B. Nagar". | Drop the Plus Code and the repeat. |
| Address details | "Building or apartment" is optional but not marked; "Other" has no icon unlike Home and Work; the default switch looks disabled on a first address. | Add "(optional)", an icon, and hide the switch for the first address. |
| Price list | Long names wrap to three lines because the stepper is wide; the struck-through old price only shows on some screens. | Narrow the stepper or let names use two lines. |
| Search | Saree results from three services use the same photo; the service name is small grey text. | Group results by service or put the service name in a chip. |
| Address picker sheet | No edit or delete on saved addresses. | Add an edit action, or a "Manage addresses" link. |
| Basket under ₹200 | The bill still lists a ₹40 travel charge for a basket that cannot be booked. | The API could leave travel out of the quote while the minimum is not met. |
| Home checklist | Says "Time window picked, not done yet" while the basket already has Today, Morning chosen by default. | Count the default as picked, or drop the step. |
| Checkout, care note | "Care note" is not marked optional, though Photos and the pickup note are. A chip, once added, cannot be removed by tapping it again. | Add "(optional)"; consider tap-again to remove. |
| Checkout | The pickup note row is announced twice by TalkBack ("Collapsed", then the label with "Collapsed"). | Merge the expansion row's semantics. |
| Offers | SAVE10's description says "Valid till 31 Dec"; the line under it, from the promotion's end date, says "Valid till 16 Jan". | Fix the description in the admin to match the real end date. |
| Help and support | The support email is a personal Gmail address. | Use a brand address before more customers see it. |
| Orders, empty | Active says "Go to Home", Past says "Book a pickup", even with items already in the basket. | One button, "Review basket" when the basket has items. |
| Invite friends | The code chip has a copy icon and there is also a "Copy code" button. | Keep one. |
| Telugu | The turnaround line splices English service names into Telugu ("Ironingకి సుమారు 24 గంటలు"). Server text (offers, item names, banner) stays English, as the Language screen says. | Telugu service names from a translator. |
| Legal | Terms say "IronDost is run by IRON DOST"; the signing certificate says Cloud Ironing Factory Pvt Ltd. | Owner to confirm the legal entity name. |

## Checked and not a problem

- "Wash & Iron From ₹15" is right: a Wash & Iron pillow cover is ₹15.
- The towel photo loads. It was still loading in the first screenshot.
- "Default" on a saved address is already a tinted chip, not a link.
- Terms and Privacy links have a 20 px gap and full-size tap targets.
- Sign-in validation, the saved guest basket carrying over after sign-in, address validation messages, and search across services all worked.

Round 2 (basket, time window, checkout): minimum order, Express price (+50%, ₹100 on ₹200), delivery dates (Sun evening + 48 h = Tue evening), pay-after-delivery switching the button to "Place order", care chips, and the selected state for screen readers all behaved correctly. No order was placed.

Round 3 (orders, offers, profile, help, notifications, language): empty states, notification settings (order updates locked on), Edit profile (number locked, view only), invite code, Help FAQ and Telugu layout (no overflow) all worked. Switched back to English afterwards.

## Not covered

- Order tracking, order details, Report a problem and price approval: the test account has no orders, and placing one was out of bounds for this read-only run. Test these with a staff-placed test order.
- The WhatsApp, call and email buttons in Help were not opened.
- Dark mode and large text on the phone (needs a yes before changing phone settings).
