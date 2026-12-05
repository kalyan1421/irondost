import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/routes.dart';
import '../../core/money.dart';
import '../../data/api_client.dart';
import '../../design/theme.dart';
import '../../design/widgets/alert_sheet.dart';
import '../../design/widgets/id_button.dart';
import '../../l10n/l10n.dart';
import '../auth/session.dart';

/// What the customer still owes for delivered orders (pay after delivery). The server is the source of truth for
/// booking; this only lets the app say so early.
abstract class DuesRepository {
  Future<CustomerDuesDto> mine();
}

class ApiDuesRepository implements DuesRepository {
  ApiDuesRepository(this._api);
  final IronDostApi _api;

  @override
  Future<CustomerDuesDto> mine() async {
    try {
      return await _api.me.customerDuesControllerMine();
    } catch (e, st) {
      Error.throwWithStackTrace(ApiFailure.from(e), st);
    }
  }
}

final duesRepositoryProvider = Provider<DuesRepository>((ref) => ApiDuesRepository(ref.watch(apiProvider)));

/// The customer's dues, oldest first. Null while unknown: not signed in, or the call failed. A failed call never blocks
/// booking and never shows a banner; the next refresh (app resume, a payment, an order change) tries again.
final duesProvider = FutureProvider<CustomerDuesDto?>((ref) async {
  final session = await ref.watch(sessionProvider.future);
  if (session is! SignedIn) return null;
  try {
    final dues = await ref.watch(duesRepositoryProvider).mine();
    // The server no longer blocks this customer: forget what a refused booking told us.
    if (dues.items.isEmpty && ref.mounted) ref.read(serverDuesBlockProvider.notifier).clear();
    return dues;
  } catch (_) {
    return null;
  }
});

/// One order that must be paid before another pickup can be booked.
class DuesBlock {
  const DuesBlock({required this.orderId, required this.orderNumber, required this.duePaise});

  final String orderId;
  final String orderNumber;
  final num duePaise;

  /// The oldest unpaid order from the API's 409 `DUES_OUTSTANDING` (details `orderId`, `orderNumber`, `duePaise`).
  static DuesBlock? fromFailure(Object error) {
    if (error is! ApiFailure || error.code != 'DUES_OUTSTANDING') return null;
    final d = error.details;
    final id = d?['orderId'];
    final number = d?['orderNumber'];
    final due = d?['duePaise'];
    if (id is! String || number is! String) return null;
    return DuesBlock(orderId: id, orderNumber: number, duePaise: due is num ? due : 0);
  }
}

/// A refused quote or order (409 `DUES_OUTSTANDING`) remembered until the dues are paid.
final serverDuesBlockProvider = NotifierProvider<ServerDuesBlock, DuesBlock?>(ServerDuesBlock.new);

class ServerDuesBlock extends Notifier<DuesBlock?> {
  @override
  DuesBlock? build() => null;

  void set(DuesBlock block) => state = block;
  void clear() {
    if (state != null) state = null;
  }
}

/// Why a new pickup cannot be booked now, if known: the oldest due order from the dues call, else the server's refusal.
final bookingBlockProvider = Provider<DuesBlock?>((ref) {
  final first = ref.watch(duesProvider).value?.items.firstOrNull;
  if (first != null) return DuesBlock(orderId: first.orderId, orderNumber: first.orderNumber, duePaise: first.duePaise);
  return ref.watch(serverDuesBlockProvider);
});

/// Opens the online payment for what is due on [orderId] (the existing pay-due flow, Razorpay).
Future<void> payDueOrder(BuildContext context, String orderId, {OrderDto? order}) async {
  await context.push(Routes.pay(orderId, due: true), extra: order);
}

/// "Please pay ₹248 for order ID001042 before booking a new pickup", with Pay now and Cancel.
Future<void> showDuesBlockedDialog(BuildContext context, DuesBlock block) async {
  final pay = await showIdAlert(
    context,
    icon: LucideIcons.circleAlert,
    title: context.l10n.duesBlockTitle,
    body: context.l10n.duesBlockBody(rupees(block.duePaise), block.orderNumber),
    primaryLabel: context.l10n.duesBannerPayNow,
    secondaryLabel: context.l10n.commonCancel,
    barrierDismissible: true,
  );
  if (pay == true && context.mounted) await payDueOrder(context, block.orderId);
}

/// Reloads the dues now (a payment, an order change, coming back to the app).
void refreshDues(WidgetRef ref) => ref.invalidate(duesProvider);
void refreshDuesIn(ProviderContainer container) => container.invalidate(duesProvider);

/// The banner for what is due after delivery: Home and the top of the Orders tab. Nothing when nothing is due.
class DuesBanner extends ConsumerWidget {
  const DuesBanner({super.key, this.bottomGap = IdSpace.s4});

  /// Space under the banner (nothing is added when the banner is not shown).
  final double bottomGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dues = ref.watch(duesProvider).value;
    final first = dues?.items.firstOrNull;
    if (dues == null || first == null || dues.totalDuePaise <= 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    final amount = rupees(dues.totalDuePaise);
    final title = dues.items.length > 1 ? l10n.duesBannerMany(amount, dues.items.length) : l10n.duesBannerOne(rupees(first.duePaise), first.orderNumber);
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: DuesNotice(title: title, onPay: () => payDueOrder(context, first.orderId)),
    );
  }
}

/// The amber "₹X is due" card with a Pay now button.
class DuesNotice extends StatelessWidget {
  const DuesNotice({super.key, required this.title, required this.onPay});

  final String title;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const Key('dues-banner'),
        padding: const EdgeInsets.all(IdSpace.s4),
        decoration: BoxDecoration(color: c.warningSoft, borderRadius: BorderRadius.circular(IdRadius.md)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.circleAlert, size: IdSize.iconMd, color: c.warning),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.title),
                      const SizedBox(height: IdSpace.s1),
                      Text(context.l10n.duesBannerBody, style: t.body),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: IdSpace.s3),
            IdButton(label: context.l10n.duesBannerPayNow, expand: true, onPressed: onPay),
          ],
        ),
      ),
    );
  }
}
