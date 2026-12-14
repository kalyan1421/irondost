import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../core/order_text.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/choice_card.dart';
import '../../design/widgets/id_button.dart';
import '../../l10n/l10n.dart';
import 'dues.dart';
import 'order_repository.dart';
import 'orders_list.dart';

/// "Pay ₹180 for ID001042": what is still owed on an order, paid online now or left for cash at delivery.
///
/// A delivered order that is still owed has nothing left to choose (the clothes are home): it goes straight to online payment.
Future<void> showPayDueSheet(BuildContext context, OrderDto order) {
  if (order.dueState == DueState.dueAfterDelivery) return payDueOrder(context, order.id, order: order);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PayDueSheet(order: order),
  );
}

class _PayDueSheet extends ConsumerStatefulWidget {
  const _PayDueSheet({required this.order});
  final OrderDto order;

  @override
  ConsumerState<_PayDueSheet> createState() => _PayDueSheetState();
}

class _PayDueSheetState extends ConsumerState<_PayDueSheet> {
  bool _online = true;
  bool _working = false;
  String? _error;

  Future<void> _go() async {
    final order = widget.order;
    if (_online) {
      final router = GoRouter.of(context);
      Navigator.pop(context);
      await router.push(Routes.pay(order.id, due: true), extra: order);
      return;
    }
    // Cash: an online order that was never paid has to become a cash one so the partner collects it.
    if (order.paymentMethod == PaymentMethod.cod) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _working = true;
      _error = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await container.read(orderRepositoryProvider).payOnDelivery(order.id);
      container.invalidate(orderProvider(order.id));
      refreshOrdersIn(container);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      final ok = context.l10n.payDueCashOk(rupees(order.amountDuePaise));
      Navigator.pop(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(ok)));
    } on ApiFailure catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = e.isConnectivity ? context.l10n.payDueErrorOffline : context.l10n.payDueErrorCash;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    final o = widget.order;
    final due = rupees(o.amountDuePaise);
    final l10n = context.l10n;
    final title = l10n.payDueTitle(due, o.orderNumber);
    final at = title.indexOf(o.orderNumber);
    final delivery = keepWindowTogether('${dayLong(o.deliveryDate, today: istToday())}, ${windowFromLabel(o.deliverySlotLabel)}');

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(IdSpace.s4, 0, IdSpace.s4, IdSpace.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text.rich(
                at < 0
                    ? TextSpan(text: title)
                    : TextSpan(
                        text: title.substring(0, at),
                        children: [
                          TextSpan(text: o.orderNumber, style: t.orderIdLg),
                          if (at + o.orderNumber.length < title.length) TextSpan(text: title.substring(at + o.orderNumber.length)),
                        ],
                      ),
                style: t.titleLg,
              ),
            ),
            const SizedBox(height: IdSpace.s1),
            Text(l10n.payDueSubtitle(piecesLabel(o), delivery), style: t.bodyLg.copyWith(color: c.textMuted)),
            const SizedBox(height: IdSpace.s4),
            ChoiceCard(
              icon: LucideIcons.smartphone,
              title: l10n.payDueOnlineTitle,
              description: l10n.payDueOnlineBody,
              selected: _online,
              onTap: _working ? () {} : () => setState(() => _online = true),
            ),
            const SizedBox(height: IdSpace.s2),
            ChoiceCard(
              icon: LucideIcons.banknote,
              title: l10n.payDueCashTitle,
              description: l10n.payDueCashBody,
              selected: !_online,
              onTap: _working ? () {} : () => setState(() => _online = false),
            ),
            if (_error != null) ...[
              const SizedBox(height: IdSpace.s3),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: t.body.copyWith(color: c.danger)),
              ),
            ],
            const SizedBox(height: IdSpace.s4),
            IdButton(label: _online ? l10n.payDuePayOnline(due) : l10n.payDuePayCash(due), expand: true, loading: _working, onPressed: _go),
            const SizedBox(height: IdSpace.s2),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_online ? LucideIcons.shieldCheck : LucideIcons.banknote, size: IdSize.iconSm, color: c.textMuted),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _online ? l10n.payDueSecure : l10n.payDueCashNote,
                    style: t.caption.copyWith(color: c.textMuted),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
