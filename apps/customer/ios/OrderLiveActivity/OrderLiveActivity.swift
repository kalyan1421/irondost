import ActivityKit
import SwiftUI
import WidgetKit

/// Same name and fields as OrderProgressAttributes in Runner/LiveActivityChannel.swift: ActivityKit matches them by name.
struct OrderProgressAttributes: ActivityAttributes {
  public struct ContentState: Codable, Hashable {
    var title: String
    var body: String
    var step: Int
    var steps: Int
  }

  var orderId: String
  var orderNumber: String
}

private let brand = Color(red: 0x1F / 255, green: 0x4F / 255, blue: 0xD1 / 255)
// The lock screen card is always light, so its text colours are fixed rather than following the phone's mode.
private let ink = Color(red: 0x0F / 255, green: 0x1B / 255, blue: 0x33 / 255)
private let muted = Color(red: 0x52 / 255, green: 0x5E / 255, blue: 0x72 / 255)
private let track = Color(red: 0xDF / 255, green: 0xE5 / 255, blue: 0xED / 255)

@main
struct OrderLiveActivityBundle: WidgetBundle {
  var body: some Widget {
    OrderLiveActivityWidget()
  }
}

/// An order's progress on the lock screen and in the Dynamic Island: the latest status in IronDost's words, the order
/// number, and the five timeline steps. Tapping it opens the order (irondost.in/o/<id>, handled by the app).
struct OrderLiveActivityWidget: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: OrderProgressAttributes.self) { context in
      LockScreenView(attributes: context.attributes, state: context.state)
        .activityBackgroundTint(Color.white)
        .activitySystemActionForegroundColor(brand)
        .widgetURL(orderURL(context.attributes))
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: "tshirt.fill").foregroundColor(brand).padding(.leading, 4)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Text(context.attributes.orderNumber).font(.caption).foregroundColor(.white.opacity(0.7))
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(alignment: .leading, spacing: 6) {
            Text(context.state.title).font(.headline).foregroundColor(.white)
            Steps(step: context.state.step, steps: context.state.steps, empty: Color.white.opacity(0.25))
          }
        }
      } compactLeading: {
        Image(systemName: "tshirt.fill").foregroundColor(brand)
      } compactTrailing: {
        Text("\(context.state.step)/\(context.state.steps)").font(.caption2).monospacedDigit()
      } minimal: {
        Image(systemName: "tshirt.fill").foregroundColor(brand)
      }
      .widgetURL(orderURL(context.attributes))
    }
  }

  private func orderURL(_ attributes: OrderProgressAttributes) -> URL? {
    URL(string: "https://irondost.in/o/\(attributes.orderId)")
  }
}

private struct LockScreenView: View {
  let attributes: OrderProgressAttributes
  let state: OrderProgressAttributes.ContentState

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("IronDost").font(.caption).bold().foregroundColor(brand)
        Spacer()
        Text(attributes.orderNumber).font(.caption).foregroundColor(muted)
      }
      Text(state.title).font(.headline).foregroundColor(ink)
      if !state.body.isEmpty {
        Text(state.body).font(.subheadline).foregroundColor(muted).lineLimit(2)
      }
      Steps(step: state.step, steps: state.steps, empty: track)
    }
    .padding(16)
  }
}

/// One segment per timeline step, filled up to the current one.
private struct Steps: View {
  let step: Int
  let steps: Int
  let empty: Color

  var body: some View {
    HStack(spacing: 4) {
      ForEach(0..<max(steps, 1), id: \.self) { i in
        Capsule()
          .fill(i < step ? brand : empty)
          .frame(height: 5)
      }
    }
    .accessibilityElement()
    .accessibilityLabel("Step \(step) of \(steps)")
  }
}
