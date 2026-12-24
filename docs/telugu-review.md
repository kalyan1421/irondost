# Telugu (తెలుగు) — strings to review

Release 2.2 ships Telugu visible (Account → Language → తెలుగు; phones set to Telugu get it by default). The Telugu
was drafted without a native review, on the understanding that the owner fixes wording after release. This file
lists the strings the drafters were least sure of, grouped by area. Everything else is in
`apps/customer/lib/l10n/app_te.arb` (about 1,100 messages).

## How to fix a string

1. Find the key in `apps/customer/lib/l10n/app_te.arb` (the English is under the same key in `app_en.arb`, with a
   description of where it shows).
2. Change the Telugu. Keep every `{placeholder}` exactly as it is, and keep plural messages' shape:
   `{count, plural, =1{...} other{...}}` — both branches are needed.
3. Run `flutter gen-l10n` in `apps/customer` (or any `flutter run` / `flutter build`, which does it), then
   `flutter test test/l10n` — it checks every English key has Telugu with the same placeholders.

## What stays English on purpose

- Text the server sends: push titles and bodies, the notifications inbox, API error messages, banner and promo
  titles, catalogue category and item names, and the referral share message (`MyReferralDto.shareText`).
- Policies (Terms, Privacy, Cancellation & refunds) and the PDF receipt (no Telugu font is bundled into the PDF).
- What reaches the team: support email/WhatsApp prefills, cancel reasons, care-note and pickup-note phrases added
  from chips (the chip shows Telugu, the note gets the English phrase), and saved address labels (Home/Work/Other
  show in Telugu but are saved in English).
- Brand and product words people say in English: IronDost, Razorpay, UPI, OTP, AM/PM, ₹.

## Things to look at in the running app

- From 2.4, the app bundles Noto Sans Telugu (Regular, Medium, SemiBold) for Telugu glyphs, and bold Telugu shows as
  SemiBold. Check headings look right in weight and size next to English numbers.
- Tight spots flagged by the drafters: the Home blue offer panel ("USE CODE", "*T&C apply"), Home tile eyebrows
  (one line), the DOORSTEP LAUNDRY banner, the Orders tabs, the order-card chips, the checkout payment-method cards,
  slot tags (Full / Closed / Too soon), "Mark all read" in Notifications, the bottom tab labels and long footer
  buttons. Automated runs at 1.3× text on Home, Basket, Schedule, Checkout, Order detail and Account show no
  overflow, and the a11y runs (English, 200%) still pass.
- Sentences that join pieces from different screens: the turnaround note puts a Telugu suffix after the server's
  English category name ("laundryకి"); "X లో Y" counters (offer banner position, first-pickup progress);
  the invite screen's "{rewards} వచ్చాయి" is plural even for 1 reward.


## Shared widgets and core text (status names, slots, quantities, timeline), issues, support, push, shell, system

