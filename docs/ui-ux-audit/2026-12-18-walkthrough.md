# Customer app walkthrough, 18 Dec 2026

Sources: the owner's screen recording of Home (18 Dec, 19:03), a full run on the iOS simulator (iPhone 17, local API, new customer, two cash-on-delivery test orders), and reference apps (Urban Company, Laundryheap, Rinse, Poplin, Swiggy, Blinkit/Zepto, Airbnb).

Severity: S1 core flow blocked, S2 broken with no workaround, S3 visibly wrong or a workaround exists, S4 cosmetic.

## Fixed on `feat/home-basket-clean`

| ID | Sev | What | Fix |
|---|---|---|---|
| W01 | S2 | After booking, "Track order" opens the notifications prompt; "Not now" did nothing, so the customer was stuck. | The prompt closes its own navigator. Checked on the simulator: "Not now" now opens order tracking. |
| W02 | S3 | Basket bill card cut off behind the sticky footer. | One floating total button (`TotalActionBar`); the list scrolls clear of it. |
| W03 | S3 | SAVE10 promo panel on Home. | Removed. |
| W04 | — | Home sign-off block (wordmark, one line, hashtag pill): the owner asked for the earlier design back. | Restored the earlier footer (#FreshAtYourDoor watermark, line drawings, two lines). |

## Open, found and reproduced

| ID | Sev | Screen | What happens | Suggested fix |
|---|---|---|---|---|
| W05 | S3 | Address details | Typing "2-45" in Flat or house number saved as "2-". The first tap on the field only raised the keyboard, and characters were lost. Checkout now shows "2-, Sai Residency…". | Check the field's formatter and focus; add a test that types "2-45" and saves it. |
| W06 | S3 | Home, pull to refresh (video) | The refresh spinner draws on top of the "3 of 4 ready for your first pickup" text. | Give the refresh indicator an edge offset below the header. |
| W07 | S3 | Home (video) | Cards scroll under the fixed header with no divider or shadow, so they look sliced. | Show a hairline or soft shadow under the header once scrolled. |
| W08 | S3 | Home | The "Popular prices" row and the last service cards sit under the floating bottom nav. | Pad the list by the nav height (`FooterInset`), as Basket now does. |
| W09 | S3 | Profile step | The "Step 1 of 2" progress bar overlaps the "Full name" label. | Add spacing under the progress bar. |
| W10 | S3 | Address details with keyboard open | The Save bar sits above the keyboard and covers Landmark. | Let the form scroll the focused field above the bar. |
| W11 | S4 | Address step | While locating, the button shows only a spinner, with no label. | "Finding you…" next to the spinner. |
| W12 | S4 | Address step | The "Use as my default address" toggle looks disabled while it is on. | Use the primary colour for the on state. |
| W13 | S4 | Choose items | The first tap on "Review basket" right after "Add" is lost while the bar animates in. | Make the bar tappable during its entry animation. |
| W14 | S4 | Basket | The total button and the floating nav are stacked close together and feel heavy. | Hide the nav on Basket (as Checkout does), or merge the two. |
| W15 | S4 | Home | "Offers" campaign image (SAVE10, set in admin) still shows, and its caption repeats the image text. | Turn the campaign off in admin, or drop the caption. |

## To check (not reproduced)

- Ghosting frames while scrolling Home in the video: scroll jank or video compression. Profile on the Android phone (needs the phone unlocked).
- Price wording: Ironing shows "From ₹10" while a shirt is ₹25 on another screen.
- Online payment with Razorpay test keys, and the 45-minute unpaid sweep, end to end on device.
- Home for a new customer: the first-pickup checklist fills the first screen and pushes services below the fold.

## Features to borrow, ranked

Each one is a pattern seen in a reference app. "Have" means IronDost already does something like it.

1. **Reorder in one tap** (Urban Company rebooking, Laundryheap): "Book the same again" on the last order card and in Orders. UC's engineering post says rebooking drives their repeat use.
2. **Free-pickup progress in the cart bar** (Swiggy/Zepto "add ₹X more"): "Add ₹40 more for free pickup" while under ₹200.
3. **Slot picker with full slots greyed and the reason shown** (Urban Company). Have: date strip and windows. Add: greyed full slots, "Today's pickups have closed" already shown.
4. **Live order status with rider name, call button and "on the way" push** (Swiggy). Have: 5-step timeline. Add: rider card and call.
5. **Count confirmed at pickup, shown on the order** (Laundryheap, Rinse). Have: "A rough count is fine" note. Add: the confirmed count and any change, for approval.
6. **Low-star rating routed to support** (Airbnb focus areas, UC): chips such as "Stain left", "Late", sending 1–3 stars to WhatsApp support.
7. **Separate care note and rider note** (Poplin). Have: both on checkout.
8. **Map pin with landmark on the address** (Urban Company, Swiggy). Today the address is confirmed as text only.
9. **"You left items in your basket" card on Home** (Blinkit/Zepto).
10. **Report an issue and the invoice on every order** (Laundryheap). Have: help icon. Add: invoice download.
11. **IronDost Pass subscription with plain terms** (UC Plus, Rinse plans). Later, once repeat orders are steady.

Mobbin could not be used for screen references. Its message, verbatim: "Mobbin MCP requires a paid plan. Upgrade at https://mobbin.com/pricing?utm_source=claude&utm_medium=ai-assistant&utm_source_platform=mcp to continue."

Sources: Laundryheap App Store (id1037581290) and laundryheap.com/reviews; Poplin App Store (id1333675995); UC Engineering, "Enabling platform stickiness through rebooking" (medium.com/uc-engineering); Urban Company fair-usage page; Rinse FAQ; Airbnb help article 1257; Swiggy Live Activity post (Medium); Zepto swap-and-save write-up (manassaloi.com).
