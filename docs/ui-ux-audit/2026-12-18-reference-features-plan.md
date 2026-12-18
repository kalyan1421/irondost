# Reference-app features for the customer app: plan, 18 Dec 2026

What to borrow from Urban Company, Swiggy, Blinkit/Zepto, Laundryheap, Rinse, Poplin and Airbnb, checked against what the app already does (code read on 18 Dec). Each item says what to build, the UX problem it brings with it, and what the API needs. Companion to `2026-12-18-walkthrough.md` (bugs).

## Already in the app (keep, polish only)

| Pattern | Reference | Where it is now | Gap |
|---|---|---|---|
| Book again | Urban Company rebooking | `order_card.dart`, finished orders only | Only on finished orders deep in Orders; not on Home. |
| Free-travel nudge | Swiggy / Zepto "add ₹X more" | `basketScreenFreeTravelHint` on Basket | Not in the cart bar, where the customer is while adding. |
| Map pin address | Uber / Swiggy | `map_pin_screen.dart` | Confirmation step shows text only; no small map preview. |
| Call the partner | Swiggy | `order_detail_screen.dart` | No name/photo card, no "on the way" state on the timeline. |
| Low-rating follow-up | Airbnb, UC | `rating_card.dart` (comment for low stars) | Free text only; no chips; not routed to WhatsApp support. |
| Slot full | Urban Company | error after "Book" (`CheckoutProblem.slotFull`) | Full windows are not greyed in the picker beforehand. |
| 5-step status timeline | Swiggy, Laundryheap | order detail | Fine as is. |

## Phase 1: small, client-side mostly (about a week)

1. **Free-pickup progress in the cart bar** (Zepto). Under the amount: "₹40 more for free pickup" with a thin progress line; turns into "Free pickup" at ₹200.
   - Challenge: the bar gets taller and busier; must still fit at 200% text and in Telugu. Keep one line, drop the item count when the hint shows.
   - API: none (threshold already in the quote/settings).
2. **Book again on Home** (UC). After the active-order card, for a customer with a finished order: "Book the same again · Blazer, 2 shirts · ₹260".
   - Challenge: prices may have changed and items may be retired; show the new total, skip retired items with a line saying so.
   - API: none (orders list + catalogue).
3. **"You left items in your basket" card on Home** (Blinkit). Only when the basket is not empty and the customer is on Home.
   - Challenge: avoid stacking with Book again and the first-pickup checklist; at most one card in that slot, priority active order > basket > book again > checklist.
4. **Grey out full windows in the picker** (UC). Show "Full" on the window, not an error after Book.
   - Challenge: availability changes while the customer is on the screen; keep the existing error as the fallback.
   - API: slots endpoint returns `full: true` per window (capacity `pickupCapacityPerSlot` already exists).

## Phase 2: order tracking and trust (one to two weeks)

5. **Partner card on the order** (Swiggy). Name, photo if staff have one, call button, and "On the way" as a live state in the timeline once the leg is started.
   - Challenge: privacy (no personal number shown; call through the existing route); what to show when no partner is assigned yet ("We'll tell you who is coming").
   - API: partner first name and photo URL on the order DTO, leg status `STARTED`.
6. **Count confirmed at pickup, approve changes** (Laundryheap, Rinse). The basket already promises "you approve the new total first"; show the confirmed count and the difference on the order with Approve / Call us.
   - Challenge: customer not answering holds the order; needs a timeout rule agreed with the owner.
   - API: check what staff app records at pickup; add an approval endpoint if missing.
7. **Rating chips** (Airbnb focus areas). Low stars: "Stain left", "Late", "Wrong count", "Damaged"; high stars: "On time", "Well pressed". Low stars offer "Chat on WhatsApp" with the order ID filled in.
   - Challenge: keep it two taps; chips must work in Telugu.
   - API: `tags[]` on the rating.
8. **Invoice on every order** (Laundryheap). "Download bill" as PDF.
   - API: PDF generation endpoint.
