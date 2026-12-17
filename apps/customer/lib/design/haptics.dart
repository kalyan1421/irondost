import 'package:flutter/services.dart';

/// One vocabulary for touch feedback, so taps feel the same everywhere: a tick for choosing, a light tap for adding or
/// moving forward, and a firmer one only for a finished milestone (an order placed).
abstract final class IdHaptics {
  /// Choosing between options: a tab, a slot, an item count going down.
  static void select() => HapticFeedback.selectionClick();

  /// Adding something or taking the main step forward.
  static void tap() => HapticFeedback.lightImpact();

  /// A milestone the customer waited for: the order is placed.
  static void success() => HapticFeedback.mediumImpact();
}