| key | English | Telugu | why unsure |
|---|---|---|---|
| orderStatusPartnerAssigned | Partner assigned | పార్ట్‌నర్ వచ్చారు | Literally "partner has come"; may read as "arrived at your door". Alt: పార్ట్‌నర్‌ని కేటాయించాం |
| orderStatusOutForDeliverySoon | Out for delivery soon | త్వరలో డెలివరీకి | Elliptical; fine on a chip, might feel unfinished |
| orderStatusBeingCleaned | Being cleaned | క్లీన్ అవుతున్నాయి | Plural subject (clothes) is implied, not stated |
| orderTextRefundMethodOnline | Original online payment | మీరు ఆన్‌లైన్‌లో చెల్లించిన అదే పద్ధతికి | Much longer than English; sits in a refund row |
| orderTextTravelChargeKept | Travel charge kept | ట్రావెల్ చార్జ్ ఉంచుకున్నాం | "We kept" may sound blunt to a customer |
| orderTimelinePickupMissedOn / NowMissed | Pickup missed on {day} | {day} పికప్ మిస్ అయింది | Day placeholder without a case suffix (e.g. "బుధ 4 నవం"); reads OK but not natural grammar |
| orderTimelineCheckedAt | Checked by hand {time} | {time}కి చేతితో చెక్ చేశాం | Suffix కి attached to a date-time string |
| orderTimelineProgressStep | Order progress, step {step} of {total}: {title} | ఆర్డర్ పురోగతి, {total}లో {step}వ దశ: {title} | పురోగతి is bookish; screen-reader only |
| quantitiesPerKg | per kg (whole kg increments) | కేజీకి (పూర్తి కేజీల లెక్కన) | Concept of rounding to whole kilos may need clearer wording |
| quantitiesPerPiece | per piece | ఒక్కో పీస్‌కి | "పీస్" vs "బట్టకి" |
| itemStepperAddName / AddOne | Add {name} / Add one {name} | {name} యాడ్ చేయండి / ఇంకో {name} యాడ్ చేయండి | Item names stay English (server text), mixed script |
| reviewRowChange | Change {thing} | {thing} మార్చండి | {thing} is label.toLowerCase(); harmless for Telugu but the source label decides the grammar |
| slotPickerClosed | Closed | మూసేశాం | "We closed" — alt: అందుబాటులో లేదు |
| policyLinksAgree | By continuing, you agree to our | కొనసాగితే, మీరు మా ఈ నిబంధనలకు ఒప్పుకున్నట్టే | English ends mid-sentence before two links; Telugu word order needs the links before the verb, so this is a workaround |
| surfacesLogoTagline | IronDost. Wash, iron, deliver. | IronDost. ఉతికి, ఇస్త్రీ చేసి, ఇంటికి తెస్తాం. | Brand tagline — marketing may want its own wording |
| issuesStatusRejected | Closed with an explanation | కారణం చెప్పి మూసేశాం | Tone |
| issuesPartner | Pickup or delivery partner | పికప్ లేదా డెలివరీ పార్ట్‌నర్ | Problem type; maybe needs "గురించి" |
| issueScreensEvidencePhoto | Garment evidence photo | బట్ట ఫోటో (ఆధారం) | ఆధారం is a little formal |
| issueScreensRemedy | Agreed remedy: {amount}. … | ఒప్పుకున్న పరిహారం: {amount}. … | పరిహారం is formal; alt: ఇస్తామన్న మొత్తం |
| supportCopyHint | Copy the contact and use another app, … | నంబర్/అడ్రస్ కాపీ చేసి వేరే యాప్‌లో వాడండి, … | "contact" rendered as number/address |
| offlineBannerRetry | Retry | మళ్ళీ | Very short to fit the banner; alt: మళ్ళీ ప్రయత్నించండి (likely too long) |
| systemScreensPausedTitle | Your account is paused | మీ అకౌంట్ నిలిపివేయబడింది | Passive, formal; alt: మీ అకౌంట్ ఆపేశాం |
| systemScreensDownTitle | We'll be right back | కాసేపట్లో తిరిగి వస్తాం | Idiom |
| notificationPermissionTitle | Know when we're at your door | మేము మీ ఇంటికి వచ్చినప్పుడు తెలుసుకోండి | Literal; marketing-ish line |


## Home, catalogue, offers, referral, area interest

