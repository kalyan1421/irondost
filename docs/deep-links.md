# Deep links, campaign links and install attribution (customer app 2.1.0)

Links to `irondost.in` open the IronDost customer app when it is installed (Android App Links, iOS Universal Links) and
fall back to the website when it is not. The website serves the verification files; the app declares the domains.

## Identifiers

| What | Value |
| --- | --- |
| Android package name (`applicationId`) | `com.irondost.customer` |
| iOS bundle id | `com.irondost.customer` |
| Apple team id | `AQLMTLP6PD` |
| iOS app id for the AASA file | `AQLMTLP6PD.com.irondost.customer` |
| Domain declared to Android and iOS | `irondost.in` only. `www.irondost.in` answers 301 to the apex, and neither platform follows redirects for verification (on Android 7–11 one failing host fails every host), so it is not declared. A `www` link opens the website, which redirects; inside the app `lib/app/links.dart` still accepts both hosts. |

## Paths the app opens

| Link | Opens | Also |
| --- | --- | --- |
| `/get?src=<src>&c=<campaign>` | Home | Records `src` and `c` as Firebase Analytics user properties |
| `/offers` | Offers | |
| `/o/<orderId>` | That order's detail | |
| `/r/<code>` | Home | Stores the referral code on the phone (`referralCodeProvider`) for checkout to send once the API accepts one |

Only these four are declared to Android and listed in the AASA file, so every other page (blog, prices…) stays in the
browser. Inside the app, campaign pushes and inbox rows can also link to `/orders/<id>`, `/catalogue`, `/basket`,
`/notifications`, `/help`, `/account` and any `https://` page (opened in the browser). The mapping lives in
`apps/customer/lib/app/links.dart` (`resolveLink`, `appLinkFor`) and the link-only paths are routes in
`apps/customer/lib/app/router.dart` (`Routes.linkRoutes`).

### How links reach the app

Flutter's built-in deep linking stays **off** on both platforms (`FlutterDeepLinkingEnabled` = false in `Info.plist`,
`flutter_deeplinking_enabled` = false in `AndroidManifest.xml`). With it on, the Firebase phone-number callback URL is
handed to the router and sign-in breaks. Instead `app_links` delivers incoming URLs to `deepLinkListenerProvider`, which
ignores every host except `irondost.in`. A link that arrives before sign-in (or before startup finishes) waits in
`pendingLinkProvider` and is opened as soon as the tabs are on screen.

## Verification files (served by the website session)

### Android: `https://irondost.in/.well-known/assetlinks.json`

```json
[{
  "relation": ["delegate_permission/common.handle_all_urls"],
  "target": {
    "namespace": "android_app",
    "package_name": "com.irondost.customer",
    "sha256_cert_fingerprints": ["98:D6:0D:20:6C:BC:43:56:64:5D:75:F1:DF:DA:A7:47:BE:83:E9:90:26:F5:F3:5B:EE:46:EE:4E:06:79:7B:F3"]
  }
}]
```

The fingerprint is the **Play App Signing** key's SHA-256 (Play Console → App integrity → App signing, also recorded in
`docs/play-store-release-flow.md`), set in `apps/web/public/.well-known/assetlinks.json`. Use the *app signing* key,
not the upload key: Play re-signs the app, so only that fingerprint matches installed copies. For local debug builds
you can add the debug keystore's SHA-256 as a second entry (`keytool -list -v -keystore ~/.android/debug.keystore`).

Check after deploy:

```bash
curl -s https://irondost.in/.well-known/assetlinks.json
adb shell pm verify-app-links --re-verify com.irondost.customer
adb shell pm get-app-links com.irondost.customer
```

### iOS: `https://irondost.in/.well-known/apple-app-site-association`

```json
{
  "applinks": {
    "details": [{
      "appIDs": ["AQLMTLP6PD.com.irondost.customer"],
      "components": [
        { "/": "/get" },
        { "/": "/offers" },
        { "/": "/o/*" },
        { "/": "/r/*" }
      ]
    }]
  }
}
```

Served as `application/json`, no redirect, on `irondost.in` (the only declared host).

> **TODO (owner):** in the Apple Developer portal → Identifiers → `com.irondost.customer`, turn on **Associated
> Domains**, then let Xcode regenerate the provisioning profiles (or re-download them in CI). The entitlement is already
> in `ios/Runner/Runner.entitlements`; a profile without the capability fails to sign.

