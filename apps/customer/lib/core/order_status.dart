import '../data/api/export.dart';
import '../l10n/l10n.dart';

/// Chip tones from the design system's "Order status" page.
enum StatusTone { info, accent, success, warning, neutral }

/// Customer-facing words for each API status. Internal dispatch steps are never mentioned.
extension OrderStatusCopy on OrderStatus {
  String get customerLabel => switch (this) {
        OrderStatus.pending => appStrings.orderStatusBooked,
        OrderStatus.pickupAssigned => appStrings.orderStatusPartnerAssigned,
        OrderStatus.pickedUp => appStrings.orderStatusPickedUp,
        OrderStatus.processing => appStrings.orderStatusBeingCleaned,
        OrderStatus.readyForDelivery => appStrings.orderStatusCheckedAndReady,
        OrderStatus.deliveryAssigned => appStrings.orderStatusOutForDeliverySoon,
        OrderStatus.outForDelivery => appStrings.orderStatusOutForDelivery,
        OrderStatus.delivered => appStrings.orderStatusDelivered,
        OrderStatus.cancelled => appStrings.orderStatusCancelled,
        OrderStatus.$unknown => appStrings.orderStatusUpdating,
      };

  StatusTone get tone => switch (this) {
        OrderStatus.deliveryAssigned || OrderStatus.outForDelivery => StatusTone.accent,
        OrderStatus.delivered => StatusTone.success,
        OrderStatus.cancelled || OrderStatus.$unknown => StatusTone.neutral,
        _ => StatusTone.info,
      };

  /// Step 1–5 on the customer timeline: Booked, Picked up, Cleaning, Out for delivery, Delivered.
  int get timelineStep => switch (this) {
        OrderStatus.pending || OrderStatus.pickupAssigned => 1,
        OrderStatus.pickedUp => 2,
        OrderStatus.processing || OrderStatus.readyForDelivery => 3,
        OrderStatus.deliveryAssigned || OrderStatus.outForDelivery => 4,
        OrderStatus.delivered => 5,
        OrderStatus.cancelled || OrderStatus.$unknown => 0,
      };
}