| key | English | Telugu | why unsure |
|---|---|---|---|
| homeScreenSearchPrompt | What needs freshening today? | ఈరోజు ఏ బట్టలు ఫ్రెష్ చేయాలి? | Playful English; "freshen" has no everyday Telugu verb, so this uses "ఫ్రెష్ చేయాలి" |
| homeScreenUseCode | USE\nCODE | ఈ కోడ్\nవాడండి | Two stacked words in a small fixed spot beside the code chip. Might be wider than the English |
| homeScreenPriceShownFirst | @ price shown first! | ధర ముందే చూపిస్తాం! | The "@" pun doesn't carry into Telugu, so I dropped it |
| homeScreenDoorstepLaundry | DOORSTEP LAUNDRY | ఇంటి దగ్గరే లాండ్రీ | Telugu has no caps; the big banner may wrap to 2 lines |
| homeScreenJustForYou | just for you | మీ కోసమే | OK, but the tone is a guess |
| homeScreenPressedAndNeat | Pressed and neat | నీట్‌గా ఇస్త్రీ | Small eyebrow, maxLines 1 |
| homeScreenOwnMachines | Own machines | మా సొంత మెషీన్లు | Eyebrow, maxLines 1 |
| homeScreenAPiece | {price} a piece | ఒక్కోటి {price} | Could also be "{price} ఒక్కోటి" |
| homeScreenDeliveryMissedWhen | Delivery estimate missed · {when} | డెలివరీ ఆలస్యమైంది · {when} | Says "delivery is late", which is simpler than "estimate missed" |
| homeScreenWasDue | Was due {when} | రావాల్సింది {when} | Short form of "should have come at {when}" |
| homeScreenTermsApply | *T&C apply | *షరతులు వర్తిస్తాయి | A bit formal; "*T&C ఉన్నాయి" is another option |
| homeScreenPopularPrices | Popular prices | పాపులర్ ధరలు | Mixed English/Telugu |
| firstPickupOptional / Row* | (optional) | (ఐచ్ఛికం) | ఐచ్ఛికం is bookish; "(తప్పనిసరి కాదు)" is plainer but longer |
| firstPickupProgress | {done} of {total} ready for your first pickup | మొదటి పికప్‌కి {total}లో {done} రెడీ | Word order and the "X లో Y" pattern |
| offerBannersPosition | {page} of {count} | {count}లో {page} | Same "X లో Y" pattern; check the suffix after a digit |
| howItWorksCareStains | …expensive embellishments… | …ఖరీదైన వర్క్ (ఎంబ్రాయిడరీ, జరీ)… | This restates the Terms. I explained "embellishments" with examples; the legal team should confirm |
| howItWorksBackBody | …our target, not a guarantee. | …మా లక్ష్యం మాత్రమే, గ్యారంటీ కాదు. | Restates the Terms; meaning must match exactly |
| howItWorksMindHeading | Changing your mind | మనసు మారితే | Natural, but may read as too casual |
| inviteScreenStats | {friends} used your code · {rewards} earned | {friends} మీ కోడ్ వాడారు · {rewards} వచ్చాయి | వచ్చాయి is plural; with 1 reward it should be వచ్చింది. It may need its own plural |
| inviteScreenUsed | Used | వాడేశారు | Status chip; "వాడారు" is more neutral |
| inviteScreenRewardStatus | {amount} off · use by {date} | {amount} తగ్గింపు · {date} లోపు వాడండి | Date suffix after a Telugu-formatted date |
| promotionsPerCustomer | Once/Twice/{n} times per customer | ఒక్కొక్కరికి ఒక్కసారి / రెండుసార్లు / {count} సార్లు | ok; just check the wording |
| areaInterestConsentPhone | We'll use the number you signed in with, {phone}, … | …మీరు సైన్ ఇన్ చేసిన నంబర్ {phone} వాడతాం… | Long consent sentence; the clause order changed |
| tellMeCardTellMe | Tell me when you're here | మీరు ఇక్కడికి వచ్చినప్పుడు చెప్పండి | Button text is long; it may wrap on small phones |
| catalogueBackIn | Back in about {hours} h | దాదాపు {hours} గంటల్లో తిరిగి | Spelled "hours" out in full instead of "h" |


## Basket, checkout (care note), schedule, payment

