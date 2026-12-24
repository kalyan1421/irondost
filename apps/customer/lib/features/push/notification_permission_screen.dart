import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import 'push_handler.dart';
import '../../l10n/l10n.dart';

/// "Know when we're at your door": the reason to allow notifications, shown after the first address or
/// the first booking and before the system prompt, so the prompt is not the first the customer hears of it.
class NotificationPermissionScreen extends ConsumerStatefulWidget {
  const NotificationPermissionScreen({super.key, this.moment = PushMoment.booking});

  final PushMoment moment;

  @override
  ConsumerState<NotificationPermissionScreen> createState() =>
      _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState
    extends ConsumerState<NotificationPermissionScreen> {
  bool _asking = false;
  bool _leaving = false;
  bool _closed = false;

  Future<void> _turnOn() async {
    if (_asking || _leaving) return;
    setState(() => _asking = true);
    try {
      await ref.read(pushOfferProvider).turnOn();
    } finally {
      // Even if the system prompt or registering the phone fails, the customer must never be stuck here.
      _close();
    }
  }

  Future<void> _notNow() async {
    if (_asking || _leaving) return;
    _leaving = true;
    try {
      await ref.read(pushOfferProvider).markOffered(widget.moment);
    } finally {
      _close();
    }
  }

  /// Closes this screen's own navigator. context.pop closes the first navigator that can go back, which under the
  /// bottom-nav shell is the tab's navigator, so the prompt stayed on screen after "Not now" (found 18 Dec 2026).
  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    _leaving = true;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_asking && !_leaving) _notNow();
      },
      child: Scaffold(
        backgroundColor: context.plainPage,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(IdSpace.s6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const ExcludeSemantics(child: _Preview()),
                        const SizedBox(height: 28),
                        Semantics(
                          header: true,
                          child: Text(
                            context.l10n.notificationPermissionTitle,
                            style: t.headline,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: IdSpace.s2),
                        Text(
                          context.l10n.notificationPermissionBody,
                          style: t.bodyLg.copyWith(color: c.textMuted),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  IdSpace.s5,
                  IdSpace.s3,
                  IdSpace.s5,
                  IdSpace.s4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IdButton(
                      label: context.l10n.notificationPermissionTurnOn,
                      icon: LucideIcons.bell,
                      loading: _asking,
                      onPressed: _turnOn,
                    ),
                    const SizedBox(height: IdSpace.s1),
                    IdButton.text(
                      label: context.l10n.notificationPermissionNotNow,
                      onPressed: _asking ? null : _notNow,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One example transactional notification.
class _Preview extends StatelessWidget {
  const _Preview();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(IdSpace.s4),
    decoration: BoxDecoration(
      color: context.colors.surfaceSoft,
      borderRadius: BorderRadius.circular(IdRadius.lg),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          LucideIcons.bell,
          size: IdSize.iconLg,
          color: context.colors.textMuted,
        ),
        const SizedBox(width: IdSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.notificationPermissionPreviewApp, style: context.text.labelSm),
              const SizedBox(height: IdSpace.s1),
              Text(
                context.l10n.notificationPermissionPreviewBody,
                style: context.text.body,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
