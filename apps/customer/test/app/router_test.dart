import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:irondost_customer/app/router.dart';
import 'package:irondost_customer/app/routes.dart';
import 'package:irondost_customer/data/api_client.dart';
import 'package:irondost_customer/features/addresses/addresses_controller.dart';
import 'package:irondost_customer/features/auth/session.dart';
import 'package:irondost_customer/features/startup/startup.dart';

import '../helpers.dart';

/// Addresses without the API.
class _NoAddresses extends AddressesController {
  @override
  Future<List<AddressDto>> build() async => const [];
}

/// Every path a [route] list declares, with its parent paths joined.
Iterable<String> _paths(List<RouteBase> routes, [String parent = '']) sync* {
  for (final r in routes) {
    var here = parent;
    if (r is GoRoute) {
      here = r.path.startsWith('/') ? r.path : '$parent/${r.path}';
      yield here;
    }
    yield* _paths(r.routes, here);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Saved addresses opens full screen above the tabs, like the other Profile pages', () {
    final container = ProviderContainer(
      overrides: [
        startupProvider.overrideWith((_) => Completer<Startup>().future),
        sessionProvider.overrideWith(SignedInSession.new),
        addressesProvider.overrideWith(_NoAddresses.new),
      ],
    );
    addTearDown(container.dispose);
    final routes = container.read(routerProvider).configuration.routes;

    final topLevel = [
      for (final r in routes)
        if (r is GoRoute) r.path,
    ];
    expect(topLevel, contains(Routes.addresses));
    expect(topLevel, contains(Routes.editProfile));

    expect(topLevel, contains(Routes.checkout), reason: 'checkout opens full screen over the tabs');
    final oldSchedule = routes.whereType<GoRoute>().singleWhere((r) => r.path == Routes.schedule);
    expect(oldSchedule.builder, isNull, reason: 'the old time-picker path has no screen: it only redirects');
    expect(oldSchedule.redirect, isNotNull);

    final shell = routes.whereType<StatefulShellRoute>().single;
    final inTabs = _paths(shell.routes).toList();
    expect(
      inTabs,
      isNot(contains(Routes.addresses)),
      reason: 'inside the tab branch it would show the tab bar',
    );
    expect(inTabs, contains(Routes.account));
  });
}
