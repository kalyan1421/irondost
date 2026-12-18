# Phone OTP verification options in India for a sole owner with no company or GST (IronDost, Dec 2026)

Scope: India-only phone verification for a Flutter app with a NestJS API, excluding Firebase Phone Auth. Research done 5 Dec 2026 with about 20 searches and fetches. Most pricing comes from vendor pages, which are often inconsistent with each other. Treat every rupee figure as "check in the dashboard before committing".

## 1. TRAI DLT rules: is DLT mandatory for OTP SMS, and can an individual register?

### Takeaway
Every commercial or transactional SMS, OTPs included, sent on Indian domestic routes needs a DLT-registered entity, header and template. The owner does not have to be the one registered, though. Aggregators that send under their own registered entity and templates, or over international (ILDO) routes, let a customer skip DLT entirely. A sole proprietor can probably self-register on DLT without GST using personal PAN, Aadhaar and address proof. The sources conflict, it costs about ₹5,900 on Jio, and it takes about 1–2 weeks, which is the paperwork the owner wants to avoid.

### Cited Findings
- DLT is a TRAI-mandated registry for every entity sending commercial SMS in India. Senders register their business entity, header (sender ID) and each message template. — [2Factor homepage](https://2factor.in/v4/index.html)
- Fast2SMS's own OTP FAQ answers "Can I send OTP SMS without DLT registration?" with "No" for its normal DLT route. — [Fast2SMS OTP page](https://www.fast2sms.com/otp) (via search snippet)
- Twilio says "No DLT registration is required for international routes". Domestic routes need company and Sender ID registration on the operators' DLT portals, and Twilio supports only alphanumeric sender IDs domestically. — [Twilio India SMS guidelines](https://twilio.com/guidelines/in/sms)
- Plivo: "Domestic India SMS that needs DLT registration is not currently available through Plivo". Verify traffic goes over ILDO routes using Plivo-registered sender IDs. — [Plivo Verify availability docs](https://docs.plivo.com/docs/programmable-api/verify/availability.md)
- One 2026 vendor guide says proprietorships and individuals can register on DLT without GST, while companies and LLPs need GST. — [SMSGatewayHub Jio DLT 2026 guide](https://crm.smsgatewayhub.com/knowledge-base/article/jio-dlt-registration-process-2026-complete-step-by-step-guide)
- Documents commonly listed for a proprietor are personal PAN, Aadhaar, business address proof (electricity bill or rent agreement), GST if applicable, and a cancelled cheque or bank statement. — [MSG91 DLT required documents](https://msg91.com/help/dlt-registration-in-india/step-by-step-guide-to-implement-dlt-in-sms/Required-Documents---DLT-Registration); [SMSGatewayHub 2025 guide](https://crm.smsgatewayhub.com/knowledge-base/article/dlt-registration-in-india-complete-step-by-step-guide-2025)
- Vilpower (Vodafone Idea): one guide says a sole proprietor does not need a business PAN, LOA or authorised signatory letter. An older guide says individuals with no company address proof (firm registration or GST certificate) "cannot apply". The sources conflict. — [Digimiles Vilpower guide (mirror)](https://destructoidmod.netlify.app/host-https-www.digimiles.in/vilpower-dlt-registration)
- Jio fee is about ₹5,900 + GST, with a review in 3–5 business days. The full process, including header and template approval, takes about 5–10 working days. — [SMSGatewayHub Jio DLT 2026](https://crm.smsgatewayhub.com/knowledge-base/article/jio-dlt-registration-process-2026-complete-step-by-step-guide)
- Annual renewal is said to cost ₹2,500–₹5,000 depending on the operator. This comes from a low-detail secondary source. — [sent.dm India SMS pricing](https://www.sent.dm/resources/india-sms-pricing)

### Inferences
- For IronDost, self-registering on DLT is possible but contradicts the "no paperwork" requirement. It means a one-time fee of about ₹5,900, roughly 2 weeks, address proof, and template approvals, plus the 2024–25 URL and callback whitelisting and chain-binding chores (section 4).
- The realistic no-paperwork SMS paths are (a) aggregators sending under their own DLT entity with fixed shared templates (Message Central VerifyNow) and (b) international/ILDO routes (Twilio, Plivo Verify), which cost far more per SMS.

### Gaps
- No primary TRAI or operator-portal page was fetched that confirms individual eligibility and the exact fee on all four portals (Jio TrueConnect, Vilpower, Airtel, BSNL). Vendor guides only.
- Whether operators will scrutinise or block shared-template OTP traffic sent on behalf of unregistered businesses is not documented anywhere I found.

## 2. Providers that let you send OTPs without your own DLT

### Takeaway
Only a few options truly need no DLT from the customer. Message Central VerifyNow uses shared sender IDs and fixed templates, at about ₹0.30 per delivered OTP. Fast2SMS Quick SMS uses random numeric senders at ₹7 per SMS (₹5 on an older page). Twilio and Plivo Verify use international routes at about $0.05–0.08+ per message, and Plivo Verify is sales-gated. 2Factor, MSG91 and Fast2SMS's normal OTP route all need your own DLT for production, though they offer to do the DLT filing for you.

### Comparison table

| Provider | Customer DLT needed? | Price per OTP (India) | Sender ID shown | Signup / KYC | Notes |
|---|---|---|---|---|---|
| Message Central VerifyNow | No | "Starts at" INR 0.30 per delivered OTP (about $0.00332); only delivered OTPs are billed | Shared sender IDs; fixed template, and brand name can be added after first top-up | KYC not stated on pricing page | Free test credits; no setup or monthly fee; pay-as-you-go |
| Fast2SMS Quick SMS (route=q) | No | ₹7.00 per SMS (one page says ₹5) | Random numeric sender | Needs ₹100+ first transaction; KYC not stated | Free text, so you generate the OTP; send one number per request |
| Fast2SMS DLT OTP route | Yes | ₹0.25, falling to ₹0.11 with larger recharges | Your DLT header | — | FAQ says OTP without DLT is "No" |
| 2Factor.in | Yes (it offers free DLT onboarding) | ₹0.16 per delivered SMS OTP; voice OTP ₹0.34 (other pages: ₹0.12 / ₹0.15) | Your header | Individual KYC not stated | "No setup fees, no monthly minimums" |
| MSG91 OTP Widget | Yes for production; MSG91 default template allowed "till your template is not approved on DLT" | Widget free; SMS per rate card (competitor estimate about ₹0.13–0.15); email OTP ₹0.03; +18% GST | Your header | Not found | Multi-channel widget (SMS, WhatsApp, email, voice) |
| Twilio Verify | No on international routes | $0.05 per successful verification + channel cost; India SMS about $0.0832 per message international (snippet ambiguous) | Twilio international sender | Twilio account (card); individuals generally allowed (not verified) | Expensive at about ₹10+ per verification |
| Plivo Verify | No (Plivo-registered sender IDs, ILDO) | From USD 0.08 per message (docs); pricing page says $0.0055 (conflict) | Plivo sender | "Verify access is provisioned through our sales team", with no self-serve signup | Probably not viable for a tiny business |

### Cited Findings
- VerifyNow: "you do not need a Sender ID or DLT registration to start sending OTPs in India". Shared sender IDs are used, and the sender ID and template are fixed, with brand name addable after first top-up. "You only pay for successfully delivered OTPs". OTP SMS starts at INR 0.30. Free test credits, no setup or monthly fees. — [Message Central India pricing](https://www.messagecentral.com/en-in/product/verify-now/pricing/india)
- VerifyNow overview: "It removes the need for DLT registration, sender IDs, and template approvals." The pricing block contained placeholder lorem ipsum text, so the figures may not be final. — [Message Central India overview](https://www.messagecentral.com/en-in/product/verify-now/overview-india)
- Message Central's own blogs quote inconsistent figures (₹0.12, ₹0.20, ₹0.10 at volume), which contradict the ₹0.30 on the pricing page. — [Message Central SMS OTP pricing blog](https://www.messagecentral.com/en-in/blog/sms-otp-pricing-india)
- Fast2SMS Quick SMS: "Quick SMS sends any business text, including an OTP, without DLT". Costs ₹7.00 per SMS on every plan, "random numeric sender", and needs a ₹100 transaction first. — [Fast2SMS OTP without DLT](https://www.fast2sms.com/OTP-SMS-via-API-without-DLT-Registration); an older help page says ₹5 per SMS — [Fast2SMS quick SMS](https://www.fast2sms.com/quick-sms-without-dlt)
- Fast2SMS DLT OTP route costs ₹0.25, falling to ₹0.11 with larger recharges. — [Fast2SMS OTP pricing comparison](https://www.fast2sms.com/help/?p=16463)
- 2Factor: "SMS OTP ₹0.16", "voice OTP fallback (₹0.34 per delivered call)", "No setup fees, no monthly minimums". It handles DLT "end-to-end (entity registration, headers, template approval, DND scrubbing)". — [2Factor llms.txt](https://2factor.in/llms.txt); other 2Factor pages list ₹0.12 and ₹0.15 — [2Factor homepage](https://2factor.in/v4/index.html), [2Factor SMS API](https://2factor.in/v3/sms-api)
- MSG91: OTP widget/SDK usage is free with no monthly fee; email OTP is 0.03 INR; other channels are per rate card; prices exclude 18% GST. — [MSG91 OTP widget pricing](https://msg91.com/in/pricing/otpwidget). A default SMS template is usable until your DLT template is approved — [MSG91 SendOTP help](https://msg91.com/help/sendotp)
- Twilio Verify: $0.05 per successful verification + $0.0034 per authentication template message (US list). — [Twilio Verify pricing](https://www.twilio.com/en-us/user-authentication-identity/pricing/verify); India SMS page — [Twilio India SMS pricing](https://twilio.com/en-us/sms/pricing/in)
- Plivo Verify: ILDO routes "starting at USD 0.08 per message"; no sender registration, template approval or end-user KYC by the customer; sales-provisioned only. — [Plivo Verify availability](https://docs.plivo.com/docs/programmable-api/verify/availability.md)

### Inferences
- For about 300–1,000 logins a month, VerifyNow at ₹0.30 costs about ₹90–₹300 a month, probably the cheapest truly no-DLT SMS. The downside is a generic shared sender and template, with no "IronDost" header until after a top-up.
- Fast2SMS Quick SMS at ₹7 costs ₹2,100–₹7,000 a month at the same volume. It also uses random numeric senders that users may distrust and that Android SMS Retriever autofill will still match only if the app hash is in the text. Treat it as an emergency fallback only.
- Twilio and Plivo international routes are workable but cost roughly 30x more than VerifyNow.

### Gaps
- Signup KYC for individuals (PAN or Aadhaar upload, business proof) at Message Central, 2Factor and MSG91 was not documented on the pages fetched. The owner should test signup.
- No independent delivery-rate data for India. All reliability claims ("high delivery reliability") are vendor marketing.
- Not researched in depth: Vonage/Sinch Verify, Bird, Exotel, Textlocal. Textlocal India was absorbed into Tanla years ago (from memory, unverified).
- Whether VerifyNow's fixed template supports the Android SMS Retriever app hash (needed for autofill) was not found.

## 3. Non-SMS alternatives: WhatsApp, Truecaller, missed call, email, Google, OTPless

### Takeaway
WhatsApp authentication templates are the cheapest at about ₹0.115 per delivered message on Meta's 2026 INR card, and need no DLT. An unverified new business portfolio starts with a 250 business-initiated messaging limit, and the sources disagree on whether business verification is needed to grow past it. Without GST or company documents, Meta business verification may be hard, though it is not required just to start. Truecaller's SDK is reported free (old sources) and does missed-call or SMS verification for non-Truecaller users in India. MSG91 email OTP costs ₹0.03. OTPless is still operating as of 2026 (WhatsApp auth and silent network auth); pricing is not published.

### Cited Findings
- WhatsApp India domestic authentication is about ₹0.1150 ($0.0014) per delivered message on Meta's INR card effective 1 Oct 2026, according to several secondary sources. AiSensy lists ₹0.145. — [MyOperator 2026](https://myoperator.com/blog/whatsapp-business-api-pricing-india-2026); [instantdm](https://instantdm.com/blog/whatsapp-business-api-pricing-2026-india-october-update); [AiSensy pricing](https://aisensy.com/pricing)
- Meta's official pricing page links the rate cards but does not show figures inline. It shows INR billing for India from 1 Jan 2026, an India authentication-international rate change ("Higher") on 1 Apr 2026, and monthly volume tiers for India authentication. Eligible accounts must migrate to INR by 31 Dec 2026, or non-INR messages stop on 1 Jan 2027. — [Meta WhatsApp pricing docs](https://developers.facebook.com/documentation/business-messaging/whatsapp/pricing.md)
- Authentication-international rate to Indian numbers is about ₹2.4971, which only applies when the business's primary location is outside India. — [MyOperator 2026](https://myoperator.com/blog/whatsapp-business-api-pricing-india-2026)
- Meta messaging limits: "newly created business portfolios have a messaging limit of 250", which can scale to 2,000 and 10,000. — [Meta messaging limits](https://developers.facebook.com/documentation/business-messaging/whatsapp/messaging-limits). WATI says business verification has not been mandatory to raise the limit since Nov 2023. — [WATI support](https://support.wati.io/en/articles/11463211-how-to-increase-your-whatsapp-messaging-limit-without-meta-business-verification). Clickatell says unverified accounts are capped at 250. — [Clickatell guide](https://guides.clickatell.com/clickatell-portal-user-guide/setup-your-channels-and-products/whatsapp/get-business-verified)
- Fast2SMS WhatsApp OTP costs ₹0.25 per authentication message, with failures refunded. It "needs no DLT, only a one-time Meta template approval". — [Fast2SMS OTP pricing](https://www.fast2sms.com/help/?p=16463)
- Truecaller SDK is described as "100% free, no usage limits" (Startup India page, undated) — [Startup India Truecaller](https://www.startupindia.gov.in/content/sih/en/reources/resource-partners/application-based-services/Truecaller_New.html). Verification was reported free for all developers in 2020 — [YourStory 2020](https://yourstory.com/2020/04/truecaller-launches-software-development-kit-sdk-2/amp). Non-Truecaller users are verified by missed call or SMS, for Indian numbers only — [Truecaller SDK docs](https://truecaller4developers.gitbook.io/truecaller-sdk/android/sdk-v2.8.0/integrating-with-your-app/verifying-non-truecaller-users). A Flutter plugin exists — [pub.dev flutter_truecaller_sdk](https://pub.dev/documentation/flutter_truecaller_sdk/latest/flutter_truecaller_sdk/TruecallerSdk-class.html)
- OTPless is active. It sells WhatsApp Auth plus a "Silent Network Auth, WhatsApp zero-tap, and smart fallbacks" SDK and claims more than 300M users authenticated (Meesho, Zepto and others). It raised about $6.5M in total, the last round in May 2024. — [OTPless site](https://otpless.tech/); [Inc42](https://inc42.com/?p=457546); [Indian Startup Times](https://www.indianstartuptimes.com/startup-deep-dive/otpless-deep-dive/)
- MSG91 email OTP costs ₹0.03 per unit. — [MSG91 OTP widget pricing](https://msg91.com/in/pricing/otpwidget)

### Inferences
- WhatsApp authentication through Meta Cloud API directly is the cheapest channel (about ₹35–₹115 a month for 300–1,000 logins). It needs a Meta Business portfolio, a dedicated phone number not on the WhatsApp app, and an approved authentication template. Meta's 250 cap is per unique user per 24h for business-initiated messages, which is fine at IronDost's scale. Users without WhatsApp, or with it on another number, still need an SMS fallback.
- Truecaller looks attractive (free, India-focused) but is Android-centric for silent verification, iOS needs fallback flows, and current 2026 business-signup terms are unverified.
- Google Sign-In plus a self-declared phone number (unverified, or verified once on first order through WhatsApp) avoids SMS cost entirely, but the phone number is no longer proof of identity.

### Gaps
- Meta's actual India INR rate card PDF was not opened, so the ₹0.115 figure is secondary.
- Whether Meta Business verification can succeed with only personal PAN, Aadhaar and a utility bill (no GST or Udyam) is unconfirmed. Udyam registration is free and online and could serve as business proof (not researched here).
- Truecaller 2026 eligibility (company needed?) and pricing are not confirmed. A 2026 aggregator says Truecaller business plans route to sales.
- OTPless pricing and its December 2026 operating status beyond the website being live are not confirmed.
- No sourced Firebase Phone Auth India per-SMS price was found for a baseline.

## 4. Recent TRAI changes (2024–2026) affecting OTP senders

### Takeaway
Since 2024 TRAI has required URL, APK and callback-number whitelisting in templates (Oct 2024), PE–TM chain binding with message blocking for non-compliant entities (from 11 Dec 2024), and limits on intermediaries in the chain (2025). A November 2025 direction added mandatory "pre-tagging" of template variables. All of these burden whoever holds the DLT registration. Using an aggregator's shared templates shifts this burden to the aggregator.

### Cited Findings
- Mandatory whitelisting of URLs, APKs and OTT links in messages took effect 1 Oct 2024; non-whitelisted links are blocked. — [TRAI PR 58 of 2024](https://trai.gov.in/sites/default/files/PR_No.58of2024.pdf); [TRAI Direction 20/30 Aug 2024](https://trai.gov.in/sites/default/files/Direction_30082024.pdf)
- Callback phone-number whitelisting was due 31 Oct 2024. — [Zoho DLT whitelisting guide](https://help.zoho.com/portal/en/kb/campaigns/user-guide/sms-campaigns/articles/how-to-whitelist-urls-and-phone-numbers-in-the-dlt-portal-24-9-2024)
- PE–TM chain binding: transmission is blocked from 11 Dec 2024 for entities without declared chains. — [TRAI PR 92 of 2024](https://cms.trai.gov.in/sites/default/files/2024-12/PR_No.92of2024.pdf); [TRAI Direction 30 Nov 2024](https://cms.trai.gov.in/sites/default/files/2024-12/Direction_30112024.pdf)
- Revised 2025 regulations limit the number of intermediaries between PE and TM for traceability. — [TRAI PR 11 of 2025](https://cms.trai.gov.in/sites/default/files/2025-02/PR_No.11of2025.pdf)
- Nov 2025: mandatory pre-tagging requires principal entities to categorise and register template variable elements upfront. A Directions document dated 18 Nov 2025 appears to set a 30-day window for URLs, APKs and callbacks. — [TRAI PR 133 of 2025](https://trai.gov.in/sites/default/files/2025-11/PR_No.133_of_2025.PDF); [TRAI Directions 18 Nov 2025](https://trai.gov.in/sites/default/files/2025-11/Directions_18112025_0.PDF). The PDFs are scanned images and I could not read them; this is based on search snippets only.

### Inferences
- An OTP template like "{#var#} is your IronDost OTP" without links or callbacks is minimally affected by whitelisting, but pre-tagging means the OTP variable must be tagged as such in the template.
- Shared-template providers (VerifyNow) carry this compliance themselves. That is part of why they cost more than self-DLT routes (₹0.30 vs ₹0.11–0.16).

### Gaps
- The exact wording and dates of the Nov 2025 pre-tagging direction, and any 2026 TRAI amendments, could not be read (scanned PDF). I found no 2026-specific TRAI SMS direction.

## 5. Recommendation for a tiny business (hundreds of logins a month)

### Takeaway
Primary option: WhatsApp authentication OTP. It is cheapest at about ₹0.12–0.25 and needs no DLT, either through Meta Cloud API directly or through a reseller like Fast2SMS or MSG91 that handles the Meta setup. Add SMS fallback through Message Central VerifyNow, which needs no DLT and costs about ₹0.30 per delivered OTP. If shared-sender SMS ever proves unreliable, the paperwork-light upgrade is free Udyam registration plus ₹5,900 DLT on one operator portal, then a ₹0.12–0.16 provider such as 2Factor or MSG91. Quote-based options (Twilio Verify, Plivo Verify) are a last-resort fallback because of cost and sales gating.

### Cited Findings
- VerifyNow: no DLT, ₹0.30 per delivered OTP, free test credits. — [Message Central pricing](https://www.messagecentral.com/en-in/product/verify-now/pricing/india)
- WhatsApp authentication is about ₹0.115 on Meta's list and ₹0.25 through Fast2SMS. — [MyOperator](https://myoperator.com/blog/whatsapp-business-api-pricing-india-2026); [Fast2SMS](https://www.fast2sms.com/help/?p=16463)
- Twilio Verify costs $0.05 per verification plus channel cost. — [Twilio Verify pricing](https://www.twilio.com/en-us/user-authentication-identity/pricing/verify)

### Inferences
- Estimated monthly cost at 500 logins: WhatsApp about ₹60–₹125; VerifyNow SMS about ₹150; Twilio Verify about ₹2,500+; Fast2SMS Quick SMS about ₹3,500.
- Integration effort: VerifyNow, 2Factor and Fast2SMS are simple REST calls from NestJS (send, then verify, or send your own code). The Flutter app then needs only a phone and code screen, plus your own JWT issuance once Firebase Auth is removed. That backend session migration is the real effort, not the SMS call.

### Gaps
- No hands-on test of VerifyNow signup with only PAN or Aadhaar. Recommend creating a test account first and sending 10 OTPs to Jio, Airtel and Vi numbers to check delivery and sender appearance.
