# Payment-collection alternatives to Razorpay for an unregistered individual (IronDost, Hyderabad), as of Dec 2026

Scope: sole owner, personal PAN + Aadhaar + savings account, possibly no GST. Volume: 50–300 orders/month at ₹300–600, roughly ₹15,000–₹1,80,000/month. Flutter app (iOS + Android), NestJS API.

Research ran 5 Dec 2026, mostly from vendor pages and Indian news. Many numbers are vendor marketing ("T&C apply"), so check them at signup. Items marked UNVERIFIED come from training knowledge or a single secondary source.

---

## 1. Direct UPI to the owner's own VPA (intent / deep link / static or dynamic QR): fees, verification, risks, NPCI rules

### Takeaway
UPI pay (push) payments to a personal VPA cost nothing, and P2P **collect** requests were banned from 1 Oct 2025. Intent and QR, where the customer pushes the payment, still work. The big weakness is verification. A personal VPA has no webhook or status API, so the app can't confirm payments reliably: screenshots can be faked, and SMS parsing is only a signal. NPCI's new P2PM ("person-to-merchant small merchant") category is the regulated home for a small unregistered seller. It has zero MDR up to ₹1 lakh/month of UPI QR inflow, and an account moves to P2M after 3 consecutive months above ₹1 lakh.

