# Admin app: design audit and critique (9 Dec, after G32)

**Build:** IronDost Admin 1.0.0+1 (dev), `main` after PR #74. **Device:** iPhone 17 simulator, light and dark mode, local API.
**Screens walked:** Splash, Sign-in (empty, validation, wrong password, server down), Today, Orders, New order, More (all 15 rows), a More sub-page (Settings), Me, Sign-out dialog, push permission prompt.
**Stage:** shell and sign-in only. Today, Orders and New order are placeholders until G33–G35, so this audit judges the frame every later screen sits in.

## Overall impression

A calm, on-brand frame. It uses the same tokens, fonts and blue as the customer app. It shows clear inline errors, asks before sign-out, and has a dark mode that was actually designed. The biggest problem is a tall empty white band above the tab bar on every light-mode screen. After that, staff can see developer wording ("admin API", "follow-up task").

## What works

- Sign-in errors are plain and placed well: inline "Enter your email address." per field, and a banner for "Incorrect email or password." Return on the password field submits.
- The email keyboard has an @ key, and the password field offers iOS Passwords autofill.
- Push permission is asked only after sign-in, not at first launch.
- Sign-out asks first, in words a busy person understands ("You will need to sign in again to manage orders.").
- Dark mode: real surfaces, soft red for Sign out, and the indicator pill keeps contrast. It is not a plain colour inversion.
- More groups its 15 screens under four headings (Operations, Storefront, Reports and logs, Administration). Each row has one icon style and a chevron, and is easy to scan.

## Usability

| Finding | Severity | Recommendation |
|---|---|---|
| **Empty band above the tab bar (light mode).** The tab area takes about 162 pt at the bottom. The token is 64 pt plus the 34 pt home indicator. About 64 pt of plain white sits above the icons on every screen, so lists will lose a row. In dark mode the band is there but hidden because the colours match. | 🔴 Critical | Find the extra height in `lib/app/shell.dart` (the `DecoratedBox` → `MediaQuery` → `NavigationBar` wrapper; check for a second bottom inset or a nested `Scaffold`). Add a widget test that pumps the shell and asserts the bar plus safe area equals `IdSize.bottomNav` + bottom padding. |
| **Developer wording on screens staff will see.** Settings and the other More pages say "Settings will be connected to the admin API in a follow-up task". New order says "in an upcoming update". | 🟡 Moderate | Use one placeholder line for unbuilt pages: "This screen is on its way. Use the web admin for now." Drop "API" and "task". Each screen loses the placeholder when its task (G33–G38) lands. |
| **"You are offline" when the server is down.** With the phone online and the API stopped, sign-in said "You are offline. Check your internet connection". That sends the admin to check Wi-Fi when the fault is ours. | 🟡 Moderate | Show "offline" only when the device has no network. For a refused connection or a 5xx, show "Can't reach IronDost right now. Try again in a minute." (`signInErrorServer` already exists). Prove it with a unit test on the `ApiFailure` mapping first. |
| The first tap after launch, and the first tap right after sign-in, were sometimes ignored. | 🟢 Minor (check on a real phone) | Probably the splash or redirect transition taking the tap. Re-check on a device in G39 before acting. |

## Visual hierarchy

- **What the eye lands on first:** on Sign-in, the blue Sign in button, which is right. On the tabs, the large page title, then the empty-state icon. That is fine for placeholders, but Today (G33) must lead with the next job, not the title.
- **Reading flow:** tab pages are left-aligned and line up with the 16 pt content edge. Sub-pages (from More) put the title at about 72 pt, after the back arrow, so the title edge jumps when you open a page.
- **Emphasis:** on Me, the app version appears twice (the "App version" row and the grey footer "IronDost Admin · 1.0.0+1").

## Consistency

| Element | Issue | Recommendation |
|---|---|---|
| Sub-page app bar | The title jumps from x=16 on tabs to about x=72 on sub-pages. | Keep the back arrow, and set `titleSpacing: 0` so the title sits next to the arrow. That is how both the iOS and the customer-app back pages look. |
| Me: version | Shown twice. | Keep the row and remove the footer line. |
| Me: "Live updates: connected" | Status is in words only. | Add a small status dot (green connected, amber reconnecting, grey off) using the existing status colours, and keep the words. |
| Me: "Environment · dev" chip | Fine for dev builds. | Check that it is hidden in prod builds (add a widget test). |

## Accessibility

- **Contrast:** body text and muted text on the backdrop pass in both themes. The red error text on the pink banner is about 5:1, which passes.
- **Touch targets:** tab items, More rows (about 60 pt) and form fields (about 52 pt) are all at least 44 pt.
- **Text scale:** the tab labels clamp the text scaler. Check one screen at the largest Dynamic Type in G39.

## Priority fixes, in order

1. **Tab bar height** (critical, every screen). Test first, then fix.
2. **Offline vs server-down message.** Test first, then fix.
3. **Placeholder wording** on unbuilt pages.
4. **Sub-page title spacing, Me version duplicate, live-updates dot.**

Items 1–4 are small and touch the same shell files as G33, so they go **into the G33 brief** as "fix first" items. Each one gets a failing test before the fix (TDD).

## TDD rule for G33 onward

Each Gemini brief lists the tests to write **before** the code:
- one test that fails today for each fix above (bar height, error mapping, placeholder copy, prod hides env chip)
- for each new screen: a widget test for loading, empty, error and data states, plus one test that drives the main action through the real providers (as `providers_wiring_test.dart` does)
- Claude checks the failing run is in Gemini's notes (or reproduces it), then reviews and taps every screen on the simulator.
