import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/core/order_text.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/orders/order_bill_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/orders/receipt_pdf.dart';

import '../helpers.dart';

class FakeSharer implements ReceiptSharer {
  final shared = <(Uint8List, String)>[];

  @override
  Future<void> share(Uint8List pdf, String fileName, {Rect? origin}) async => shared.add((pdf, fileName));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final paid = testOrder(
    status: OrderStatus.delivered,
    method: PaymentMethod.online,
    paymentStatus: PaymentStatus.paid,
    totalPaise: 27300,
    paidPaise: 27300,
    deliveryFeePaise: 2500,
    pieces: 17,
    pickedUpAt: DateTime.utc(2026, 10, 3, 14),
    deliveredAt: DateTime.utc(2026, 10, 4, 13),
  );

  test('the totals are the order\'s own figures', () {
    expect(receiptTotals(paid), [
      ('Items', '₹248'),
      ('Travel charge', '₹25'),
      ('Total', '₹273'),
      (paidHow(paid), '₹273'),
    ]);
    final due = testOrder(totalPaise: 24800, paidPaise: 10000);
    expect(receiptTotals(due).last, ('Due', '₹148'));
  });

  test('builds a one-page A5 PDF', () async {
    final bytes = await buildReceiptPdf(paid);
    expect(bytes, isNotEmpty);
    expect(ascii.decode(bytes.sublist(0, 5)), '%PDF-');
    expect(receiptFileName(paid), 'IronDost-receipt-ID001046.pdf');
  });

  test('a long order continues on a second page, totals and all', () async {
    // 20 lines: more than one A5 page holds.
    final json = jsonDecode(jsonEncode(paid.toJson())) as Map<String, Object?>;
    json['items'] = [
      for (var i = 1; i <= 20; i++)
        {'id': 'i$i', 'catalogItemId': 'item-$i', 'name': 'Item number $i', 'unit': 'PIECE', 'unitPricePaise': 1500, 'quantity': 1, 'lineTotalPaise': 1500},
    ];
    final long = OrderDto.fromJson(json);
    final pdf = latin1.decode(await buildReceiptPdf(long, compress: false));

    expect(RegExp(r'/Type\s*/Page(?![s\w])').allMatches(pdf).length, greaterThanOrEqualTo(2));
    final text = pdfStrings(pdf);
    expect(text, contains('Total'));
    expect(text, contains('number'));
    expect(text, contains('irondost.in'));
  });

  testWidgets('Share receipt on the bill hands the PDF to the share sheet', (tester) async {
    tester.view
      ..physicalSize = const Size(390 * 3, 1600 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final sharer = FakeSharer();
    final repo = FakeOrderRepository()..orders[paid.id] = paid;
    final router = testRouter({Routes.orderBill: () => OrderBillScreen(orderId: paid.id, initial: paid)}, initial: Routes.bill(paid.id));
    await tester.pumpWidget(themedRouter(router, overrides: [
      orderRepositoryProvider.overrideWithValue(repo),
      receiptSharerProvider.overrideWithValue(sharer),
    ]));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Share receipt'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Share receipt'));
      for (var i = 0; i < 50 && sharer.shared.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    });
    await tester.pumpAndSettle();
    expect(sharer.shared, hasLength(1));
    expect(sharer.shared.single.$2, 'IronDost-receipt-ID001046.pdf');
    expect(ascii.decode(sharer.shared.single.$1.sublist(0, 5)), '%PDF-');
  });
}

/// The words an uncompressed PDF from the `pdf` package draws. Its TrueType text is written word by word as `[<hex>]TJ` CIDs, mapped back
/// to characters by each font's ToUnicode table; a CID string is kept when one font's table decodes all of it.
Set<String> pdfStrings(String pdf) {
  final tables = [
    for (final block in RegExp(r'beginbfchar\n([\s\S]*?)endbfchar').allMatches(pdf))
      {
        for (final m in RegExp(r'<([0-9A-F]{4})> <([0-9A-F]{4})>').allMatches(block.group(1)!))
          int.parse(m.group(1)!, radix: 16): int.parse(m.group(2)!, radix: 16),
      },
  ];
  final out = <String>{};
  for (final m in RegExp(r'\[<([0-9a-f]+)>\]\s*TJ').allMatches(pdf)) {
    final hex = m.group(1)!;
    final cids = [for (var i = 0; i + 4 <= hex.length; i += 4) int.parse(hex.substring(i, i + 4), radix: 16)];
    for (final t in tables) {
      if (cids.every(t.containsKey)) out.add(String.fromCharCodes(cids.map((c) => t[c]!)));
    }
  }
  return out;
}