| key | English | Telugu | why unsure |
|---|---|---|---|
| basketScreenUndo | Undo | అన్‌డూ | Transliteration; "వెనక్కి" is shorter but vaguer. |
| basketScreenFreeTravelHint | Add {amount} more of clothes and travel is free. | ఇంకా {amount} విలువైన బట్టలు జోడిస్తే ట్రావెల్ ఛార్జ్ ఉండదు. | "Travel charge" as a Telugu notion: ట్రావెల్ ఛార్జ్ is my guess at what people say. |
| quoteBillTravelCharge | Travel charge | ట్రావెల్ ఛార్జ్ | Same; could be "రావడానికి ఛార్జ్". |
| basketScreenPromoApplied | {code} applied. You save {amount}. | {code} అప్లై అయింది. మీకు {amount} ఆదా. | "ఆదా" is fine but slightly formal; alternative "{amount} తగ్గింది". |
| checkoutScreenEstimate | Your estimate | మీ అంచనా బిల్లు | అంచనా is a bit bookish. |
| checkoutScreenPausedTitle | Your account is paused | మీ అకౌంట్ పాజ్ అయింది | Is "పాజ్" understood? |
| checkoutScreenPayWith | Pay with | ఎలా చెల్లిస్తారు | Header turned into a question ("How will you pay"). |
| checkoutScreenCashOnDelivery | Cash on delivery | డెలివరీ అప్పుడు క్యాష్ | Many say "క్యాష్ ఆన్ డెలివరీ" in English; this is in a half-width card. |
| checkoutScreenPlaceOrderAmount | Place order {amount} | ఆర్డర్ చేయండి {amount} | Word order kept as in English for the button. |
| checkoutScreen*Body (charged) | You haven't been charged. | మీ దగ్గర డబ్బులు ఏమీ తీసుకోలేదు. | Used in all five checkout alerts; check tone. |
| checkoutScreenNotServedTitle | We're not in {area} yet | మేము ఇంకా {area}లో సర్వీస్ ఇవ్వడం లేదు | "లో" glued to an English area name (e.g. "Kondapurలో"). |
| careNoteSectionTitle | Anything we should know about your clothes? | మీ బట్టల గురించి మాకు ఏమైనా చెప్పాలా? | Rephrased as "anything to tell us". |
| careNoteGentleWash | Gentle wash | నెమ్మదిగా ఉతకండి | "నెమ్మదిగా" = slowly; "జాగ్రత్తగా ఉతకండి" may be better. |
| careNoteEmbroidery | Embroidery or beadwork | ఎంబ్రాయిడరీ లేదా పూసల పని | పూసల పని for beadwork; "మగ్గం వర్క్" is also common. |
| careNoteSectionStainDisclaimer | We will try to remove stains but cannot promise it. | మరకలు తీయడానికి ప్రయత్నిస్తాం, కానీ పూర్తిగా పోతాయని మాట ఇవ్వలేం. | Legal-ish promise wording, so worth a check. |
| scheduleScreenWhenCollect | When should we collect? | బట్టలు ఎప్పుడు తీసుకెళ్ళాలి? | Adds "clothes" for clarity. |
| scheduleScreenClosed | Closed | క్లోజ్ | Tag on a slot tile. |
| scheduleScreenTooSoon | Too soon | మరీ ముందు | Not natural; maybe "అప్పటికి రెడీ కావు" (not ready by then), but that's longer. |
| scheduleScreenClosedOn | {names} is/are closed for {day}. | {day}: {names} క్లోజ్ అయింది/అయ్యాయి. | Colon used to avoid a case suffix on a Telugu date. |
| scheduleScreenListAnd | {rest} and {last} | {rest}, {last} | Dropped "and" (మరియు is bookish). |
| scheduleServiceHours | {service} {hours} hours | {service}కి {hours} గంటలు | service is the server's English category name, lower-cased ("laundryకి"). |
| scheduleScreenEarliestIs | {what} The earliest is {slot}. | {what} అన్నింటికంటే ముందు ఉన్నది {slot}. | Long. |
| paymentScreenPayCash | Pay cash at delivery instead | బదులుగా డెలివరీ అప్పుడు క్యాష్ ఇస్తాను | First person ("I'll pay cash") for the button. |
| paymentScreenStillBookedToday | Your pickup is still booked for today, {window}. Order {order}. | మీ పికప్ ఇంకా బుక్ అయే ఉంది: ఈరోజు, {window}. ఆర్డర్ {order}. | Colon construction. |
| paymentReceiptScreenRefundActivity | This order has refund activity. … | ఈ ఆర్డర్‌లో రీఫండ్ జరిగింది. … | "జరిగింది" says a refund happened, which is stronger than "activity". |

Overflow watch (1.3×): the checkout payment-method cards (half width: "ఆన్‌లైన్‌లో చెల్లించండి" / "డెలివరీ అప్పుడు క్యాష్"),
the slot tile tags (Full / Closed / Too soon), and the basket footer button "ఇంకా {amount} జోడించండి" beside the total.


