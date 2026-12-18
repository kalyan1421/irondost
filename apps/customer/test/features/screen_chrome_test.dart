import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/design/theme.dart';
import 'package:irondost_customer/features/account/legal_content.dart';
import 'package:irondost_customer/features/account/legal_screen.dart';
import 'package:irondost_customer/features/addresses/address_repository.dart';
import 'package:irondost_customer/features/addresses/addresses_screen.dart';
import 'package:irondost_customer/features/auth/login_controller.dart';
import 'package:irondost_customer/design/widgets/id_button.dart';
import 'package:irondost_customer/features/auth/otp_screen.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/basket/basket_screen.dart';
import 'package:irondost_customer/features/basket/quote.dart';

import '../helpers.dart';

/// A code already sent to a number, as the phone screen leaves it.
class _CodeSent extends LoginController {
  @override
  LoginState build() => const LoginState(phone: '9876543210');
}

void main() {
  testWidgets('the basket scrolls its last line fully clear of the Total bar', (
    tester,
  ) async {
    // A short phone, so the bill runs under the footer at rest.
    tester.view
      ..physicalSize = const Size(390 * 2, 700 * 2)
      ..devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      themed(
        const BasketScreen(),
        overrides: await basketOverrides(
          saved: {
            'basket.v1': '{"lines":{"shirt":10,"trousers":4,"saree":1},"promoCode":null}',
          },
        ),
      ),
    );
    await tester.pump(quoteDebounce + const Duration(milliseconds: 10));
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(find.byKey(const Key('basket-list')));
    // The list runs behind the floating total button, so it pads by the button's height as well.
    expect((list.padding! as EdgeInsets).bottom, greaterThan(IdSpace.s5 + 60));

    await tester.drag(
      find.byKey(const Key('basket-list')),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();
    final last = tester.getRect(
      find.text(
        'If our workshop finds a different number of pieces, you approve the new total first.',
      ),
    );
    final footerTop = tester
        .getTopLeft(
          find
              .ancestor(
                of: find.text('Total'),
                matching: find.byType(DecoratedBox),
              )
              .first,
        )
        .dy;
    expect(footerTop - last.bottom, greaterThanOrEqualTo(IdSpace.s5));
  });

  testWidgets(
    'Saved addresses uses the standard back button and falls back to Profile',
    (tester) async {
      final router = GoRouter(
        initialLocation: Routes.addresses,
        routes: [
          GoRoute(
            path: Routes.addresses,
            builder: (_, _) => const AddressesScreen(),
          ),
          GoRoute(
            path: Routes.account,
            builder: (_, _) => const Text('PROFILE'),
          ),
        ],
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [
            addressRepositoryProvider.overrideWithValue(
              FakeAddressRepository(const <AddressDto>[]),
            ),
            sessionProvider.overrideWith(SignedInSession.new),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      // Opened on its own (after saving an address), Back still leads somewhere.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('PROFILE'), findsOneWidget);
    },
  );

  testWidgets(
    'the code screen spaces "Change" from the number and has a back button',
    (tester) async {
      final router = GoRouter(
        initialLocation: Routes.loginCode,
        routes: [
          GoRoute(path: Routes.loginCode, builder: (_, _) => const OtpScreen()),
          GoRoute(path: Routes.login, builder: (_, _) => const Text('PHONE')),
        ],
      );
      await tester.pumpWidget(
        themedRouter(
          router,
          overrides: [loginProvider.overrideWith(_CodeSent.new)],
        ),
      );
      await tester.pump();

      final sent = find.textContaining('Sent by SMS to');
      final change = find.widgetWithText(TextButton, 'Change');
      expect(sent, findsOneWidget);
      final gap = tester.getTopLeft(change).dx - tester.getTopRight(sent).dx;
      expect(
        gap,
        greaterThanOrEqualTo(IdSpace.s1),
        reason: 'a word space between the full stop and "Change"',
      );

      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('PHONE'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Verify stays disabled until all six digits are typed', (tester) async {
    final router = GoRouter(
      initialLocation: Routes.loginCode,
      routes: [GoRoute(path: Routes.loginCode, builder: (_, _) => const OtpScreen())],
    );
    await tester.pumpWidget(themedRouter(router, overrides: [loginProvider.overrideWith(_CodeSent.new)]));
    await tester.pump();
    expect(tester.widget<IdButton>(find.widgetWithText(IdButton, 'Verify')).onPressed, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a header is see-through at rest and fills with the page plus a soft shadow once content scrolls under it',
    (tester) async {
      await tester.pumpWidget(themed(const LegalScreen(doc: LegalDoc.terms)));
      await tester.pumpAndSettle();
      Material bar() => tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppBar),
              matching: find.byType(Material),
            )
            .first,
      );
      final page = tester
          .widget<Scaffold>(find.byType(Scaffold))
          .backgroundColor!;

      expect(bar().elevation, 0);
      expect(
        bar().color!.a,
        0,
        reason: 'no band of another colour over the page',
      );

      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(bar().elevation, greaterThan(0));
      expect(bar().color, page);
    },
  );
}
