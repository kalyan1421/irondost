# WhatsApp order updates and WhatsApp login codes: plan

15 Dec 2026. Status: plan, nothing built. This is the "official API later" half of the TASKS.md item "WhatsApp: click-to-chat link now, official API later".

## What we are building

1. **Order updates on WhatsApp.** The customer gets a WhatsApp message from IronDost when the order is placed, picked up, out for delivery and delivered, and when we need them to approve a new total. Push notifications and the in-app inbox stay as they are; WhatsApp is added next to them.
2. **Login code on WhatsApp.** A new (or returning) customer types their mobile number and gets the 6-digit sign-in code on WhatsApp instead of SMS. SMS through Firebase stays as the fallback.
3. **Welcome message for a new customer** (optional, phase 3). One message after the first sign-in.

Assumption: "new customer login inside WhatsApp" means the sign-in code arrives on WhatsApp. If it meant "tell the team on WhatsApp when a new customer signs up", that is a small add-on to the same module (see Phase 3).

## Decisions

| # | Decision | Status |
|---|---|---|
| D1 | Sending number | **Decided 15 Dec 2026: the support number +91 79934 34932**, kept in the WhatsApp Business app and connected to the API at the same time (Meta calls this "coexistence"). Customer replies keep landing in the app the team already uses |
| D2 | Who connects it | **Zernio** (already used for @iron_dost). It supports coexistence through Meta's Embedded Signup, passes Meta's charges straight to our WhatsApp Business Account with no markup, and includes 10,000 outbound messages a month. Our API talks to Zernio's API; Zernio talks to Meta |
| D3 | Opt-in wording | Proposed: one clear question at the first order, "Send order updates to WhatsApp on +91 …?" [Yes] [No], plus a switch in Account → Notifications |
| D4 | Welcome message | Proposed: skip in v1. Meta treats a welcome as marketing (about ₹0.86 + GST, needs marketing consent, may be throttled) |

## Phase 0: connect +91 79934 34932 (owner, about 1 hour + Meta review)

Checked 15 Dec: Zernio has no WhatsApp number connected yet (only Instagram iron_dost and YouTube).

**Before you start**
1. Accept the 14 Dec invite to the **iron_dost** business portfolio from your Facebook login. Without it, Meta's signup only offers "Create a business portfolio", which would make a second, separate portfolio.
2. Update the WhatsApp Business app on the phone that holds +91 79934 34932 (needs version 2.24.17 or newer). The number must be on the **WhatsApp Business** app, not plain WhatsApp, and in regular use for at least a week.
3. In the app, check the business profile: name **IronDost**, category, address, hours 10 am–9 pm, irondost.in. The API uses this profile.
4. Back up chats (Settings → Chats → Chat backup) as a precaution.
5. Note which computers use WhatsApp Web or Desktop: connecting logs them out, and you link them again afterwards.

**Connect (phone and laptop side by side)**
1. Zernio dashboard → Connections → WhatsApp, in the profile that holds iron_dost.
2. Log in with Facebook as an admin of the iron_dost portfolio and pick that portfolio.
3. Choose to connect your existing **WhatsApp Business app** (not a new number). Enter +91 79934 34932 and click Next.
4. Meta shows a QR code. On the phone: WhatsApp Business → camera icon at the top right (or Settings → Linked devices) → scan it.
5. Choose whether to share chat history (up to 6 months syncs). Read the list of app features that change, then confirm in the browser.
6. Re-link WhatsApp Web / Desktop on the team's computers.

**After connecting**
7. Meta Business Suite → WhatsApp Manager → Billing: add a payment method to the new WhatsApp Business Account. Meta bills templates there directly. You add the card; Claude never enters payment details.
8. Zernio → Billing: check a payment method is on file (needed only past 10,000 outbound messages a month).
9. Zernio → API keys: create a key **scoped to the IronDost profile only**, with publishing, ads, analytics and billing turned off. It goes into Render as `ZERNIO_API_KEY` (never into chat or git).
10. Open the WhatsApp Business app at least once every 13 days. If the app stays closed for about two weeks, Meta disconnects the API link and order messages stop. The API raises an alert if this happens (see the webhook below).

## Templates (submit in English first, Telugu as a second language version later)

Created through Zernio (`POST /v1/whatsapp/templates` or the dashboard); approval usually takes minutes to a day and arrives as the `whatsapp.template.status_updated` webhook. Utility templates must not contain offers or the FIRST50 code, or Meta reclassifies them as marketing.