## Order detail, bill, stages, care note view, intake receipt, refunds

| key | English | Telugu | why unsure |
|---|---|---|---|
| intakeReceiptPieces | 1 piece / {count} pieces | 1 పీస్ / {count} పీసులు | "piece" of clothing: English loan vs బట్టలు; not in glossary. Other groups' piece counts (core piecesLabel) should match. |
| intakeReceiptHeadline | Counted at pickup · … | పికప్‌లో లెక్కించారు · … | "Counted" as లెక్కించారు may read formal; లెక్క పెట్టారు is more everyday. |
| orderBillCountedAtPickup | Counted at pickup | పికప్‌లో లెక్కించారు | same as above |
| orderDetailCount | Count | లెక్క | bare label; may read odd alone |
| orderBillTitle / orderDetailItemsAndBill | Items and bill | ఐటమ్స్, బిల్లు | comma instead of "మరియు" (bookish); check it reads as a title |
| orderBillRefundActivity | Refund activity | రీఫండ్ వివరాలు | means "refund details"; loose |
| orderBillRefundPending | Refund pending | రీఫండ్ రావాల్సి ఉంది | wordy for a bill line |
| orderBillTravelCharge | Travel charge | ట్రావెల్ ఛార్జ్ | other groups may use a different term for the travel/delivery fee |
| orderBillTravelKept / orderDetailTravelKept | Kept: partner had already travelled | ఉంచుకున్నాం: పార్ట్‌నర్ అప్పటికే వచ్చారు | "travelled" rendered as "had already come" |
| orderDetailKeptForTravel | Kept for travel | ట్రావెల్ కోసం ఉంచుకున్నది | awkward |
| orderDetailWasBookedFor | Was booked for | బుక్ చేసిన సమయం | turned into "booked time" (label before day + window) |
| orderDetailNothingCharged | {amount} · nothing charged | {amount} · ఏమీ తీసుకోలేదు | "we took nothing"; could be ఛార్జ్ చేయలేదు |
| orderDetailReports | Reports for this order | ఈ ఆర్డర్‌పై చెప్పిన సమస్యలు | "problems reported on this order" |
| orderDetailStep | Step {step} of 5 | 5లో {step}వ స్టెప్ | word order; దశ is the alternative |
| orderDetailWindow | Window {day}, {window} | సమయం {day}, {window} | "Window" (booked slot) as సమయం |
| orderDetailArriving | Arriving {day}, {window} | వచ్చేది {day}, {window} | terse; {day} can be "today" from core dayPhrase |
| orderDetailBackBy | Back by {day}, {window} | {day}, {window} లోపు తిరిగి వస్తాయి | subject (clothes) implied |
| orderDetailEstimateMissed | Delivery estimate missed: … | డెలివరీ అనుకున్న సమయం దాటిపోయింది: … | long; check tone |
| orderDetailDelayedNear / Far | … by {time} {day} / by {time} on {day} | … {day} {time} లోపు రాలేకపోతే … | both English variants map to one Telugu sentence; relies on core dayPhrase giving ఈరోజు/రేపు/date |
| orderDetailMissedTitle | We missed your pickup | మీ పికప్‌కి రాలేకపోయాం | "we couldn't come for your pickup" |
| orderDetailMissedWhen | on {day}, {window} | {day}, {window} | "on" dropped |
| orderDetailDeliveredBy | by {name} | {name} తెచ్చారు | after "· date"; "{name} brought it" |
| orderDetailDuePayDriver | Or pay {name} in cash at the door. | లేదా ఇంటి దగ్గర {name}కి క్యాష్ ఇవ్వండి. | case suffix కి glued to a name of any spelling |
| orderDetailPartnerPendingBody | You'll see your partner's name … once they accept. | పార్ట్‌నర్ ఒప్పుకున్నాక … | "accept" as ఒప్పుకున్నాక |
| careNoteViewPhotoLabel / intakeReceiptPhotoLabel | Photo {index} of {total} | {total}లో {index}వ ఫోటో | screen-reader phrasing |

