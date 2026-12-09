import 'package:flutter/widgets.dart';

/// Closes the on-screen keyboard when the user taps anywhere that is not another control.
///
/// iOS has no back key to hide the keyboard, so without this a long form (issue reply, new order, cancel reason)
/// leaves its own buttons hidden under the keyboard. Buttons and fields inside still get their taps first.
class DismissKeyboardOnTap extends StatelessWidget {
  const DismissKeyboardOnTap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
