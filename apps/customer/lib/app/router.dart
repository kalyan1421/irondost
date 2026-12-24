import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/crash_log.dart';
import '../data/api_client.dart';
import '../features/issues/issue_screens.dart';
import '../features/account/account_screen.dart';
import '../features/account/edit_profile_screen.dart';
import '../features/account/help_screen.dart';
import '../features/account/language_screen.dart';
import '../features/account/legal_content.dart';
import '../features/account/legal_screen.dart';
import '../features/addresses/address_args.dart';
import '../features/addresses/address_form_screen.dart';
import '../features/addresses/addresses_controller.dart';
import '../features/addresses/addresses_screen.dart';
import '../features/addresses/map_pin_screen.dart';
import '../features/addresses/place_search_screen.dart';
import '../features/auth/add_phone_screen.dart';
import '../features/auth/name_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/phone_asked.dart';
import '../features/auth/phone_screen.dart';
import '../features/catalogue/review_basket.dart' show fromBasketSignIn;
import '../features/auth/session.dart';
import '../features/auth/welcome_screen.dart';
import '../features/basket/basket_screen.dart';
import '../features/catalogue/catalogue_screen.dart';
import '../features/catalogue/search_screen.dart';
import '../features/checkout/checkout_screen.dart';
import '../features/orders/order_bill_screen.dart';
import '../features/orders/order_confirmed_screen.dart';
import '../features/push/notification_permission_screen.dart';
import '../features/push/push_handler.dart' show PushMoment;
import '../features/orders/order_detail_screen.dart';
import '../features/payment/payment_receipt_screen.dart';
import '../features/payment/payment_screen.dart';
import '../features/referral/invite_screen.dart';
import '../features/home/home_screen.dart';
import '../features/notifications/notification_settings_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/offers/offers_screen.dart';
import '../features/orders/orders_screen.dart';
import '../features/orders/reschedule_order.dart';
import '../features/shell/app_shell.dart';
import '../features/startup/startup.dart';
import '../features/system/system_screens.dart';
import 'links.dart';
import 'redirect.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Re-runs the redirect whenever startup or session state changes.
  final refresh = ValueNotifier(0);
  ref
    ..listen(startupProvider, (_, _) => refresh.value++)
    ..listen(sessionProvider, (previous, next) {
      if (previous == null || sessionRouteKey(previous) != sessionRouteKey(next)) refresh.value++;
    })
    ..listen(addressesProvider, (previous, next) {
      if (previous == null || addressesRouteKey(previous) != addressesRouteKey(next)) refresh.value++;
    })
    ..listen(phoneAskedProvider, (_, _) => refresh.value++)
    ..onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: Routes.launch,
    observers: [CrashLogObserver()],
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(
      startup: ref.read(startupProvider),
      session: ref.read(sessionProvider),
      addresses: ref.read(addressesProvider),
      phoneAsked: ref.read(phoneAskedProvider),
      location: state.matchedLocation,
    ),
    routes: [
      GoRoute(path: Routes.launch, builder: (_, _) => const LaunchScreen()),
      GoRoute(path: Routes.unavailable, builder: (_, _) => const UnavailableScreen()),
      GoRoute(path: Routes.update, builder: (_, _) => const UpdateScreen()),
      GoRoute(path: Routes.paused, builder: (_, _) => const PausedScreen()),
      GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: Routes.login,
        builder: (_, state) => PhoneScreen(fromBasket: state.extra == fromBasketSignIn),
        routes: [GoRoute(path: 'code', builder: (_, _) => const OtpScreen())],
      ),
      GoRoute(path: Routes.addPhone, builder: (_, _) => const AddPhoneScreen()),
      GoRoute(path: Routes.setupName, builder: (_, _) => const NameScreen()),
      GoRoute(path: Routes.setupPhone, builder: (_, _) => const AddPhoneScreen(setup: true)),
      GoRoute(path: Routes.addressSearch, builder: (_, _) => const PlaceSearchScreen()),
      GoRoute(path: Routes.addressPin, builder: (_, state) => MapPinScreen(args: (state.extra as PinArgs?) ?? const PinArgs())),
      GoRoute(path: Routes.addressDetails, builder: (_, state) => AddressFormScreen(args: state.extra! as FormArgs)),
      GoRoute(
        path: Routes.book,
        builder: (_, state) => CatalogueScreen(service: state.uri.queryParameters['service']),
        routes: [GoRoute(path: 'search', builder: (_, _) => const SearchScreen())],
      ),
      GoRoute(path: Routes.offers, builder: (_, _) => const OffersScreen()),
      // Website paths (irondost.in/get, /o/<orderId>, /r/<code>…) and campaign links in the app's own words. Each keeps
      // what it carried (source, campaign, referral code) and goes to the screen it means.
      for (final path in Routes.linkRoutes)
        GoRoute(
          path: path,
          redirect: (_, state) {
            final link = appLinkFor(state.uri);
            if (link == null) return Routes.home;
            ref.read(linkOpenerProvider).capture(link);
            return link.route;
          },
        ),
      // Paying opens over the tabs, full screen, from the Basket tab (which holds the address and the times).
      GoRoute(path: Routes.checkout, builder: (_, _) => const CheckoutScreen()),
      // The old time-picker page: old links land on the basket, where the times are now.
      GoRoute(path: Routes.schedule, redirect: (_, _) => Routes.basket),
      GoRoute(
        path: Routes.orderConfirmed,
        builder: (_, state) => OrderConfirmedScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?),
      ),
      GoRoute(path: Routes.editProfile, builder: (_, _) => const EditProfileScreen()),
      GoRoute(path: Routes.addresses, builder: (_, _) => const AddressesScreen()),
      GoRoute(path: Routes.help, builder: (_, _) => const HelpScreen()),
      GoRoute(path: Routes.issues, builder: (_, state) => IssuesScreen(orderId: state.uri.queryParameters['orderId'])),
      GoRoute(path: Routes.issueDetail, builder: (_, state) => IssueDetailScreen(id: state.pathParameters['issueId']!)),
      GoRoute(
        path: Routes.reportProblem,
        builder: (_, state) => ReportProblemScreen(
          orderId: state.pathParameters['id']!,
          initialCategory: state.uri.queryParameters['category'],
          initialText: state.uri.queryParameters['text'],
        ),
      ),
      GoRoute(
        path: Routes.legalDoc,
        redirect: (_, state) => LegalDoc.fromSlug(state.pathParameters['doc']) == null ? Routes.help : null,
        builder: (_, state) => LegalScreen(doc: LegalDoc.fromSlug(state.pathParameters['doc'])!),
      ),
      GoRoute(path: Routes.notificationPermission, builder: (_, state) => NotificationPermissionScreen(moment: state.extra as PushMoment? ?? PushMoment.booking)),
      GoRoute(path: Routes.notifications, builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: Routes.notificationSettings, builder: (_, _) => const NotificationSettingsScreen()),
      GoRoute(path: Routes.invite, builder: (_, _) => const InviteScreen()),
      GoRoute(path: Routes.language, builder: (_, _) => const LanguageScreen()),
      GoRoute(
        path: Routes.orderDetail,
        builder: (_, state) => OrderDetailScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?),
      ),
      GoRoute(
        path: Routes.orderReschedule,
        builder: (_, state) => RescheduleScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?),
      ),
      GoRoute(
        path: Routes.orderBill,
        builder: (_, state) => OrderBillScreen(orderId: state.pathParameters['id']!, initial: state.extra as OrderDto?),
      ),
      GoRoute(
        path: Routes.orderPay,
        builder: (_, state) => PaymentScreen(
          orderId: state.pathParameters['id']!,
          initial: state.extra as OrderDto?,
          due: state.uri.queryParameters['due'] == '1',
          resume: state.uri.queryParameters['resume'] == '1',
        ),
      ),
      GoRoute(
        path: Routes.orderPaid,
        builder: (_, state) => PaymentReceiptScreen(orderId: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.orders, builder: (_, _) => const OrdersScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: Routes.basket, builder: (_, _) => const BasketScreen())]),
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.account, builder: (_, _) => const AccountScreen()),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
