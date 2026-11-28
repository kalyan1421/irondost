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
