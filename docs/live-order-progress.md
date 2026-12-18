# Live order progress (lock screen)

The customer sees where an active order is without opening the app: the latest status and the five timeline steps
(Booked, Picked up, Cleaning, Out for delivery, Delivered).

## How it works

**Android: an ongoing notification per order.**
- New app versions register their phone with `liveProgress: true` (`POST /v1/me/devices`).
- For those phones only, `order_status` pushes go as data only, with `title`, `body`, `step` and `steps`.
- The app draws the notification itself (`lib/features/push/live_progress.dart`, also from a background isolate when
  the app is closed). It uses the `order_updates` channel and the order id as its tag, so each status replaces the
  last.
- While the order moves, it is ongoing and shows a progress bar. Once the order is delivered or cancelled it can be
  swiped away.
- Older app versions and iPhones still get ordinary notifications, grouped per order.

**iPhone: a Live Activity per order** (lock screen and Dynamic Island, iOS 16.2 and later).
- The app starts or updates one for each active order whenever it loads them. It ends the ones whose order has
  ended (`lib/features/push/live_activities.dart` with `ios/Runner/LiveActivityChannel.swift`).
- Each activity's push token goes to `PUT /v1/orders/{id}/live-activity`.
- On every customer-facing status change the API sends the new state through FCM (`apns.liveActivityToken`).
  Delivered and cancelled orders get an `end` event that leaves the card up for an hour. The rows in
  `order_live_activities` are then deleted.
- The card is drawn by the widget extension in `ios/OrderLiveActivity/`. Tapping it opens
  `https://irondost.in/o/<orderId>`.

**Deploy the API before shipping app builds with this.** The API refuses fields it does not know
(`forbidNonWhitelisted`). Against an older API, a new build's device registration (with `liveProgress`) fails with 400,
and that phone gets no pushes at all.

## iPhone setup (done 18 Dec 2026)

The widget extension target **OrderLiveActivity** is in the Xcode project: bundle id
`com.irondost.customer.OrderLiveActivity`, team `AQLMTLP6PD`, iOS 16.2, automatic signing, base configurations
`Flutter/Debug.xcconfig` (Debug) and `Flutter/Release.xcconfig` (Release, Profile) so its version matches the app's,
embedded in Runner before *Thin Binary*. A signed App Store archive (2.4.4, build 116) was built with it.

Firebase must use an **APNs auth key (.p8)**, not a certificate, for Cloud Messaging: FCM only sends Live Activity
updates with a key. The owner confirmed this is set up.

If the extension ever has to come out (for example a signing problem), remove the target in Xcode; the app still runs,
and the Live Activity code does nothing without it.

This was checked on the iPhone 17 simulator, and on a real iPhone 15 against a local API:
- the card on the lock screen and in the Dynamic Island;
- an update from Booked to Out for delivery;
- a tap opening the order.

Server-sent updates need a real iPhone: the simulator has no APNs.
