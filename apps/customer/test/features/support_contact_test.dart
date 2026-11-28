import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/core/phone.dart';
import 'package:irondost_customer/features/account/help_screen.dart';
import 'package:irondost_customer/features/startup/startup.dart';
import 'package:irondost_customer/features/support/support.dart';

import '../helpers.dart';

void main() {
  test('the fallback support contact is the owner\'s number and email', () {
    expect(Support.fallbackPhone, '+917993434932');
    expect(IndianPhone.display(Support.fallbackPhone), '+91 79934 34932');
    expect(Support.fallbackEmail, 'irondost5@gmail.com');
  });

  testWidgets('before the app config arrives, Help shows the fallback number and email', (tester) async {
    final never = Completer<Startup>();
    await tester.pumpWidget(themed(const HelpScreen(), overrides: [startupProvider.overrideWith((ref) => never.future)]));
    await tester.pump();
    expect(find.text('+91 79934 34932'), findsOneWidget);
    expect(find.text('irondost5@gmail.com'), findsOneWidget);
  });
}
