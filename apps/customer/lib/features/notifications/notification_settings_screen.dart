import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import 'notification_settings.dart';

/// Account → Notification settings: an "Offers and news" switch, and order updates shown as always on.
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text('Notification settings', style: context.text.titleLg)),
      body: switch (settings) {
        AsyncValue(:final value?) => _Settings(offers: value.offers),
        AsyncValue(hasError: true, isLoading: false) => StateView(
            icon: LucideIcons.cloudOff,
            title: "Couldn't load your settings",
            body: 'Check your connection and try again.',
            primary: IdButton(label: 'Try again', onPressed: () => ref.invalidate(notificationSettingsProvider)),
          ),
        _ => const Center(child: CircularProgressIndicator(semanticsLabel: 'Loading your settings')),
      },
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings({required this.offers});

  final bool offers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final t = context.text;

    Future<void> toggle(bool on) async {
      final saved = await ref.read(notificationSettingsProvider.notifier).setOffers(on);
      if (!saved && context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text("Couldn't save. Check your connection and try again.")));
      }
    }

    Widget row({required String title, required String detail, required Widget trailing}) => MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: IdSpace.s4, vertical: IdSpace.s3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.bodyLg.copyWith(fontWeight: FontWeight.w500)),
                      Text(detail, style: t.caption.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: IdSpace.s3),
                trailing,
              ],
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.all(IdSpace.s5),
      children: [
        IdListGroup(
          children: [
            row(
              title: 'Offers and news',
              detail: 'Discounts and new services.',
              trailing: Switch(key: const Key('offers-switch'), value: offers, onChanged: toggle),
            ),
            row(
              title: 'Order updates (always on)',
              detail: 'Pickup, delivery, payments and your reports. Needed to run your orders.',
              trailing: Semantics(
                label: 'Always on',
                child: Icon(LucideIcons.lock, size: IdSize.iconSm, color: c.textMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: IdSpace.s4),
        Text(
          "To stop all notifications, turn them off for IronDost in your phone's settings.",
          style: t.caption.copyWith(color: c.textMuted),
        ),
      ],
    );
  }
}
