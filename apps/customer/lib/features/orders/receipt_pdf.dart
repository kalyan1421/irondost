import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../core/money.dart';
import '../../core/order_text.dart';
import '../../core/quantities.dart';
import '../../core/slots.dart';
import '../../data/api_client.dart';
import '../../design/widgets/id_button.dart';

/// The lines of an order's receipt, in order, as label and amount. Shared by the PDF and its test.
List<(String, String)> receiptTotals(OrderDto o) => [
      ('Items', rupees(o.subtotalPaise)),
      if (o.discountPaise > 0) (o.promoCode ?? 'Discount', '−${rupees(o.discountPaise)}'),
      ('Travel charge', travelChargeLabel(o.deliveryFeePaise)),
      if (o.isExpress) ('Express charge', rupees(o.expressFeePaise)),
      ('Total', rupees(o.totalPaise)),
      if (o.paidPaise > 0) (paidHow(o), rupees(o.paidPaise)),
      if (o.refundedPaise > 0) ('Refunded', rupees(o.refundedPaise)),
      if (o.amountDuePaise > 0) ('Due', rupees(o.amountDuePaise)),
    ];

/// "IronDost-receipt-ID001046.pdf".
String receiptFileName(OrderDto o) => 'IronDost-receipt-${o.orderNumber}.pdf';

/// An A5 receipt for [order]: logo, order number, items, discount, travel charge, total, paid and due. English only, set
/// in the app's own Figtree (it has the ₹ sign; the PDF's built-in fonts do not). A long order continues on another page.
/// [compress] off leaves the PDF readable as text, for tests.
Future<Uint8List> buildReceiptPdf(OrderDto order, {AssetBundle? bundle, @visibleForTesting bool compress = true}) async {
  final assets = bundle ?? rootBundle;
  final regular = pw.Font.ttf(await assets.load('assets/fonts/Figtree-400.ttf'));
  final bold = pw.Font.ttf(await assets.load('assets/fonts/Figtree-700.ttf'));
  final logo = pw.MemoryImage((await assets.load('assets/brand/irondost-logo.png')).buffer.asUint8List());

  const muted = PdfColor.fromInt(0xFF5B6472);
  const line = PdfColor.fromInt(0xFFD9DEE5);
  const small = pw.TextStyle(fontSize: 9, color: muted);
  const body = pw.TextStyle(fontSize: 10.5);
  final strong = pw.TextStyle(fontSize: 10.5, font: bold);

  pw.Widget pair(String k, String v, {pw.TextStyle? style}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2.5),
        child: pw.Row(children: [pw.Expanded(child: pw.Text(k, style: style ?? body)), pw.Text(v, style: style ?? body)]),
      );

  final dates = [
    'Booked ${istDayLabel(order.createdAt)}',
    if (order.pickedUpAt != null) 'Picked up ${istDateTimeLabel(order.pickedUpAt!)}',
    if (order.deliveredAt != null) 'Delivered ${istDateTimeLabel(order.deliveredAt!)}',
  ];
  final address = order.deliveryAddress;

  final doc = pw.Document(compress: compress, title: 'IronDost receipt ${order.orderNumber}', author: 'IronDost', theme: pw.ThemeData.withFont(base: regular, bold: bold));
  doc.addPage(
    // MultiPage: a long order flows onto another page; a single Page silently clips what does not fit.
    pw.MultiPage(
      pageFormat: PdfPageFormat.a5,
      margin: const pw.EdgeInsets.all(28),
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      footer: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.SizedBox(height: 6),
          pw.Divider(color: line, height: 1),
          pw.SizedBox(height: 6),
          pw.Text('Thank you for choosing IronDost. Questions about this order? Quote ${order.orderNumber}.', style: small),
          pw.Text('irondost.in', style: small),
        ],
      ),
      build: (_) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.SizedBox(height: 30, child: pw.Image(logo)),
              pw.Spacer(),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('Receipt', style: pw.TextStyle(font: bold, fontSize: 16)),
                pw.Text(order.orderNumber, style: strong),
              ]),
            ],
          ),
          pw.SizedBox(height: 14),
          for (final d in dates) pw.Text(d, style: small),
          if (order.customer?.name case final name?) pw.Text(name, style: small),
          pw.Text(address.formatted, style: small),
          pw.SizedBox(height: 12),
          pw.Divider(color: line, height: 1),
          pw.SizedBox(height: 6),
          for (final item in order.items)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text(item.name, style: body),
                      pw.Text('${_qty(item.quantity)} × ${rupees(item.unitPricePaise)} ${unitRateLabel(item.unit)}', style: small),
                    ]),
                  ),
                  pw.Text(rupees(item.lineTotalPaise), style: body),
                ],
              ),
            ),
          pw.SizedBox(height: 6),
          pw.Divider(color: line, height: 1),
          pw.SizedBox(height: 6),
          for (final (k, v) in receiptTotals(order)) pair(k, v, style: k == 'Total' || k == 'Due' ? strong : null),
        ],
    ),
  );
  return doc.save();
}

String _qty(num q) => q == q.roundToDouble() ? '${q.toInt()}' : q.toStringAsFixed(1);

/// Hands a finished receipt to the phone's share sheet (which also offers Save to Files / Drive).
abstract class ReceiptSharer {
  Future<void> share(Uint8List pdf, String fileName, {Rect? origin});
}

class SystemReceiptSharer implements ReceiptSharer {
  const SystemReceiptSharer();

  @override
  Future<void> share(Uint8List pdf, String fileName, {Rect? origin}) => SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(pdf, mimeType: 'application/pdf', name: fileName)],
          fileNameOverrides: [fileName],
          subject: fileName.replaceAll('.pdf', '').replaceAll('-', ' '),
          sharePositionOrigin: origin,
        ),
      );
}

final receiptSharerProvider = Provider<ReceiptSharer>((_) => const SystemReceiptSharer());

/// Builds [order]'s receipt PDF and opens the share sheet. Says so when it could not.
Future<void> shareReceipt(BuildContext context, WidgetRef ref, OrderDto order) async {
  final messenger = ScaffoldMessenger.of(context);
  final box = context.findRenderObject() as RenderBox?;
  final origin = box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  try {
    final pdf = await buildReceiptPdf(order);
    await ref.read(receiptSharerProvider).share(pdf, receiptFileName(order), origin: origin);
  } catch (e) {
    debugPrint('receipt: not shared ($e)');
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text("Couldn't make the receipt. Please try again.")));
  }
}

/// "Share receipt": the order's receipt as a PDF, through the share sheet.
class ShareReceiptButton extends ConsumerStatefulWidget {
  const ShareReceiptButton({super.key, required this.order});

  final OrderDto order;

  @override
  ConsumerState<ShareReceiptButton> createState() => _ShareReceiptButtonState();
}

class _ShareReceiptButtonState extends ConsumerState<ShareReceiptButton> {
  bool _busy = false;

  Future<void> _share() async {
    setState(() => _busy = true);
    try {
      await shareReceipt(context, ref, widget.order);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IdButton.outline(
        label: 'Share receipt',
        icon: LucideIcons.share2,
        expand: true,
        loading: _busy,
        onPressed: _busy ? null : _share,
      );
}
