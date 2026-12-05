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
import '../../design/widgets/id_button.dart';
import '../../design/widgets/state_view.dart';
import '../../design/widgets/surfaces.dart';
import '../../l10n/l10n.dart';
import '../orders/order_repository.dart';
import '../orders/receipt_pdf.dart';

/// Receipt facts always come from a fresh server-confirmed order and its captured payments.
class PaymentReceiptScreen extends ConsumerWidget {
  const PaymentReceiptScreen({super.key, required this.orderId});
  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(orderProvider(orderId));
    final order = async.value;
    final t = context.text;
    final c = context.colors;
    void back() => context.canPop() ? context.pop() : context.go(Routes.order(orderId));
    final backButton = IdButton.outline(label: context.l10n.paymentReceiptScreenBackToOrder, onPressed: back, expand: true);
    Widget body;
    if (async.hasError) {
      body = StateView(icon: LucideIcons.circleAlert, title: context.l10n.paymentReceiptScreenCouldNotConfirm,
        body: context.l10n.paymentReceiptScreenCheckOrderFirst,
        primary: IdButton(label: context.l10n.paymentReceiptScreenCheckAgain, onPressed: () => ref.invalidate(orderProvider(orderId))), secondary: backButton);
    } else if (order == null || async.isLoading) {
      body = Center(child: CircularProgressIndicator(semanticsLabel: context.l10n.paymentReceiptScreenChecking));
    } else if (order.paymentStatus != PaymentStatus.paid || order.amountDuePaise > 0) {
      body = StateView(icon: LucideIcons.clock, title: context.l10n.paymentReceiptScreenCheckPaymentTitle,
        body: order.paymentStatus == PaymentStatus.refunded ? context.l10n.paymentReceiptScreenRefundActivity
          : context.l10n.paymentReceiptScreenStillDue(rupees(order.amountDuePaise)),
        primary: backButton);
    } else {
      final payments = [...?order.payments]..sort((a, b) => a.capturedAt.compareTo(b.capturedAt));
      body = SafeArea(child: Column(children: [
        Expanded(child: ListView(padding: const EdgeInsets.all(IdSpace.s5), children: [
          Icon(LucideIcons.circleCheck, color: c.success, size: 48),
          const SizedBox(height: IdSpace.s5),
          Semantics(header: true, liveRegion: true, child: Text(
            payments.isEmpty ? context.l10n.paymentReceiptScreenFullyPaid : context.l10n.paymentReceiptScreenAmountPaid(rupees(payments.last.amountPaise)),
            style: t.headline, textAlign: TextAlign.center)),
          const SizedBox(height: IdSpace.s3),
          Text(context.l10n.paymentReceiptScreenThanks(order.orderNumber), style: t.bodyLg, textAlign: TextAlign.center),
          const SizedBox(height: IdSpace.s5),
          IdCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(order.orderNumber, style: t.orderId),
            Text(context.l10n.paymentReceiptScreenTotalReceived(rupees(order.paidPaise)), style: t.title),
            Text(paidHow(order), style: t.body),
          ])),
          for (final p in payments) ...[
            const SizedBox(height: IdSpace.s3),
            IdCard(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${rupees(p.amountPaise)} · ${switch (p.provider) { PaymentProvider.cash => context.l10n.paymentReceiptScreenCash, PaymentProvider.upiShop => context.l10n.paymentReceiptScreenUpi, _ => context.l10n.paymentReceiptScreenOnline }}', style: t.title),
              Text(istDateTimeLabel(p.capturedAt), style: t.body),
              if (p.reference != null) SelectableText(p.reference!, style: t.caption),
            ])),
          ],
        ])),
        Padding(padding: const EdgeInsets.all(IdSpace.s5), child: Column(mainAxisSize: MainAxisSize.min, children: [
          ShareReceiptButton(order: order),
          const SizedBox(height: IdSpace.s2),
          backButton,
        ])),
      ]));
    }
    return Scaffold(appBar: AppBar(leading: BackButton(onPressed: back), title: Text(context.l10n.paymentReceiptScreenTitle)), body: body);
  }
}
