import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/design/widgets/id_notice.dart';
import 'package:irondost_customer/design/widgets/surfaces.dart';
import 'package:irondost_customer/l10n/l10n.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/addresses/addresses_screen.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/orders/order_detail_screen.dart';
import 'package:irondost_customer/features/orders/order_repository.dart';
import 'package:irondost_customer/features/schedule/schedule_screen.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// The smallest phones we support (320 × 568 dp) with text at 200%, in English and Telugu: nothing may overflow.
void main() {
  const config = PublicConfigDto(
    appName: 'IronDost',
    supportPhone: '+917993434932',
    supportEmail: null,
    minOrderPaise: 0,
    deliveryFeePaise: 0,
    freeDeliveryAbovePaise: null,
    minTurnaroundHours: 20,
    maxAdvanceDays: 30,
    expressEnabled: false,
    expressTurnaroundHours: 24,
    expressSurchargePercent: 50,
    expressMinFeePaise: 3000,
    slots: [],
  );
  final startup = startupProvider.overrideWith((ref) async => const Startup(config: config, installedVersion: '2.3.0'));

  final screens = <String, Widget Function()>{
    'Schedule: nothing open': () => const Scaffold(body: ScheduleNothingOpen()),
    'Schedule: load failed': () => Scaffold(body: ScheduleLoadFailure(offline: true, onRetry: () {})),
    'Order detail: load failed': () => const OrderDetailScreen(orderId: 'o-1'),
    'Addresses: load failed': () => const AddressesScreen(),
    'Notice with a retry action': () => Scaffold(
          body: Builder(
            builder: (context) => Padding(
              padding: const EdgeInsets.all(IdSpace.s4),
              child: IdCard(
                child: IdNotice(
                  icon: LucideIcons.circleAlert,
                  iconColor: context.colors.danger,
                  text: context.l10n.basketScreenQuoteFailed,
                  actionLabel: context.l10n.commonTryAgain,
                  onAction: () {},
                ),
              ),
            ),
          ),
        ),
  };

  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final locale in const [english, telugu]) {
      testWidgets('$name fits a 320 dp phone at 200% text (${locale.languageCode})', (tester) async {
        tester.view
          ..physicalSize = const Size(320 * 2, 568 * 2)
          ..devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final orders = FakeOrderRepository()..getFailure = const ApiFailure(ApiFailureKind.offline);
        final addresses = FakeAddressRepository()..listFailure = const ApiFailure(ApiFailureKind.offline);
        await tester.pumpWidget(themed(build(), overrides: [
          startup,
          orderRepositoryProvider.overrideWithValue(orders),
          addressRepositoryProvider.overrideWithValue(addresses),
          signedInUserIdProvider.overrideWithValue('u1'),
        ], textScale: 2, locale: locale));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
