// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/features/placeholder/presentation/placeholder_screen.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// Boots the FULL assembled app — `ProviderScope` + [ZackApp] + go_router +
/// theme + gen-l10n — and asserts it pumps to the placeholder screen without
/// throwing, in BOTH `en` and `de` (acceptance #4: integration-complete, both
/// locales). This is the runtime proof that the composition root works; it
/// gates CI.
///
/// It runs on the Flutter **test VM** with no emulator (MEM006), so it lives
/// under `test/` and is discovered by `fvm flutter test`. It deliberately does
/// NOT use `package:integration_test` / `IntegrationTestWidgetsFlutterBinding`,
/// which would force a Gradle/adb on-device build — on-device automation is
/// explicitly deferred past M001. The full-app boot assertions below are the
/// same integration contract, exercised on the host VM.
Future<void> bootAppInLocale(WidgetTester tester, Locale locale) async {
  // Drive the device locale the app resolves against. MaterialApp.router
  // resolves against the ordered `locales` list, so set both the single and
  // the list test values and clear them on teardown.
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = <Locale>[locale];
  addTearDown(() {
    tester.platformDispatcher
      ..clearLocaleTestValue()
      ..clearLocalesTestValue();
  });

  await tester.pumpWidget(const ProviderScope(child: ZackApp()));
  await tester.pumpAndSettle();

  // The composition root pumped to the single placeholder screen.
  expect(find.byType(PlaceholderScreen), findsOneWidget);

  // The screen rendered the ARB string resolved for this exact locale, proving
  // the gen-l10n delegates resolved end-to-end inside the assembled app.
  final context = tester.element(find.byType(PlaceholderScreen));
  expect(Localizations.localeOf(context), locale);
  expect(find.text(AppLocalizations.of(context).appTitle), findsOneWidget);
}

void main() {
  group('App boot (full composition root)', () {
    testWidgets('boots to the placeholder screen without throwing (en)',
        (tester) async {
      await bootAppInLocale(tester, const Locale('en'));
    });

    testWidgets('boots to the placeholder screen without throwing (de)',
        (tester) async {
      await bootAppInLocale(tester, const Locale('de'));
    });
  });
}