### Cited Findings
- NPCI circular of 29 Jul 2025: member banks and UPI apps must not initiate, route or process **P2P collect** requests from 1 Oct 2025. Merchant collect requests (Flipkart, IRCTC and similar) are not affected. P2P collect was previously capped at ₹2,000 per transaction and 50 successful per day. — [Business Today](https://www.businesstoday.in/personal-finance/banking/story/npci-to-tighten-upi-rules-peer-to-peer-collect-feature-to-end-in-october-489244-2025-08-13); [YourStory](https://yourstory.com/2025/08/npci-to-ends-p2p-collect-requests-on-upi-by-october-amid-fraud-concerns)
- Gateway docs say UPI **Collect**, where the customer types a VPA and approves a request, is being deprecated even for merchants. One gateway gives an effective date of 28 Feb 2026, and PayU says customers will no longer be able to start payments by typing a VPA manually. New builds should use intent or QR only. — (search snippet, exact page not opened) [PayU UPI collect docs](https://docs.payu.in/docs/collect-payments-with-upi-seamless); [Razorpay VPA validation](https://razorpay.com/docs/payments/payment-methods/upi/vpa-validation/). The exact date is UNVERIFIED.
- UPI limits: the standard cap is ₹1 lakh/day for P2P and P2M, banks can set lower caps, and limits apply per bank account, not per UPI ID. — [Paytm blog](https://paytm.com/blog/payments/upi/are-there-any-rules-for-using-multiple-upi-ids); [Cashfree UPI limits](https://www.cashfree.com/docs/payments/manage/payment-methods/upi-transaction-limits)
- Accounts that small shopkeepers used for collect requests are now treated as merchant accounts with separate rules. — [Business Today](https://www.businesstoday.in/amp/personal-finance/banking/story/npci-to-tighten-upi-rules-peer-to-peer-collect-feature-to-end-in-october-489244-2025-08-13)
- P2PM category: small merchants receiving up to ₹1 lakh/month through UPI QR straight into their bank account keep zero MDR. More than ₹1 lakh for 3 consecutive months moves the account to P2M, and acquiring banks/PSPs are expected to watch inward transaction velocity. Existing QR codes don't need re-registering. — [Inc42 MDR explainer](https://inc42.com/features/upi-mdr-regime-explained-heres-what-will-be-charged-after-oct-15/); [Business Today FAQ, 15 Sep 2026](https://www.businesstoday.in/personal-finance/story/upi-mdr-rules-rs12-on-rs3000-rs200-on-rs50000-and-rs300-cap-on-rs75000-payments-check-faqs-555724-2026-09-15) (secondary summaries of the NPCI FAQ, not the circular itself)
- Verifying payments to a personal VPA: an open-source self-hosted UPI "gateway" warns that browser callbacks, screenshots and SMS/email parsing are not conclusive proof of settlement. Its pattern is a unique payable amount using the paise digits, then matching the exact amount and UPI reference from the bank-credit SMS, sent by an Android relay to an authenticated endpoint, with HMAC-signed events. — [YouPI-PG wiki](https://github.com/youpi-pg/YouPI-PG/wiki); [NoxPay worker-upi docs](https://john-varghese-eh.github.io/NoxPay/docs/worker-upi)
- iOS: Flutter UPI packages note that iOS cannot return the transaction ID to the calling app. Only apps with whitelisted URL schemes (LSApplicationQueriesSchemes) can be detected. — [quantupi](https://pub.dev/documentation/quantupi/latest/index.html); [upi_intent](https://pub.dev/documentation/upi_intent/latest/)

### Inferences
- At 50–300 orders × ₹300–600 (₹15k–₹1.8L/month), IronDost sits near or above the ₹1 lakh P2PM line at the top of that range. Above it for 3 straight months, the bank or PSP would move the account to P2M, which needs full merchant KYC. A purely personal VPA used commercially at this volume is a grey area. I found no NPCI text that explicitly allows or bans a business using a personal (non-merchant) VPA, but the push to classify such inflows as P2PM/P2M is clear.
- Personal-VPA direct payment gives no machine-readable confirmation, so automating "mark order paid" means one of:
  - (a) customer-entered UTR plus manual or SMS cross-check;
  - (b) an Android SMS-relay phone parsing the bank's credit SMS, matched by unique amount and UTR;
  - (c) reconciling against the bank statement.

  All are fragile and spoofable (fake screenshots, edited SMS on the customer's side). None would be acceptable as the only check for prepaid orders, though they're fine as a pay-at-delivery confirmation that the rider sees on their own device.
- Bank flags: I found no authoritative source saying banks freeze savings accounts for "many small UPI credits". The risk is real anecdotally, mostly from cyber-crime complaint liens when a fraud-tainted payer sends money. Treat this as a risk without hard evidence.

### Gaps
- Primary NPCI circular text on the P2PM category, including whether KYC beyond the bank account is needed, wasn't retrieved. The figures come from news FAQs.
- No official NPCI or bank statement on whether a business may use a personal P2P VPA. I didn't find a primary source.
- Exact date of the merchant UPI Collect deprecation (28 Feb 2026) wasn't verified on a primary page.

---

## 2. Merchant QR apps for individuals (PhonePe Business, Paytm for Business, BharatPe, Google Pay for Business)

### Takeaway
These apps onboard individuals or proprietors with PAN plus a bank account, and accept a **non-GST declaration** in place of GST. UPI QR acceptance at this ticket size is zero MDR. They give SMS and push alerts to the merchant, but I found no evidence of a webhook or status API on the free QR product for non-GST individuals. API access means signing up for that company's **payment gateway** product, which is a separate KYC.

### Cited Findings
- Paytm Merchant UPI setup needs PAN, business proof, and a GST certificate **or GST declaration if not registered**. — [Paytm blog](https://paytm.com/blog/payments/upi/setup-merchant-upi-on-paytm)
- Paytm for Business sends SMS and push notifications for each payment, and QR collections go to the registered bank account. The help desk says notifications can be missed because of network issues even when settlement happens. — [App Store listing](https://apps.apple.com/in/app/id1351301966); [Paytm Business helpdesk](https://business.paytm.com/blog/merchant-support)
- Paytm's API route is its Payment Gateway (merchant dashboard, KYC, MID, API keys), not the QR app. — [Paytm blog](https://paytm.com/blog/payments/upi/setup-merchant-upi-on-paytm)
- PhonePe says merchant onboarding from KYC to QR generation takes 1–3 business days. — [PhonePe Business UPI article](https://business.phonepe.com/articles/upi-for-business-how-to-set-up-accept-payments-and-grow-collections)

### Inferences
- A free merchant QR (PhonePe Business / Paytm / BharatPe / GPay for Business) is the cleanest legal upgrade from a personal VPA. It's a P2PM/P2M merchant VPA, zero MDR at ₹300–600 tickets, and settles to the savings account. It fits **pay-at-doorstep** (rider shows the QR, the soundbox or app confirms aloud) but doesn't give the NestJS server automatic confirmation.
- A dynamic QR with the order ID in `tr`/`tn` only helps if the provider reports that reference back through an API, which needs the PG product.

### Gaps
- BharatPe and Google Pay for Business onboarding requirements and API availability weren't checked (tool budget).
- Whether PhonePe Business or Paytm expose transaction-status APIs to small QR merchants without PG onboarding: no official docs found.

---

## 3. Payment gateways that onboard individuals: fees, KYC, settlement, savings account, webhooks, Flutter

### Takeaway
**Cashfree** is the best-documented fit. It onboards individuals, GST is optional, there's no setup fee, a new-merchant offer gives **0% platform fee on the first ₹20 lakh of GMV** (sign-ups on or after 21 Jul 2026, offer runs till 31 Mar 2027), the standard rate after that is 1.95%, and activation takes about 24 working hours. PhonePe PG lists 1.99% standard with zero setup and zero AMC, but its individual eligibility isn't documented. Stripe India is still invite-only. Every gateway has server-side webhooks and status APIs, which solves auto-confirmation. The catch is a percentage fee unless UPI is priced at 0%.

### Cited Findings
- **Cashfree**:
  - Individuals can sign up using personal address proof instead of business registration. GSTIN is not mandatory. Activation typically takes 24 working hours after documents are submitted. — [Cashfree onboarding FAQ](https://www.cashfree.com/docs/help/onboarding-related/onboarding-faqs); [Cashfree account FAQ](https://www.cashfree.com/docs/help/account/faq)
  - Pricing: 1.95% standard; corporate cards 2.25%; Diners 2.95%; international 2.99%. UPI is "as per the applicable law". Setup fee ₹0. Instant settlement is a 0.30% platform fee. The festive offer gives T+1 by 8 pm.
  - New-merchant offer: zero platform fee on the first ₹20 lakh of GMV, for sign-ups on or after 21 Jul 2026, till 31 Mar 2027. It excludes Amex, Diners, corporate cards and pay later, and is withdrawn if credit cards are 60% or more of GMV. 18% GST applies on fees. — [Cashfree pricing](https://cashfree.com/payment-gateway-charges)
- **PhonePe PG**: Standard Plan 1.99%, zero setup fee, zero AMC, "T&C apply". The page doesn't list per-method rates, settlement time or eligibility. — [PhonePe PG pricing](https://business.phonepe.com/payment-gateway/pricing)
- PhonePe's own article (May/Jun 2026) says individuals and unregistered businesses can sign up with personal PAN, Aadhaar and a savings or current account at several gateways. It names Cashfree, PayU and Razorpay, not PhonePe. International payments need GST plus a current account, and unregistered accounts often get lower monthly limits, for example ₹50,000, until more business proof is given. — [PhonePe Business article](https://business.phonepe.com/articles/payment-gateway-without-gst-do-you-need-registration-to-accept-payments)
- **PayU**: 2% on domestic cards, netbanking and wallets; 3% on EMI, Amex, Diners and international; plus GST. UPI pricing varies by business. **Instamojo**: 2% + ₹3 per transaction plus GST, no setup fee. **Easebuzz**: "from 1.5%". All three figures come from third-party or vendor blogs. — [Wise blog](https://wise.com/in/blog/best-small-business-payment-gateway); [Wise on Instamojo](https://wise.com/in/blog/instamojo-payment-gateway-pricing-charges-features); [Easebuzz SME](https://easebuzz.in/explainers/sme/payment-gateway-for-small-business/)
- **Stripe India**: invite-only since May 2024. New Indian accounts must contact sales. Mandatory video-KYC liveness checks apply from 1 Jan 2026 under revised RBI PA guidelines. — [Stripe support](https://support.stripe.com/questions/stripe-accounts-are-invite-only-in-india); [Stripe video KYC](https://support.stripe.com/questions/video-kyc-for-india-onboarding)
- **RBI PA Directions, 2025** (15 Sep 2025, page updated Nov 2026): lighter KYC for "small merchants" (turnover up to ₹40 lakh domestic), where the PA verifies PAN and an Officially Valid Document of the proprietor. Full KYC for new merchants from 1 Jan 2026. — [RBI Master Direction](https://rbi.org.in/Scripts/BS_ViewMasDirections.aspx?id=12896); [Ikigai Law via Mondaq](https://www.mondaq.com/india/financial-services/1681402/rbi-rewrites-the-payment-aggregator-rulebook)
- **UPI MDR status**:
  - NPCI notified 0.4% MDR on P2M UPI payments **above ₹2,000**, capped at ₹300, originally from 15 Oct 2026. P2PM small merchants are exempt. — [Inc42](https://inc42.com/buzz/npci-sets-0-4-mdr-on-p2m-upi-transactions-over-₹2000/)
  - As of 4 Dec 2026 it had **not** taken effect. The rollout is now "likely" around 1 Apr 2027, after state elections. — [Business Today, 4 Dec 2026](https://www.businesstoday.in/latest/economy/story/mdr-on-upi-likely-to-come-after-up-elections-heres-what-we-know-571167-2026-12-04); [Outlook Money](https://www.outlookmoney.com/news/upi-mdr-rollout-likely-from-april-1-what-changes-for-merchants-and-customers)
  - A secondary source says a 13 Oct 2026 NPCI release deferred the start. — [Analytics Insight](https://www.analyticsinsight.net/fintech/top-5-payment-gateways-for-indian-startups-for-2027-pricing-features-and-which-one-wins)

### Inferences
- IronDost tickets (₹300–600) are far below ₹2,000, so **the NPCI MDR would not apply even after rollout**. Gateways still charge their own platform fee on UPI unless they advertise 0%. Cashfree's ₹20 lakh zero-fee offer covers IronDost's whole expected GMV until 31 Mar 2027. After that, about 1.95% + 18% GST is roughly ₹6.9 on a ₹300 order and ₹13.8 on a ₹600 order.
- Approximate monthly fee at 1.95% + GST (~2.3%): ₹15k GMV costs about ₹345, and ₹1.8L GMV costs about ₹4,140.
- Webhooks and status APIs are standard on Cashfree, PhonePe PG, PayU and Paytm PG. This is what gives automatic "order paid". The NestJS server should verify the webhook signature and call the order-status API before marking an order paid.
- Flutter SDKs (UNVERIFIED, from training knowledge, not checked this session): Cashfree `flutter_cashfree_pg_sdk`, PhonePe `phonepe_payment_sdk`, Paytm `paytm_allinonesdk`. All are on pub.dev, and Razorpay `razorpay_flutter` is already familiar. Check current versions and iOS support on pub.dev.

### Gaps
- Cashfree's exact individual document list and whether a savings account is explicitly accepted: the vendor FAQ implies yes, but I found no explicit "savings OK" line.
- PhonePe PG, Paytm PG and Easebuzz individual (non-proprietor) eligibility and settlement T+? aren't documented on their pricing pages.
- CCAvenue and BharatPe PG weren't researched.
- Gateway UPI-specific rates (whether 0% outside promotions) are unclear for all vendors.

---

## 4. Apple App Store / Google Play rules and iOS UPI intent

### Takeaway
Laundry is a physical service consumed outside the app. Apple **requires** non-IAP payment for it (3.1.3(e)), and Google Play **forbids** Play Billing for physical services. UPI and gateways are fully allowed. On iOS, UPI intent works through app URL schemes, but the calling app gets no transaction ID back, which is another reason to confirm on the server.

### Cited Findings
- Apple 3.1.3(e): apps selling physical goods or services consumed outside the app **must use purchase methods other than in-app purchase**, such as Apple Pay or traditional card entry. — [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)
- Google Play: "Google Play's billing system must not be used" for "the purchase of physical services". — [Play Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738)
- iOS schemes listed by Flutter packages: `upi`, `gpay`, `phonepe`, `paytmmp`, `bhim`, `cred`, `amazonpay`, `mobikwik`. One fork changed `gpay://` to `gpay://upi` to detect Google Pay reliably. Some packages use `paytm` or `googlepay` instead, so the lists aren't consistent. Android 11+ needs a `<queries>` block. — [flutter_upi_gateway](https://pub.dev/packages/flutter_upi_gateway); [upi_intent_cred](https://pub.dev/packages/upi_intent_cred); [upi_intent](https://pub.dev/documentation/upi_intent/latest/)
- On iOS there's no way for the calling app to know the transaction ID. — [quantupi](https://pub.dev/documentation/quantupi/latest/index.html)

### Inferences
- Gateway SDKs (Cashfree, PhonePe) handle the UPI intent on iOS themselves and confirm on the server, so the iOS limitation matters only for the DIY personal-VPA route.
- Memory note: iOS 2.2.0 was rejected under 5.1.1(v), login before prices. That's unrelated to payments but relevant to review risk.

### Gaps
- Google Pay's official iOS URL scheme (`tez://` vs `gpay://`) isn't confirmed by Google docs.

---

## 5. Tax / GST and bank scrutiny (brief)

### Takeaway
GST registration for services is mandatory only above ₹20 lakh aggregate turnover in Telangana (normal-category state). IronDost's ≤ ₹21.6 lakh/year top case sits right at that line. Gateways take a non-GST self-declaration at onboarding.

### Cited Findings
- Gateways generally accept a self-declaration of GST non-registration below the threshold. — [Cashfree blog on documents](https://www.cashfree.com/blog/documents-required-for-payment-gateway-in-india/)
- Unregistered businesses can't claim input credit on the 18% GST charged on gateway fees. — [PhonePe Business article](https://business.phonepe.com/articles/payment-gateway-without-gst-do-you-need-registration-to-accept-payments)
- Under the RBI PA directions, "small merchant" lighter KYC applies up to ₹40 lakh turnover. — [Mondaq](https://www.mondaq.com/india/financial-services/1681402/rbi-rewrites-the-payment-aggregator-rulebook)

### Inferences
- 300 orders × ₹600 × 12 = ₹21.6 lakh/year crosses the ₹20 lakh services threshold (UNVERIFIED that the threshold is still ₹20 lakh in Dec 2026, but it is long-standing law under Sec 22 CGST). Plan for GST registration if volume reaches the high end. Business income received into a personal savings account is still taxable as business income and shows up in AIS/26AS-type reporting, so keep records.

### Gaps
- No primary-source check on the current GST threshold or bank-level scrutiny rules for high-frequency credits to savings accounts.

---

## 6. Recommendation for IronDost (50–300 orders/month, ₹300–600)

### Takeaway
Go with **Cashfree PG as an individual, non-GST, settling to the savings account**. It's effectively free until 31 Mar 2027 under the ₹20 lakh zero-fee offer, then about 1.95% + GST. Webhooks plus a status API keep automatic "paid" marking. Use UPI intent/QR as the default method inside the SDK. Pair it with a **free merchant QR (PhonePe Business or Paytm for Business) carried by riders for pay-at-pickup/delivery**, marked paid by the rider or admin in the app. Avoid a raw personal VPA as the primary prepaid channel.

### Cited Findings
- Supporting facts are cited in sections 1–4: Cashfree individual onboarding and offer, P2PM ₹1 lakh/month zero-MDR rule, the MDR not applying under ₹2,000, and no tx-ID return on iOS for direct UPI.

### Inferences
- Option ranking (direct / cheap / low paperwork / auto-confirm):
  1. **Cashfree PG (individual)**: auto-confirm yes; fee 0% now, ~2.3% incl. GST later; KYC PAN + Aadhaar + bank, about 1 day; settlement T+1 to bank. Best overall.
  2. **PhonePe PG**: similar (1.99% std, 0 setup/AMC). Individual eligibility unconfirmed, so it's the fallback if Cashfree KYC fails.
  3. **Merchant QR app** (PhonePe Business / Paytm): 0 fee, low paperwork, money straight to bank. No server confirmation, so use it only for in-person collection.
  4. **Personal VPA plus UPI intent plus SMS-relay matching**: 0 fee but fragile verification, spoofing risk, P2PM reclassification above ₹1 lakh/month, and a policy grey zone. Not recommended as primary.
  5. **Stripe**: not available (invite-only). **Instamojo/PayU**: viable but no better than Cashfree on fees.
- Keep the existing Razorpay integration as the pattern: the backend already has a webhook and order-status flow, so swapping providers is an adapter change. Note the memory says Razorpay payload data is cleared on account deletion, so mirror that for any new provider.

### Gaps
- Live verification of Cashfree's offer terms and individual KYC flow needs an actual sign-up attempt by the owner.
