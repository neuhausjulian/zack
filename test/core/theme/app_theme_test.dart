// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_primitives.dart';
import 'package:zack/core/theme/app_theme.dart';

/// Pumps a minimal widget tree under [theme] and returns the [ZackColors]
/// extension resolved from a [BuildContext] built beneath that theme.
///
/// This proves brightness wiring end-to-end: the extension is read the same way
/// app widgets read it (`Theme.of(context).extension<ZackColors>()`), so a
/// regression that registers the light [ZackColors] under the dark theme fails
/// the `missed`-resolution assertions loudly instead of passing silently.
Future<ZackColors> resolveZackColors(
  WidgetTester tester,
  ThemeData theme,
) async {
  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox();
        },
      ),
    ),
  );
  final extension = Theme.of(captured).extension<ZackColors>();
  expect(
    extension,
    isNotNull,
    reason: 'AppTheme must register the ZackColors extension per brightness',
  );
  return extension!;
}

void main() {
  group('AppTheme ZackColors resolution', () {
    testWidgets('dark theme resolves dark missed token', (tester) async {
      final zackColors = await resolveZackColors(tester, AppTheme.dark);

      // `missed` is the discriminator: it is the only ZackColors role whose
      // light/dark values differ (light #B9B3A4 vs dark #4A4F3F). The dark
      // theme MUST resolve the dark value, not the light one.
      expect(zackColors.missed, AppPrimitives.missedDark);
      expect(zackColors.missed, isNot(AppPrimitives.missedLight));
    });

    testWidgets('light theme resolves light missed token', (tester) async {
      final zackColors = await resolveZackColors(tester, AppTheme.light);

      expect(zackColors.missed, AppPrimitives.missedLight);
      expect(zackColors.missed, isNot(AppPrimitives.missedDark));
    });

    testWidgets('celebrate and onAccent are brightness-stable', (tester) async {
      // Locks the discriminator rationale: these roles match across the design
      // table, so `missed` is the sole signal that proves brightness wiring.
      final light = await resolveZackColors(tester, AppTheme.light);
      final dark = await resolveZackColors(tester, AppTheme.dark);

      expect(light.celebrate, dark.celebrate);
      expect(light.celebrate, AppPrimitives.sun);
      expect(light.onAccent, dark.onAccent);
      expect(light.onAccent, AppPrimitives.greenDeep);
    });

    test('light and dark color schemes differ', () {
      // Sanity that the brightness wiring produces distinct Material schemes,
      // not two copies of the same brightness.
      expect(AppTheme.light.brightness, Brightness.light);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(
        AppTheme.light.colorScheme.surface,
        isNot(AppTheme.dark.colorScheme.surface),
      );
    });
  });
}
