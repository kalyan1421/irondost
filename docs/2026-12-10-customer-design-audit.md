# Customer app 2.4.3: full design audit (10 Dec 2026)

I walked every screen on an iPhone 17 simulator in light and dark mode, using the local API and test customer Priya Sharma (her saved address is outside the service area). The plan follows the design-audit format. A design critique for each screen is at the end.

Status (11 Dec 2026): **Phases 1–3 merged** (#87, #88, #89). F1 and F5 went in with #87; F2 and F3 are in #90. F4 needs no code: the production support email (admin → Settings) is a personal address and should be irondost5@gmail.com; the phone is right. Phase 3 also moved the plain pushed screens (welcome, sign-in, legal, edit profile, search and others) onto the tab background in dark mode. Shipped to phones on 2.4.3+114 as Shorebird patch 2 (stable, 11 Dec); the new icons from #14 wait for the next store build.

---

## Functional issues for the build agent (outside the design scope)

These are not design issues, but I found them during the walk.

| # | Issue | Where | Notes |
|---|-------|-------|-------|
| F1 | **A basket built as a guest is emptied after sign-in.** | `lib/features/basket/basket.dart` `build()` | Not proven yet. The likely cause: the basket listens to `sessionProvider` and clears itself whenever the session's value is `SignedOut`. A guest is already `SignedOut`, so any reload of the session (`retry()`, a rebuild of the auth repository) clears the guest's basket. Fix: clear only on a real sign-out, meaning the previous value was `SignedIn` and the next is `SignedOut`. Write a test that reproduces it first. |
| F2 | Push and in-app notification text still says "pickup partner" / "A partner will collect" | `apps/api/src/notifications/order-status-copy.ts`, `notifications.listener.ts` | The partner side is retired and the app says "our team". |
| F3 | The FAQ says delivery is "at least 96 hours after pickup", but the item screen says "Back in about 48 h" and the basket says "ironing 24 h, wash & fold 48 h…" | `helpFaqReturnA` in `app_en.arb` / `te.arb` (`{hours}` = the slowest service) | Change the answer to "depends on the service: ironing about 24 h … dry cleaning about 96 h". |
| F4 | Help shows the phone number and email from local dev config | `support.dart` (falls back to +91 79934 34932 when config is empty) | Production config needs to be checked. The support contacts are 79934 34932 and irondost5@gmail.com. |
| F5 | The Home screen still shows "Book a pickup" when the saved address is not served | home | Hide it, or change it to "Change address". |

---

## Phase 1: Critical (hierarchy, usability, consistency)

1. **Home: too much stacked above the fold when the address isn't served.**
   - Now: the Missed pickup card, then the "We're not in Banjara Hills yet" block, then "Tell me when you're here", then a long consent paragraph, then search. The services start below the first screen.
   - Fix: turn the not-served state into one compact amber banner: icon, one line, and a "Change address" link. Move the "Tell me when…" button and its consent text into a bottom sheet that opens from that banner. The missed-pickup card stays first.

2. **Two colour systems for the primary button.**
   - The yellow heading and yellow button on the "Doorstep laundry" card compete with the brand blue `IdButton.primary`.
   - Fix: use the primary (blue) button on that card. Keep yellow only for warning and attention states (missed pickup, money due).

3. **Order detail contradicts itself.**
   - The header says "Checked and ready", but the timeline's current step is "Cleaning". Map both from the same status.
   - It shows "6 items · ₹100" and "Pay ₹60", but no "Paid ₹40" line. Add a Paid / Due breakdown under the total, the same as the Bill screen.

4. **Bill screen: money is due but there is no Pay button.**
   - Add the same pinned "Pay ₹60" bar used on Order detail.
   - The "₹60 due" pill sits in the middle of the row; right-align it with the amount column.

5. **Catalogue rows jump when you add an item.**
   - "Add" (about 88 wide) turns into the stepper (about 170 wide), so the item name wraps to two lines and the row grows (seen on "Trousers / Jeans / Pyjama").
   - Fix: give the trailing control a fixed width (`IdSize.stepperWidth`), the same for Add and the stepper, so the text column never reflows.
   - Put "per piece" on the same line as the price: "₹30 / piece".

6. **Selected state looks different in two places (dark mode).**
   - The Orders segmented control uses a light periwinkle fill with dark text. The bottom navigation uses brand blue with white text.
   - Fix: use one selected token (`primary` fill + `onPrimary` text) for both.

7. **Different background colours across screens.**
   - Tab screens (Home, Orders, Profile) use one background. Pushed screens (Help, Offers, Saved addresses, Pickup address) use a different tint. This shows in both light and dark.
   - Fix: every Scaffold uses `IdColors.background`, with cards on `surface`.

8. **Guest "Review basket" sends people to sign-in with no explanation.**
   - Fix: when a guest is sent to sign-in from the basket, the phone screen shows the subtitle "Sign in to book your pickup. Your basket is saved."

## Phase 2: Refinement (type, colour, icons, spacing)

9. **Search bar**: replace the rainbow gradient border with a 1px `outline` border and a `primary` border when focused.
10. **Service cards on Home**:
    - Use one price format everywhere: "From ₹X".
    - Make all subtitles describe what goes in: "Shirts, trousers, bedsheets". Don't mix in benefits ("Back in 2 days").
    - Keep illustrations inside a fixed box in the bottom-right corner so they overflow the card edges evenly.
11. **Popular prices**:
    - Stop the bad hyphen break ("T-" / "shirt"): use a non-breaking hyphen or a shorter label.
    - "Full rate card" should use the same `primary` link style as the other links.
12. **Order ID**:
    - Use one style everywhere: a small monospace caption in `textSecondary`. Today it is large on the Orders list, mixed into the "Order ID001002" title, and plain sans in the help sheet.
    - The status title on order cards should drop one type size, so the status and the ID no longer collide.
13. **Imagery**: order thumbnails use line icons while the catalogue uses photos. Use the item photo, with the line icon only as a fallback.
14. **Icons that repeat**:
    - Notifications and Notification settings use near-identical bells. Use bell for Notifications and a settings or sliders icon for Notification settings.
    - "Your reports" and "Report a problem" use the same chat bubble as WhatsApp. Use a flag or alert icon for reports, and keep the bubble for WhatsApp.
15. **Order detail**:
    - The delivery code is teal. Use `primary`.
    - Write "Back by today" (lower-case t).
    - The note bubble repeats the step subtitle: drop it, or end it with a full stop.
    - Remove the WhatsApp row; the Help sheet already has it.
16. **Saved addresses**: the "Not in our area yet" tag is neutral grey. Use the warning (amber) tag, the same tone as the not-served banner.
17. **Pickup address (add address)**:
    - "Pickup address" appears twice (app bar title and the label above the heading). Keep only the "Where should we pick up?" heading.
    - "Turn on" in the location-blocked banner touches the right edge. Give it the same inner padding as the banner (`IdSpace.md`).
18. **Invite**: the display font's numerals in "₹50" look out of place. Use the tabular numeral style from the body font for money.
19. **Sign-in leftovers**:
    - The Verify button looks active with 0 digits typed. It should be disabled until 6 digits are entered.
    - With Apple or Google sign-in, the address step still says "Step 2 of 2", but there is no step 1. Hide the counter on that path.
    - "Use a different account" should clear the number already entered.

## Phase 3: Polish (states, motion, dark mode, details)

20. **Loading**: the catalogue skeleton is almost invisible on the tinted background. Use `surfaceVariant` blocks at full opacity with a shimmer. Hold off showing placeholder icons until the photo loads or fails, to avoid the flash of wrong art (for example, Shorts briefly showing the trousers art).
21. **Empty states**:
    - "No past orders yet" and "No offers right now" have no next step. Add a secondary "Book a pickup" button under Past orders.
    - Offers keeps its "pull to refresh" text.
22. **Address map with location blocked**: the rest of the screen is blank. Show the map centred on Hyderabad with a pin, so the screen doesn't look broken.
23. **Welcome (left over from the previous audit)**:
    - Swap the shirt icon on the times row for a clock.
    - Fade the content above the bottom buttons.
    - Show the terms text once only.
24. **Dark mode**:
    - Overall it holds up well (contrast is fine and the cards are separated).
    - Fix #6 and #7 above.
    - The white washing-machine photo is very bright on dark cards. Lower it to about 90% opacity in dark mode, or add a soft dark backdrop behind it.
25. **Catalogue title** is set lower than the other pushed-screen titles. Align it to the shared app-bar baseline.

### Design system updates needed

- `IdSize.stepperWidth`: one fixed width for the Add button and the quantity stepper.
- One `selected` pair (`primary` / `onPrimary`) for the segmented control and the bottom navigation.
- An `IdTag.warning` variant for "not in area" and "due" tags.
- An `IdText.orderId` style: monospace, caption size, `textSecondary`.
- Rule: yellow is for status and attention only, never for buttons.

---

## Design critique for each screen

| Screen | First impression | Works well | Main issues |
|--------|------------------|------------|-------------|
| Welcome | Calm, on-brand | Clear value, two big buttons | Phase III leftovers (#23) |
| Phone / code / Apple / Google | Clean after PR #86 | Social buttons below the number box | Verify button state, step counter, prefilled number (#19), guest context (#8) |
| Home | Busy when not served | Strong service photos, clear tiles | Crowded top (#1), rainbow search (#9), mixed prices (#10), yellow button (#2) |
| Choose items | Good | Real photos, "rough count is fine" note | Row jump (#5), skeleton (#20), title offset (#25) |
| Basket | Clear | Step 1 of 2, travel-charge line explained, nudge to free travel | Guest basket lost (F1) |
| Orders | Readable | Progress bars, Pay now on the card | Loud IDs and big status (#12), line icons (#13), segmented colour (#6) |
| Order detail | Informative but contradictory | Timeline, delivery code | Status mismatch and missing paid line (#3), teal code (#15), duplicated WhatsApp row |
| Bill | Tidy | Line items | No Pay button, pill alignment (#4) |
| Help | Good | WhatsApp first, FAQ accordion | FAQ hours (F3), dev contacts (F4), repeated icons (#14) |
| Notifications | Fine | Date grouping, unread dots | Old "partner" text (F2) |
| Offers | Fine | Friendly empty state | No next step (#21) |
| Invite | Good | Simple share | Numerals (#18) |
| Profile | Clean | Grouped list, version shown | Repeated icons (#14) |
| Saved addresses | Fine | Default tag | Grey "not in area" tag (#16) |
| Pickup address | Feels broken when location is blocked | Clear warning, search fallback | Blank screen (#22), repeated title and tight padding (#17) |
| Dark mode | Good overall | Contrast and card separation | #6, #7, bright photos (#24) |

### Top 3 priorities

1. Fix the guest basket bug (F1). It loses a sale at the moment of sign-in.
2. Clean up Home for addresses that aren't served (#1, F5). This is the first screen a new customer sees.
3. Make Order detail and Bill agree on what is paid and due, with a Pay button on both (#3, #4).