## Install attribution (Android)

`irondost.in/get` sends people without the app to Google Play with a referrer. On first launch the app reads the Play
install referrer once (`play_install_referrer`) and sets user properties:

* `src` ← `src` or `utm_source`
* `c` ← `c` or `utm_campaign`
* when `utm_source=ref`, `utm_campaign` is also stored as the referral code.

The website currently builds `referrer=utm_source=<src>&utm_medium=<get_page|website>&utm_campaign=<c>`
(URL-encoded). iOS has no install referrer; there `src`/`c` are recorded only when a `/get` link opens the installed app.

To see them in Firebase: Analytics → Custom definitions → **Create custom dimension**, scope *User*, user property
`src`, and again for `c`. Until registered they are collected but not shown in reports.

## Analytics funnel

`app_open`, `address_saved`, `basket_started`, `slot_picked`, `order_placed`, `order_delivered`, `second_order`
(`apps/customer/lib/features/analytics/analytics.dart`, names in `Funnel`). `order_delivered` fires the first time
the app sees an order delivered (orders already delivered when 2.1.0 is installed are not replayed). `second_order`
fires with `order_placed` when the customer had exactly one earlier order. Mark `order_placed` as a key event in
Firebase → Analytics → Events.

## Rich push (campaigns)

Admin campaign pushes carry FCM `data = { type: 'campaign', campaignId, link, imageUrl }` plus a notification image
(Android `notification.imageUrl`, iOS `fcm_options.image` with `mutable-content: 1`). The inbox row's `data` JSON has the
same `link` and `imageUrl`. Tapping either opens `link` (an in-app path or an `https://` page); the inbox shows the image.

Android shows the image in the system notification with no app code. **iOS needs a Notification Service Extension**
to download and attach the image; until it is added, iOS shows the text only (not a release blocker).

The code is ready in `apps/customer/ios/NotificationService/` (`NotificationService.swift`, `Info.plist`). It reads
`fcm_options.image`, falling back to the data field `imageUrl`, downloads https images only, and attaches them; when iOS
cuts the extension off (about 30 s) it shows the text. It uses no Firebase SDK, so **no Podfile target is needed**: the
app gets Firebase through Swift Package Manager, and adding `pod 'Firebase/Messaging'` for the extension would pull a
second copy of Firebase through CocoaPods. The target is not in `Runner.xcodeproj` yet, because a target without its
App ID and profiles would break signed release builds.

### Owner steps (Rich push)

1. **Apple Developer portal → Identifiers → +** App ID `com.irondost.customer.NotificationService` (team `AQLMTLP6PD`).
   No capabilities needed.
2. **Profiles:** create an App Store distribution profile (and a development one) for that App ID. With automatic
   signing in Xcode this happens on the first archive.
3. **Xcode** (`apps/customer/ios/Runner.xcworkspace`) → File → New → Target → *Notification Service Extension*:
   product name `NotificationService`, language Swift, embed in `Runner`. When Xcode asks to activate the scheme, choose
   Cancel (keep Runner).
4. Xcode creates `ios/NotificationService/` with its own template files. Delete its `NotificationService.swift` and
   `Info.plist` from disk only if Xcode created new ones beside ours, so the target uses the two committed files
   (target → Build Settings → *Info.plist File* = `NotificationService/Info.plist`).
5. Target **NotificationService** → General: *Minimum Deployments* iOS 15.0 (same as Runner); Signing & Capabilities:
   team `AQLMTLP6PD`, bundle id `com.irondost.customer.NotificationService`.
6. Build Settings of the extension: *Marketing Version* `$(FLUTTER_BUILD_NAME)` and *Current Project Version*
   `$(FLUTTER_BUILD_NUMBER)` are already read by its `Info.plist`; add `Flutter/Release.xcconfig` (Release, Profile) and
   `Flutter/Debug.xcconfig` (Debug) as the target's base configurations so those variables are set. App Store Connect
   rejects an extension whose version differs from the app's.
7. Build Phases of **Runner**: make sure *Embed Foundation Extensions* (Xcode adds it) runs **before** *Thin Binary*,
   or `flutter build ipa` fails with a build cycle error.
8. CI/release signing: add the extension's profile wherever the Runner profile is listed (export options
   `provisioningProfiles`, or the CI secrets for manual signing).
9. Test: send a campaign push with an image from the admin to an iPhone with the app in the background; the
   notification shows the image (long-press to expand).
