# Admin app release (`apps/admin_app`)

Release checklist, store listing copy, privacy declarations, and open owner decisions for the first TestFlight and Google Play internal testing build of **IronDost Admin**.

## 1. Identity and versions

| Field | Value |
|---|---|
| App name (App Store and Google Play) | **IronDost Admin** |
| iOS bundle ID | `com.irondost.admin` |
| Android application ID | `com.irondost.admin` |
| Version (`pubspec.yaml`) | `1.0.0+1` (`1.0.0 (1)`: `versionName` `1.0.0`, `versionCode` / build `1`) |
| Language | English (`en-IN` / `en-US`) |
| Supported devices | iPhone and Android phones (portrait) |

Release builds run a startup check in `lib/main.dart` (`AppEnv.releaseProblem`): the binary refuses to boot unless built with `--dart-define=FLAVOR=prod`, `--dart-define=FIREBASE_ENABLED=true`, and a non-local `https://` `API_BASE_URL`.

## 2. Store listing copy

**App name (14 / 30 chars):**
`IronDost Admin`

**App Store subtitle (27 / 30 chars):**
`Staff orders and operations`

**App Store promotional text (164 / 170 chars):**
`For IronDost staff in Hyderabad. Manage today's pickups and deliveries, record pickup photos and delivery codes, collect cash or UPI at the door, and handle issues.`

**Google Play short description (75 / 80 chars):**
`For IronDost staff: pickups, deliveries, photos, door payments, and orders.`

**Category:**
- **App Store:** Primary `Business` (optional secondary: `Productivity`)
- **Google Play:** `Business`

**App Store keywords (91 / 100 bytes, comma-separated, no spaces, no words from title or subtitle):**
`laundry,ironing,dryclean,pickup,delivery,workshop,dispatch,billing,catalogue,dues,Hyderabad`

**Full description (App Store and Google Play, 1,196 / 4,000 chars):**

> IronDost Admin is the operations app for IronDost staff in Hyderabad. It requires an active IronDost staff account. Customers looking to book laundry or ironing should download the IronDost customer app instead.
>
> What staff can do:
> • See today's pickup runs, workshop queue, deliveries due out, and items that need attention.
> • Book phone orders for existing or new customers with service-area checks, live quotes, and pickup and delivery windows.
> • Move orders through each step: attach pickup clothes photos, send price-change requests for customer approval, mark orders at the workshop or out for delivery, and verify the customer's 4-digit delivery code at handover.
> • Record cash or shop-QR UPI payments at the door, review UPI references, and track unpaid dues or refunds due on cancelled paid orders.
> • Respond to customer issues with status updates, notes, and goodwill credits.
> • Look up customers, saved addresses, payment ledger entries, and daily payment mix.
> • Update catalogue items and prices, promotions, home banners, push campaigns, referral rules, and business settings (based on staff role).
>
> Access is restricted to authorised IronDost team members (`ADMIN` and `SUPER_ADMIN`). There is no public sign-up inside the app.

**What's new (`1.0.0`):**
`Initial release for IronDost staff: daily pickup and delivery board, phone-order booking, pickup photos, delivery code handover, door payments, customer issues, catalogue, offers, and settings.`

## 3. Age rating and target audience

- **App Store age rating:** `4+`. Answer **None / No** to all content descriptors (violence, sexual content, profanity, drugs/alcohol/tobacco, simulated gambling, horror, medical/treatment info, unrestricted web access, and public user-generated content).
- **Google Play IARC content rating:** All answers **No** (`Everyone` / `3+`).
- **Google Play target audience:** `18 and over` only. Do **not** opt into "Designed for Families"; this is an internal workplace tool for adult employees.

## 4. Privacy and Data safety answers (draft for owner review)

IronDost Admin contains **no advertising SDK**, **no tracking across apps or websites**, and **no third-party marketing analytics**. Firebase is used for staff authentication (`firebase_auth`), push alerts (`firebase_messaging`), and crash diagnostics (`firebase_crashlytics`).

| Data type | Collected / processed | Linked to user | Purpose | Shared with third parties |
|---|---|---|---|---|
| Staff email address, name, and phone number | Yes | Yes | Staff sign-in, role check, and audit log of operational actions | Firebase Authentication |
| Customer names, phone numbers, addresses, and order details | Displayed to signed-in staff (entered when booking phone orders or adding addresses) | Linked to the customer record | Order pickup, workshop processing, delivery, billing, and customer support | No |
| Photos taken or chosen by staff | Yes (at pickup and optional delivery handover) | Linked to the order and uploading staff ID | Record garment condition at pickup and proof of handover; EXIF/GPS metadata is stripped server-side before storage | No |
| Device push token | Yes (registered after staff sign-in) | Yes | Order, payment, and customer-issue push notifications | Firebase Cloud Messaging / Apple Push Notification service |
| Crash logs and diagnostics | Yes | No | App stability and bug fixing via Firebase Crashlytics | Firebase Crashlytics |
| Precise or background device location, contacts, health, browsing history, advertising ID | No | n/a | n/a | n/a |

Additional form answers:
- **Encrypted in transit:** Yes (HTTPS / WSS only in production).
- **Apple App Tracking Transparency:** **No** (`NSUserTrackingUsageDescription` is not used; "Data Used to Track You" = None).
- **Device permissions requested at runtime:** Camera (`NSCameraUsageDescription`) and Photo Library (`NSPhotoLibraryUsageDescription`) when attaching pickup or delivery photos; Notifications after sign-in when `FIREBASE_ENABLED=true`. Calling a customer (`tel:`) and opening Directions (Google Maps URL) hand off to the OS without reading contacts or device GPS.
- **Account creation and deletion note:** Staff accounts cannot be created in the app; they are workplace accounts provisioned and deactivated by a `SUPER_ADMIN` (`More → Staff`). Confirm in Google Play's Data safety form that accounts are employer-provisioned staff accounts, and link IronDost's privacy policy URL (`https://irondost-app.web.app/privacy` or production domain).