| Name | Category | When | Text (draft) | Button |
|---|---|---|---|---|
| `order_placed` | Utility | `order.created` | Hi {{1}}, your IronDost order {{2}} is confirmed. Our team will pick up your clothes on {{3}}, {{4}}. | Track order → irondost.in/o/{{orderId}} |
| `order_picked_up` | Utility | first `order.intake_recorded` (has the count) | We have your clothes for order {{1}}: {{2}} items counted. We'll message you when they're on the way back. | Track order |
| `order_needs_ok` | Utility | `adjustment.changed` with PENDING_CUSTOMER | The total for order {{1}} is now {{2}}. Please open the order and approve it. Your bill stays the same until you do. | Review total |
| `order_out_for_delivery` | Utility | status → OUT_FOR_DELIVERY | Order {{1}} is on its way. Share code {{2}} with our team when they hand over your clothes. | Track order |
| `order_delivered` | Utility | status → DELIVERED | Order {{1}} is delivered. Total {{2}}, {{3}}. Thanks for choosing IronDost! | Rate us → /o/{{orderId}}?rate=1 |
| `order_cancelled` | Utility | status → CANCELLED (not by the customer) | Order {{1}} was cancelled. If you didn't expect this, just reply here. | — |
| `login_code` | Authentication | sign-in | Meta's fixed format: "{{1}} is your verification code. For your security, do not share this code." + "This code expires in 10 minutes." | Copy code |

Customers can reply straight to these messages: replies arrive in the WhatsApp Business app (and the Zernio inbox), so no "chat with us" button is needed.

Not sent on WhatsApp (push only, to keep it to about 4 messages an order): PROCESSING, READY_FOR_DELIVERY, reschedules, issue replies, refunds. Dues reminders can be added later as a utility template.

`{{3}}` in `order_delivered` is "paid" or "₹X due, pay in the app or in cash". Variables come from the same copy helpers the pushes use, so the wording stays in one place.

## How it fits the current code

| Today | What we add |
|---|---|
| `notifications/notifications.listener.ts` turns events (`order.created`, `order.status_changed`, `order.intake_recorded`, `adjustment.changed`) into inbox rows + FCM pushes | A second listener, `whatsapp/whatsapp.listener.ts`, on the same events. It queues a WhatsApp send; it never blocks or breaks the push |
| `order-emails` sends through Resend as a pg-boss job, turned off when the env key is empty | Same pattern: a `whatsapp-send` pg-boss queue with 3 tries, off until the `ZERNIO_*` env vars are set |
| `PushDelivery` records each push and its error | A `WhatsAppMessage` table records each message and its status from the webhook |
| Sign-in: Firebase phone OTP by SMS; admins with a password get a Firebase **custom token** from `AuthService.passwordLogin` | WhatsApp login reuses the custom-token route: the API checks the code, then mints a custom token for the customer's Firebase user |
| `/o/<orderId>` on irondost.in opens the order in the app (or a fallback page) | Template buttons link to `https://irondost.in/o/<orderId>` |

## Phase 1: order updates (developer, about 4 days)

Can start before Phase 0 finishes, using Zernio's WhatsApp sandbox and two team phones.

