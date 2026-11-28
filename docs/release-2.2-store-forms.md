# Release 2.2: store privacy forms and owner checks

What to change in Google Play **Data safety** and App Store Connect **App Privacy** before submitting customer app
2.2.0 (build 106). The answers must match the privacy policy (`packages/legal/legal.json`, updated 28 November 2026)
and the iOS privacy manifest (`apps/customer/ios/Runner/PrivacyInfo.xcprivacy`), or review can reject the build.

What is new in 2.2: **Firebase Crashlytics** crash reports (no user ID is attached), **order ratings** with an optional
comment, **referral** data (the code used and a one-way hash of the phone number), and **pickup photos** of the clothes
taken by staff in the admin. Firebase Analytics usage events came in 2.1.0; confirm they are declared.

## Google Play Console → App content → Data safety

"Shared" stays **No** for all of these: Firebase and Razorpay process data for us as service providers, which Play does
not count as sharing. Data is encrypted in transit: **Yes**. Users can ask for deletion: **Yes** (unchanged).

| Data type | Change | Collected | Optional? | Purposes |
|---|---|---|---|---|
| App info and performance → **Crash logs** | **Add** | Yes | Required | Analytics, App functionality |
| App info and performance → **Diagnostics** | **Add** | Yes | Required | Analytics, App functionality |
| App activity → **App interactions** | Confirm (2.1.0 Analytics) | Yes | Required | Analytics |
| Device or other IDs | Confirm (2.1.0 Analytics, FCM token) | Yes | Required | App functionality, Analytics |
| App activity → **Other user-generated content** | **Add** if not there (rating comments, care notes) | Yes | Optional | App functionality |
| Photos and videos → **Photos** | Confirm (customers' care-note and problem-report photos) | Yes | Optional | App functionality |
| Personal info → Phone number | Unchanged (the referral check stores only a hash of it) | Yes | Required | App functionality, Account management |

Pickup photos are taken by our staff in the admin, not collected by the customer app, so they add nothing here; the
privacy policy describes them.

## App Store Connect → App Privacy

Edit the answers, then **Publish**. None of these is used for tracking.

| Category → type | Change | Linked to the user? | Purposes |
|---|---|---|---|
| Diagnostics → **Crash Data** | **Add** | **No** | App Functionality |
| Diagnostics → **Performance Data** | **Add** | **No** | App Functionality |
| Usage Data → **Product Interaction** | Confirm (2.1.0 Analytics) | No | Analytics |
| Identifiers → **Device ID** | Confirm; add Analytics as a purpose | Yes (push token) | App Functionality, Analytics |
| User Content → **Photos or Videos** | **Add** if not there (care-note and problem-report photos) | Yes | App Functionality |
| User Content → **Other User Content** | **Add** if not there (rating comments, care notes) | Yes | App Functionality |

The privacy manifest in the app now declares the same types (Crash Data, Performance Data and Product Interaction not
linked; Photos or Videos and Other User Content linked; Device ID with both purposes).

## Other owner checks for 2.2 (from this work package)

- **Support email (decided: irondost5@gmail.com).** The website (`apps/web/src/lib/site.ts`), the privacy policy and
  the app's offline fallback use it. Set the same `supportEmail`, plus `supportPhone` `+917993434932`, in Admin →
  Business settings.
- **First-order promo code.** The website `/get` and `/offers` pages show "₹50 off your first order of ₹200 or more" with
  code **FIRST50** (`apps/web/src/lib/offer.ts`). The offer is confirmed (₹50 off orders of ₹200 or more, once per
  customer); create it in Admin → Promotions as FLAT ₹50, minimum ₹200, limit 1, with code FIRST50 or tell us the
  code you chose. No "20% off" or `WELCOME20` copy was found in the app, website or store
  listing text; the store screenshots were not changed.
- **Privacy policy.** Read and approve the new text (What we collect, How we use it, Who else handles it, Your choices,
  Contact). It mentions the "offer notifications" switch in Account, which ships with 2.2.
- **Crashlytics.** Firebase console → Crashlytics → enable it for the Android and iOS apps. To see a first report,
  run a debug build with `--dart-define=CRASHLYTICS_DEBUG=true` and trigger a crash; debug builds report nothing
  without that flag. iOS release builds upload dSYMs in the "Upload Crashlytics dSYMs" build phase.
- **Rich push on iOS.** Optional: see [deep-links.md → Rich push](deep-links.md#rich-push-campaigns) for the extension
  target, App ID and profiles.
