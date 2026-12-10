@Tags(<String>['golden'])
library;

import 'package:alchemist/alchemist.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_admin/app/router.dart';
import 'package:irondost_admin/app/screens/admin_screens.dart';

import 'golden_helpers.dart';

void main() {
  GoldenTestScenario scenario() => goldenRouterScenario(
    name: 'light',
    size: moreFullPhoneSize,
    router: singleRouteGoldenRouter(
      AdminRoutes.more,
      () => const MoreScreen(),
    ),
    overrides: goldenAdminOverrides(),
  );

  goldenTest(
    'More tab (every section)',
    fileName: 'more',
    pumpBeforeTest: pumpGoldenScreen,
    builder: () => GoldenTestGroup(
      columns: 1,
      children: <GoldenTestScenario>[scenario()],
    ),
  );
}
