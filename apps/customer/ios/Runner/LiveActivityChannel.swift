import ActivityKit
import Flutter
import Foundation

/// What an order's Live Activity holds. The widget extension (ios/OrderLiveActivity) declares the same type with the
/// same name and fields: ActivityKit matches the two by name, so change both together.
@available(iOS 16.2, *)
struct OrderProgressAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    var title: String
    var body: String
    /// Step on the app's timeline, 1 to `steps` (0 when there is none, e.g. cancelled).
    var step: Int
    var steps: Int
  }

  var orderId: String
  var orderNumber: String
}

/// The `irondost/live_activity` channel: the app keeps one Live Activity per active order (lock screen and Dynamic
/// Island) and hands each one's push token back, so the server can update it while the app is closed.
///
/// Dart calls `isSupported` and `sync` with the active orders (`orderId`, `orderNumber`, `title`, `body`, `step`,
/// `steps`): activities for those are started or updated, any other is ended. Swift calls `token` with
/// `{orderId, token}` whenever iOS gives an activity a push token.
///
/// Runs on the main actor, and one sync at a time: two syncs overlapping could both see no activity for an order and
/// start two.
@MainActor
final class LiveActivityChannel {
  private let channel: FlutterMethodChannel
  private var watched = Set<String>()
  private var lastSync: Task<Void, Never>?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "irondost/live_activity", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      if #available(iOS 16.2, *) {
        result(ActivityAuthorizationInfo().areActivitiesEnabled)
      } else {
        result(false)
      }
    case "sync":
      guard #available(iOS 16.2, *) else { return result(nil) }
      let orders = ((call.arguments as? [String: Any])?["orders"] as? [[String: Any]]) ?? []
      let previous = lastSync
      lastSync = Task {
        await previous?.value
        await self.sync(orders)
        result(nil)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @available(iOS 16.2, *)
  private func sync(_ orders: [[String: Any]]) async {
    var wanted: [String: [String: Any]] = [:]
    for order in orders {
      if let id = order["orderId"] as? String { wanted[id] = order }
    }
    var running = Set<String>()
    for activity in Activity<OrderProgressAttributes>.activities {
      let id = activity.attributes.orderId
      if let order = wanted[id], activity.activityState == .active, !running.contains(id) {
        running.insert(id)
        await activity.update(ActivityContent(state: Self.state(order), staleDate: nil))
        watchToken(activity)
      } else {
        // The order ended (or the app no longer lists it), or a second card for the same order: take it off.
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
    guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
    for (id, order) in wanted where !running.contains(id) {
      let attributes = OrderProgressAttributes(orderId: id, orderNumber: order["orderNumber"] as? String ?? "")
      do {
        let activity = try Activity.request(
          attributes: attributes,
          content: ActivityContent(state: Self.state(order), staleDate: nil),
          pushType: .token
        )
        watchToken(activity)
      } catch {
        NSLog("Live Activity not started for order \(id): \(error)")
      }
    }
  }

  @available(iOS 16.2, *)
  private static func state(_ order: [String: Any]) -> OrderProgressAttributes.ContentState {
    OrderProgressAttributes.ContentState(
      title: order["title"] as? String ?? "",
      body: order["body"] as? String ?? "",
      step: order["step"] as? Int ?? 0,
      steps: order["steps"] as? Int ?? 5
    )
  }

  /// Passes each push token iOS gives the activity (it can change) to Dart, which sends it to the server.
  @available(iOS 16.2, *)
  private func watchToken(_ activity: Activity<OrderProgressAttributes>) {
    guard !watched.contains(activity.id) else { return }
    watched.insert(activity.id)
    let orderId = activity.attributes.orderId
    Task {
      for await data in activity.pushTokenUpdates {
        let token = data.map { String(format: "%02x", $0) }.joined()
        await MainActor.run {
          self.channel.invokeMethod("token", arguments: ["orderId": orderId, "token": token])
        }
      }
    }
  }
}