Overflow watch (1.3×): order-detail footer buttons "{amount} ఆన్‌లైన్‌లో చెల్లించండి" and "రద్దు చేసి {amount} రీఫండ్ పొందండి" (full-width, should wrap OK); bill header pill "రీఫండ్ వివరాలు" next to order number; "బిల్లు చూడండి" on the bill row (fixed trailing text beside an Expanded column).


## Reschedule, price approval, order confirmed, orders list, rating, cancel, pay due

| key | English | Telugu | why unsure |
|---|---|---|---|
| priceApprovalTitlePending | Your total needs your OK | కొత్త మొత్తానికి మీ OK కావాలి | Kept "OK" in English; could be ఒప్పుకోలు |
| priceApprovalTitleApproved | New total approved | కొత్త మొత్తం ఒప్పుకున్నారు | ఒప్పుకున్నారు vs ఆమోదించారు (more formal) |
| priceApprovalTitleDeclined | New total declined | కొత్త మొత్తం వద్దన్నారు | Colloquial; may read too casual |
| priceApprovalTitleExpired | Price request expired | ధర అభ్యర్థన గడువు ముగిసింది | అభ్యర్థన is bookish; "రిక్వెస్ట్" may be more natural |
| priceApprovalStatusOther | This request is no longer waiting for your decision… | ఈ అభ్యర్థన ఇక మీ నిర్ణయం కోసం ఎదురుచూడటం లేదు… | Literal; awkward |
| priceApprovalIncrease / Decrease | Increase / Decrease | పెరిగింది / తగ్గింది | Verb form as a bill-row label; maybe పెరుగుదల / తగ్గుదల |
| priceApprovalTagRemoved | Removed | తీసేశారు | Tag on a removed bill line; maybe తీసివేసినది |
| priceApprovalUnitPairs / Sets | pairs / sets | జతలు / సెట్లు | Suffix after a number (keeps the leading space) |
| priceApprovalTravelCharge | Travel charge | ట్రావెల్ చార్జ్ | Not in the glossary; other groups may choose differently (core's "Free" travel label belongs to another group) |
| rescheduleOrderChangesLeft | 2 changes left | ఇంకా 2 సార్లు మార్చవచ్చు | Reworded as "can change 2 more times" |
| rescheduleOrderReview | Review change | మార్పు చూడండి | "Review" → "see"; may be too weak |
| rescheduleOrderConfirm | Confirm change | మార్పు ఖరారు చేయండి | ఖరారు may be formal; "కన్ఫర్మ్ చేయండి" is the alternative |
| rescheduleOrderWas | Was {when} | ఇంతకు ముందు {when} | Short label under the new time |
| rescheduleOrderDeliveryStays | Delivery stays {when}. | డెలివరీ {when} కే ఉంటుంది. | Suffix కే attached after a date/time placeholder |
| rescheduleOrderPartnerAssigned | A partner is already assigned… | పికప్ పార్ట్‌నర్ ఇప్పటికే కేటాయించబడ్డారు… | కేటాయించబడ్డారు is formal/passive |
| orderConfirmedWhenToday / WhenDay + Window | A partner will come today between 4 and 8 PM… | ఈరోజు 4 నుండి 8 PM మధ్య పికప్ పార్ట్‌నర్ వస్తారు… | Window built as "{from} నుండి {to} మధ్య"; if a label can't be split, Telugu loses the "between" |
| orderConfirmedStep1Title | Collected and counted | తీసుకెళ్ళి లెక్కిస్తాము | Changed to the future tense ("we'll take and count") |
| orderConfirmedStep2Body | Track each step from the Orders tab. | ప్రతి దశను ఆర్డర్లు ట్యాబ్‌లో చూడండి. | Must match the Orders tab name (ఆర్డర్లు) |
| ordersScreenActive / Past | Active / Past | నడుస్తున్నవి / పాతవి | Tab labels; నడుస్తున్నవి is long for a segmented tab |
| ratingCardTitle | How did we do? | మా సర్వీస్ ఎలా ఉంది? | Changed to "How was our service?" |
| ratingCardCommentLow / High | …(optional) | …(ఐచ్ఛికం) | ఐచ్ఛికం is bookish; another option is "(అవసరమైతే)" |
| ratingCardReport | Rated 2★ | 2★ రేటింగ్ ఇచ్చారు | This text pre-fills the problem report that goes to the team |
| ratingCardErrorClosed | Ratings close 14 days after delivery. | డెలివరీ అయిన 14 రోజుల తర్వాత రేటింగ్ ఇవ్వలేరు. | Reworded as "can't rate after 14 days" |
| cancelOrderNothingCharged | Nothing has been charged… | మీ దగ్గర ఏమీ వసూలు చేయలేదు… | వసూలు fits, but check the tone |
| payDueCashNote | You pay in cash when your clothes are delivered | …క్యాష్‌లో చెల్లిస్తారు | Statement, not an imperative |


## Account, sign-in, addresses, notifications

| key | English | Telugu | why unsure |
|---|---|---|---|
| accountReports | Your reports | మీరు చెప్పిన సమస్యలు | Paraphrased ("problems you reported"). Must match the issues/reports group's title for that screen |
| welcomeHeadline | Fresh clothes, back at your door. | శుభ్రమైన బట్టలు, మళ్ళీ మీ ఇంటి దగ్గరికే. | Marketing line; a native speaker may want something punchier |
| welcomeBody | Laundry washed in our own machines, plus ironing and dry cleaning. Picked up and delivered. | మా సొంత మెషిన్లలో ఉతుకుతాం, ఇస్త్రీ, డ్రై క్లీన్ కూడా చేస్తాం. మేమే పికప్ చేసి, డెలివరీ చేస్తాం. | Restructured into "we wash… we pick up and deliver" |
| helpFaqChangeA | …tap Change pickup time (up to two times) or Cancel order… | …పికప్ సమయం మార్చండి … ఆర్డర్ రద్దు చేయండి నొక్కండి… | Names buttons from the orders group; must match their exact Telugu labels |
| otpScreenExpired | This code has expired. Tap Resend code for a new one. | …'కోడ్ మళ్ళీ పంపండి' నొక్కండి. | Quotes the Resend button; added quote marks for clarity |
| otpScreenResendIn | Resend code in {time} | {time}లో కోడ్ మళ్ళీ పంపొచ్చు | Suffix లో joins onto "0:42"; it reads OK but looks odd |
| otpScreenSentTo / otpScreenLockedBody | Sent by SMS to {phone}. | {phone}కి SMS పంపాం. | Case suffix (కి) attached directly to a +91 number |
| otpScreenVerify | Verify | వెరిఫై చేయండి | Kept as English loanword; could be నిర్ధారించండి (too formal?) |
| phoneScreenSubtitle | We'll send a 6-digit code to verify it. | దాన్ని చెక్ చేయడానికి 6 అంకెల కోడ్ పంపుతాం. | "verify" rendered as "check" |
| nameScreenEmailHelp | …We never send marketing without asking. | …మిమ్మల్ని అడగకుండా ప్రకటనలు పంపం. | "marketing" as ప్రకటనలు (ads) |
| editProfileNameError | Enter your name, as your partner should call you. | మీ పేరు ఇవ్వండి, పార్ట్‌నర్ మిమ్మల్ని ఎలా పిలవాలో అలా. | Awkward clause order |
| notificationsEmptyTitle | You're all caught up | కొత్తవి ఏమీ లేవు | Means "nothing new". Idiom not carried over |
| notificationsMarkAllRead | Mark all read | అన్నీ చదివినట్లు గుర్తించండి | Long for an app-bar TextButton; may overflow (there's an icon fallback only above 1.3× scale) |
| notificationSettingsOrders | Order updates (always on) | ఆర్డర్ అప్‌డేట్స్ (ఎప్పుడూ ఆన్) | "always on" phrasing |
| addressFormHome/Work/Other | Home / Work / Other | ఇల్లు / ఆఫీస్ / ఇతర | Chips only; the saved label stays English (see report) |
| addressFormNameHint / LabelError | e.g. Parents | ఉదా. అమ్మానాన్న ఇల్లు | Localised the example as "parents' house" |
| addressFormSaveAs | Save as | ఇలా సేవ్ చేయండి | Heading above chips; may read like a button |
| addressesPickUpFrom | Pick up from | ఎక్కడి నుండి పికప్ | Sheet title; terse |
| mapPinTellMe | Tell me when you're here | మీరు ఇక్కడికి వచ్చాక నాకు చెప్పండి | Should match the area_interest group's wording |
| mapPinFinding | Finding you… | మీ లొకేషన్ చూస్తున్నాం… | "Looking at your location" |
| mapPinDenied | IronDost can't see where you are. | మీరు ఎక్కడ ఉన్నారో IronDostకి కనిపించట్లేదు. | New in December 2026, not yet read by a native speaker |
| mapPinNotFound | We couldn't find where you are. | మీరు ఎక్కడ ఉన్నారో కనుక్కోలేకపోయాం. | New in December 2026, not yet read by a native speaker |
| mapPinIntroMap | Move the map until the pin sits on your building, or search for your address. | పిన్ మీ బిల్డింగ్ మీదకి వచ్చేలా మ్యాప్ జరపండి, లేదా మీ అడ్రస్ వెతకండి. | New in December 2026, not yet read by a native speaker |
| placeSearchUseMap | Choose on the map | మ్యాప్‌లో ఎంచుకోండి | New in December 2026, not yet read by a native speaker |
| checkoutScreenAddAddressHint | Add your pickup address to continue | కొనసాగడానికి మీ పికప్ అడ్రస్ యాడ్ చేయండి | New in December 2026, not yet read by a native speaker |
| helpFaqRefundA | …usually within 7–14 business days. | …సాధారణంగా 7–14 పని దినాల్లో. | "business days" phrasing |
| deleteAccountEverywhere | You'll be signed out on every device. This can't be undone. | అన్ని ఫోన్‌లలో మీరు సైన్ అవుట్ అవుతారు. దీన్ని మళ్ళీ వెనక్కి తీసుకోలేం. | "device" rendered as ఫోన్ |
| legalContentTerms | Terms of service | సర్వీస్ నిబంధనలు | Menu label for a policy that opens in English |

## Delivery photo (G9, December 2026)

| Key | English | Telugu | Note |
|---|---|---|---|
| deliveryPhotoHeadline | {count, plural, =1{Delivery photo} other{Delivery photos}} · {time} | {count, plural, =1{డెలివరీ ఫోటో} other{డెలివరీ ఫోటోలు}} · {time} | "Delivery" kept as a loan word, as in deliveryCodeTitle |
| deliveryPhotoHint | Taken by the partner when they handed over your clothes. | మీ బట్టలు అప్పగించినప్పుడు పార్ట్‌నర్ తీసిన ఫోటో. | "handed over" as అప్పగించినప్పుడు |
| deliveryPhotoLabel | Delivery photo {index} of {total} | {total}లో {index}వ డెలివరీ ఫోటో | Same shape as intakeReceiptPhotoLabel |

The partner web app's new Telugu (Route tab, cash card, handover photo) is in `apps/partner/src/i18n/te.ts` under the
`G9` comment and needs the same check.

## G10 — Soft update prompt (December 2026)

| Key | English | Telugu | Note |
|---|---|---|---|
| updatePromptTitle | A new version is ready | కొత్త వెర్షన్ సిద్ధంగా ఉంది | Needs native check; matches "వెర్షన్" in systemScreensUpdateBody |
| updatePromptBody | Update IronDost for the latest fixes and features. | కొత్త ఫీచర్లు, మెరుగుదలల కోసం IronDost అప్‌డేట్ చేయండి. | Needs native check; "మెరుగుదలల" used for "fixes/improvements", IronDost kept in English |
| updatePromptAction | Update | అప్‌డేట్ చేయండి | Needs native check; primary button on Home update card |
| updatePromptDismiss | Dismiss update notice | అప్‌డేట్ సూచన మూసివేయండి | Needs native check; screen-reader label/tooltip on close button |
| accountUpdateAvailable | Update available | అప్‌డేట్ అందుబాటులో ఉంది | Needs native check; shown on Account version row |