**Database (one migration)**
- `User`: `whatsappUpdates Boolean @default(false)`, `whatsappOptInAt DateTime?`, `whatsappOptOutAt DateTime?`.
- New `WhatsAppMessage`: `id`, `userId`, `orderId?`, `template`, `providerMessageId @unique` (Meta's wamid), `conversationId?`, `status` (QUEUED, SENT, DELIVERED, READ, FAILED), `errorCode?`, `createdAt`, `updatedAt`.

**API: new `apps/api/src/whatsapp/` module**
- `whatsapp.client.ts`: sends a template with `POST https://zernio.com/api/v1/inbox/conversations` (`accountId`, `participantId` = number in digits, `templateName`, `templateLanguage`, `templateParams`), 15 s timeout. Stores the returned `messageId` and `conversationId`.
- `whatsapp.templates.ts`: one function per template that returns the name, language and parameters; unit tested like `order-status-copy.spec.ts`.
- `whatsapp.listener.ts`: listens to the events above; sends only if the feature is on, the admin switch is on, the customer has a verified `phone`, `whatsappUpdates` is true, and the user is not a test account. Queues on `whatsapp-send` with the order id + template as the job key so nothing is sent twice.
- `whatsapp.webhook.controller.ts`: `POST /v1/whatsapp/webhook`, registered once in Zernio (`POST /v1/webhooks/settings`) for `message.sent`, `message.delivered`, `message.read`, `message.failed`, `message.received`, `whatsapp.template.status_updated`, `account.disconnected`. Checks `X-Zernio-Signature` (HMAC-SHA256 of the raw body, hex) with `ZERNIO_WEBHOOK_SECRET`; skips repeats by `X-Zernio-Event-Id`. It updates message status; a reply of STOP sets `whatsappUpdates=false`; `account.disconnected` sends an admin push and email ("WhatsApp is disconnected: open the WhatsApp Business app").
- Env (`config/env.ts`): `ZERNIO_API_KEY`, `ZERNIO_WHATSAPP_ACCOUNT_ID`, `ZERNIO_WEBHOOK_SECRET`. All default to empty = off, logged once at start like Resend.
- Settings: an admin switch "WhatsApp order updates" so the owner can stop all sends without a deploy.
- `GET/PATCH /v1/me` gains `whatsappUpdates`; setting it true writes `whatsappOptInAt`.

**Customer app (Flutter, Dart only)**
- Opt-in question on the order-placed screen of the first order (D3), and a switch in Account → Notifications. English + Telugu strings.
- Dart-only, so it can likely go out as a Shorebird patch on 2.4.3+114.

**Tests**
- Unit: template parameters for every status; listener skips when opted out, no phone, test user, switch off.
- e2e: place order → job queued with the right template; webhook with a wrong signature is rejected; STOP turns updates off.
- Live check on two team phones before turning it on for customers.

## Phase 2: login code on WhatsApp (developer, about 3 days)

**Flow**
1. Login screen: "Get code on WhatsApp" is the main button; "Send SMS instead" underneath.
2. App → `POST /v1/auth/whatsapp/start { phone }`. The API normalises the number (`normalizeIndianPhone`), applies limits (3 codes per number per 10 minutes, 10 per IP per hour), makes a 6-digit code, stores only its hash with a 10-minute expiry in a new `LoginCode` table, and sends the `login_code` template. Returns a `requestId`.
3. After 20 seconds the app shows "Didn't get it? Send SMS" and falls back to the current Firebase SMS flow. If the webhook reports `message.failed` (for example the number is not on WhatsApp), the app is told on its next check and switches to SMS straight away.
4. App → `POST /v1/auth/whatsapp/verify { requestId, code }`. 5 wrong tries ends the request. On success the API finds the Firebase user for that phone (`getUserByPhoneNumber`, or `createUser({ phoneNumber })` for a new customer), so SMS and WhatsApp sign-ins land on the **same** account, and returns `createCustomToken(uid, { wa_phone })`.
5. App calls `signInWithCustomToken`, then the existing `POST /v1/auth/session { app: CUSTOMER }`. New customers are created there exactly as today.
6. `auth/token-verifier.ts`: accept a `custom` provider token when it carries the `wa_phone` claim (only our API can mint it), as it already does for `pw_` admin tokens.

**Spike first (half a day):** send a real `login_code` through Zernio (authentication templates use Meta's copy-code button shape) and confirm on a device that a custom-token ID token passes `TokenVerifier` and that customers who signed in by SMS before keep their orders.

**Later:** Android one-tap autofill (needs the app's signing hash registered with the template).

## Phase 3 (later, optional)

- Welcome message for new customers (marketing template, D4).
- Team alerts on WhatsApp: "New order ID-1234" or "New customer signed up" to the owner's personal number. Today these already arrive by push and email.
- Telugu versions of every template.
- Admin order page: "WhatsApp: delivered / read / failed" per message.
- Weekly count of messages and cost in Insights.

## Cost (approximate, check Meta's rate card before launch)

Third-party summaries of Meta's India rates, Dec 2026: utility and authentication about ₹0.115 a message, marketing about ₹0.86, plus 18% GST. Meta bills these to the WhatsApp Business Account card. Zernio adds nothing until 10,000 outbound messages a month, then $1 per 10,000.

- About 4 utility messages per order ≈ ₹0.55 per order with GST.
- One login code ≈ ₹0.14.
- 300 orders and 150 sign-ins a month ≈ ₹185 a month.

## Risks

| Risk | What we do |
|---|---|
| The WhatsApp Business app is not opened for about two weeks and Meta unlinks the API | Open it at least every 13 days; the `account.disconnected` webhook alerts admins; push still covers customers |
| Customer's number is not on WhatsApp | Push and inbox still cover order updates; login falls back to SMS |
| Meta reclassifies a template as marketing | Keep templates plain: no offers, no "book again" |
| Two pings per event (push + WhatsApp) feel like too much | Review after two weeks; option to skip the push when WhatsApp was delivered |
| Someone spams the login endpoint to run up costs | Per-number and per-IP limits, codes stored hashed, alerts in logs when limits trip |
| The Zernio key leaks | Key scoped to the IronDost profile with other areas turned off; kept only in Render |
| Rates change | The admin switch stops all sends without a deploy |

## Order of work

1. Owner: Phase 0 (connect, billing, scoped key). Developer starts Phase 1 on the sandbox at the same time.
2. Submit templates once the number is connected.
3. Phase 1 API + migration, then the app opt-in, then turn it on for customers.
4. Phase 2 spike, then login.
5. Phase 3 items one by one.
