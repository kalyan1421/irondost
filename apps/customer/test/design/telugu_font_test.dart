import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:irondost_customer/design/theme.dart';

void main() {
  test('every IdTextStyles style in light and dark falls back to Figtree before Noto Sans Telugu', () {
    for (final (mode, colors) in const [('light', IdColors.light), ('dark', IdColors.dark)]) {
      final t = IdTextStyles.of(colors, plainFont);
      final styles = <String, TextStyle>{
        'display': t.display,
        'headline': t.headline,
        'titleLg': t.titleLg,
        'title': t.title,
        'bodyLg': t.bodyLg,
        'body': t.body,
        'label': t.label,
        'labelSm': t.labelSm,
        'caption': t.caption,
        'orderId': t.orderId,
        'pageTitle': t.pageTitle,
        'orderIdLg': t.orderIdLg,
      };
      for (final e in styles.entries) {
        final fallback = e.value.fontFamilyFallback;
        expect(fallback, isNotNull, reason: '$mode ${e.key}');
        if (fallback == null) continue;
        expect(fallback, contains('Figtree'), reason: '$mode ${e.key}');
        expect(fallback, contains(teluguFontFamily), reason: '$mode ${e.key}');
        expect(
          fallback.indexOf('Figtree'),
          lessThan(fallback.indexOf(teluguFontFamily)),
          reason: '$mode ${e.key}',
        );
      }
    }
  });

  test('buildTheme textTheme styles that set an app fontFamily fall back to Noto Sans Telugu', () {
    const appFamilies = {IdFont.display, IdFont.body, IdFont.mono};
    final textTheme = buildTheme(Brightness.light, font: plainFont).textTheme;
    final slots = <String, TextStyle?>{
      'displayLarge': textTheme.displayLarge,
      'displayMedium': textTheme.displayMedium,
      'displaySmall': textTheme.displaySmall,
      'headlineLarge': textTheme.headlineLarge,
      'headlineMedium': textTheme.headlineMedium,
      'headlineSmall': textTheme.headlineSmall,
      'titleLarge': textTheme.titleLarge,
      'titleMedium': textTheme.titleMedium,
      'titleSmall': textTheme.titleSmall,
      'bodyLarge': textTheme.bodyLarge,
      'bodyMedium': textTheme.bodyMedium,
      'bodySmall': textTheme.bodySmall,
      'labelLarge': textTheme.labelLarge,
      'labelMedium': textTheme.labelMedium,
      'labelSmall': textTheme.labelSmall,
    };
    // Unset display* slots inherit Material's platform default ('Roboto' / 'CupertinoSystemDisplay'), not an app font.
    final configured = <(String, TextStyle)>[];
    for (final e in slots.entries) {
      final style = e.value;
      final family = style?.fontFamily;
      if (style != null && family != null && appFamilies.contains(family)) {
        configured.add((e.key, style));
      }
    }
    expect(configured, hasLength(12));
    for (final (name, style) in configured) {
      expect(style.fontFamilyFallback, contains(teluguFontFamily), reason: name);
    }
  });

  test('pubspec.yaml registers Noto Sans Telugu and all three font files exist above 100 KB', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: $teluguFontFamily'));

    const assets = [
      'assets/fonts/NotoSansTelugu-Regular.ttf',
      'assets/fonts/NotoSansTelugu-Medium.ttf',
      'assets/fonts/NotoSansTelugu-SemiBold.ttf',
    ];
    for (final path in assets) {
      expect(pubspec, contains('asset: $path'), reason: path);
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: '$path should exist on disk');
      expect(file.lengthSync(), greaterThan(100 * 1024), reason: '$path should be larger than 100 KB');
    }
  });
}