9. **Live order progress on the lock screen** (Swiggy Live Activity on iOS, ongoing notification on Android). Moved here from Phase 3 on 18 Dec 2026.
   - Challenge: platform work on both sides (an iOS widget extension; an Android notification the app draws itself); must end when the order is delivered or cancelled.

## Phase 3: bigger bets (after repeat orders are steady)

9. **IronDost Pass** (UC Plus, Rinse plans): monthly fee for free pickup and a % off. Needs pricing decided by the owner; risk of confusing first-time customers, so show it only after the second order.
10. **Map preview on checkout address** (Uber): small static map of the pin above "Change". Cost: Maps Static API calls; cache per address.

## Cross-cutting UX challenges

- **Home is already long.** Every card added to Home pushes services down. Rule: one dynamic card slot under the header; everything else lives where the task is (cart bar, basket, order).
- **Floating bars.** Cart bar, total button and bottom nav already compete at the bottom (walkthrough W14). New hints go inside the existing bar, never as another bar.
- **Text size and Telugu.** All new copy goes through ARB files and the 200% accessibility tests.
- **Honest numbers only.** No "5 min away" without live location; use the window ("arriving 4–8 PM").
- **Tests.** Each item gets a widget test and, where it changes a screen, a golden update.

## Suggested order

Phase 1 items 1 → 4, then walkthrough fixes W05–W10, then Phase 2. Phase 3 needs the owner's decisions (Pass pricing, Maps budget).

## Status, 18 Dec 2026 (branch feat/home-basket-clean)

Built:
- **Free-travel progress on the cart bar.** Below the free-travel amount the bar says "₹150 more for free travel" and shows a thin progress line in the button. It stays hidden when there is no travel charge.
- **One resume card on Home.** "Your basket is waiting" when clothes are in the basket. Otherwise "Book the same again" for the last delivered order. Past orders are never fetched while an order is in progress.
- **Rating tags.** Chips for 4–5★ (On time, Well pressed, Clean, Friendly) and 1–3★ (Late, Stain left, Wrong count, Damaged, Still creased). They are stored in `order_ratings.tags`, shown in admin, and copied into the problem report after a low rating. The API drops any tag that does not fit the stars.
- **One notification per order on the lock screen.** Each new status push replaces the previous one for that order (Android tag, iOS apns-collapse-id). Only `order_status` pushes do this. A price approval, a report reply or a staff alert is never replaced.
- **Fixes.**
  - "Not now" on the notification prompt now closes it.
  - The prompt can't be closed twice, so it no longer pops the page behind it.
  - If turning notifications on fails, the prompt still closes.

- **Live order progress (Phase 2, item 9).** Android: one ongoing notification per order with a 5-step progress bar, updated in place and removed when the order ends. iPhone: a Live Activity on the lock screen and Dynamic Island, updated by the server through APNs even when the app is closed. How it works and the owner's one-time Xcode and Firebase steps: [`docs/live-order-progress.md`](../live-order-progress.md).
- **Low rating → WhatsApp.** After 1–3★ the order page shows "Tell us on WhatsApp", with the order number, the stars and the tags typed in.
- **Walkthrough items.**
  - W14: on Basket the total button now sits close to the tab bar with no shadow of its own, so the two read as one footer. Hiding the tab bar was ruled out, because Basket is a tab.
  - W09 and W05 did not reproduce in the code: the Full name label stays below the step bar with the keyboard up, and "2-45" typed key by key is saved whole. The lost characters came from simulator typing while the keyboard opened. Both have regression tests.

Already in the app: full pickup windows greyed out, partner card with call button, recount approval, receipt PDF, book again, map pin, low rating to report, free-travel hint on Basket.

Skipped by decision: IronDost Pass subscription (needs a price) and the map preview at checkout (Google Maps cost).

Reviewed by Gemini and by an independent Claude review; confirmed findings fixed. Deploy the API before the apps. New app builds expect `tags` on rated orders, and they send `liveProgress` when registering for notifications, which the old API rejects, so the phone would get no notifications at all.