## 5. Store screenshots

Use five screens matching the golden test scenes (excluding Sign-in so every screenshot shows real operational UI):

| Order | Screen | Golden test reference | What the screenshot highlights |
|---|---|---|---|
| 1 | **Today** | `test/goldens/today_golden_test.dart` | "Next up · Delivery" card, needs-attention counts, today's 2 pickups, and 2 orders at the workshop |
| 2 | **Order detail** | `test/goldens/order_detail_golden_test.dart` | Out-for-delivery order with items, rupee totals, Call and Directions buttons, and "Mark delivered" next step |
| 3 | **Orders** | `test/goldens/orders_golden_test.dart` | Search bar, status filter pills, secondary chips, and 4 Hyderabad orders |
| 4 | **More** | `test/goldens/more_golden_test.dart` | Operations, Storefront, Reports and logs, and Administration sections |
| 5 | **Settings** | `test/goldens/settings_golden_test.dart` | Super-admin business rules, order totals, and travel charge configuration |

Required export dimensions:
- **App Store Connect:** 6.9-inch iPhone portrait (`1260 × 2736` PNG, 24-bit RGB, no alpha channel), plus `1024 × 1024` opaque app icon.
- **Google Play Console:** Phone portrait (`1080 × 1920` PNG, at least 4 screenshots recommended), `1024 × 500` feature graphic (JPEG or 24-bit PNG, no time-sensitive discount text), and `512 × 512` 32-bit PNG icon.

> Note: Alchemist CI goldens (`test/goldens/goldens/ci/*.png`) render text as Ahem blocks for deterministic Linux/macOS CI diffs. Capture the final store PNGs from an iPhone Simulator running the real fonts with the same sample Hyderabad data (as `apps/customer/store/build_store_assets.py` does for the customer app).

## 6. Review notes (App Store App Review & Google Play App Access)

Every screen after `/sign-in` requires an authenticated `ADMIN` or `SUPER_ADMIN` user, so **both Apple App Review and Google Play App Access require working staff sign-in credentials**. Without valid credentials, reviewers will reject the submission under Apple Guideline 2.1 (App Completeness) / Google Play App Access policy.

Draft instructions to paste into App Store Connect (*App Review Information → Notes*) and Google Play Console (*App content → App access*) once the owner decides the review account setup:

> IronDost Admin is used by IronDost laundry and ironing staff in Hyderabad to manage daily pickups, workshop processing, deliveries, door payments, and customer support. There is no public sign-up in the app; staff accounts are created by a super-admin.
>
> Sign in with the reviewer staff credentials provided here to:
> 1. View today's scheduled pickups, workshop orders, deliveries, and attention counts on the Today tab.
> 2. Open an order to inspect items, customer Call / Directions actions, and order status steps.
> 3. Search and filter orders on the Orders tab, or browse Customers, Dues, Issues, Catalogue, and Settings under the More tab.
>
> Please do not call real customer phone numbers if testing against the live environment; sample review orders are pre-loaded on this account.

## 7. Only the owner can do

- [ ] **Apple Developer & App Store Connect app record:** Register bundle ID `com.irondost.admin` (with Push Notifications capability) under team `AQLMTLP6PD` and create the **IronDost Admin** app record in App Store Connect.
- [ ] **Google Play Console app record:** Create **IronDost Admin** (`com.irondost.admin`, Free, English) under the organisation Play Console account.
- [ ] **Android upload key:** Generate or select the upload keystore (`.jks`), back up the `.jks` and passwords in a password manager outside git, and create `apps/admin_app/android/key.properties` from `key.properties.example`.
- [ ] **Firebase & APNs setup for `com.irondost.admin`:** Ensure both Android and iOS `com.irondost.admin` apps exist in Firebase project `irondost-app`, run `flutterfire configure` inside `apps/admin_app` (replacing the placeholder `lib/firebase_options.dart` and adding `ios/Runner/GoogleService-Info.plist`), add the Play App Signing and upload-key SHA-1 / SHA-256 fingerprints in Firebase, and confirm the team's APNs `.p8` key is uploaded under Firebase Cloud Messaging.
- [ ] **Review sign-in account:** Provision the reviewer credentials and safe sample orders on the production environment, then enter them in App Store Connect (*Sign-in required*) and Google Play Console (*App access*).
- [ ] **TestFlight and Google Play internal track testers:** Upload the first signed `.ipa` and `.aab`, add internal staff testers by email, and run an on-device smoke test (sign in, push notification, camera pickup photo, delivery completion, sign out).
- [ ] **Press submit:** Review privacy answers, screenshots, and listing copy in both consoles and click *Add for Review* / *Send changes for review*.

## 8. Open owner questions

1. **Reviewer sign-in:** Create a third staff account (`ADMIN`, email + password) dedicated to App Review with sample orders, or support a review-only test phone number? *(Note: production builds currently expose email + password sign-in only; dev phone sign-in is gated behind `FLAVOR=dev`.)*
2. **Public vs unlisted App Store distribution:** Apple recommends **unlisted app distribution** (or Apple Business Manager) for apps that only a company's own staff can use, and App Review may question a public App Store listing for an employee-only app. Keep the listing public, or request unlisted distribution from Apple?
