// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/placeholder/presentation/placeholder_screen.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// Pumps [PlaceholderScreen] inside the minimum composition needed to exercise
/// the wired surfaces: a [ProviderScope] (Riverpod), a [MaterialApp] carrying
/// the gen-l10n delegates + a fixed [locale], and the real [AppTheme]. This is
/// the widget-level proof that the screen renders the ARB-sourced string under
/// the wired theme — independent of the router / full app boot.
Future<void> pumpPlaceholderScreen(
  WidgetTester tester, {
  required Locale locale,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const PlaceholderScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('PlaceholderScreen', () {
    testWidgets('renders the ARB-sourced string under the wired theme (en)',
        (tester) async {
      await pumpPlaceholderScreen(tester, locale: const Locale('en'));

      // Resolve the expected string from the same gen-l10n surface the screen
      // reads, so this assertion keeps proving locale resolution now that S03
      // diverges the DE/EN values. The visible Text is `placeholderWelcome`;
      // `appTitle` remains the Semantics (a11y) label.
      final context = tester.element(find.byType(PlaceholderScreen));
      final expected = AppLocalizations.of(context).placeholderWelcome;

      expect(find.text(expected), findsOneWidget);

      // The screen builds under the wired ThemeData (no fallback theme).
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.theme, AppTheme.light);
      expect(materialApp.darkTheme, AppTheme.dark);
    });

    testWidgets('renders the ARB-sourced string under the wired theme (de)',
        (tester) async {
      await pumpPlaceholderScreen(tester, locale: const Locale('de'));

      final context = tester.element(find.byType(PlaceholderScreen));
      final l10n = AppLocalizations.of(context);

      // Proves the German delegate resolved (not the en fallback).
      expect(Localizations.localeOf(context), const Locale('de'));
      expect(find.text(l10n.placeholderWelcome), findsOneWidget);
    });

    testWidgets('foundation strings switch between EN and DE', (tester) async {
      // Read the foundation (visible) string the screen renders in EN.
      await pumpPlaceholderScreen(tester, locale: const Locale('en'));
      final en = AppLocalizations.of(
        tester.element(find.byType(PlaceholderScreen)),
      ).placeholderWelcome;

      // Re-pump in DE and read the same surface.
      await pumpPlaceholderScreen(tester, locale: const Locale('de'));
      final de = AppLocalizations.of(
        tester.element(find.byType(PlaceholderScreen)),
      ).placeholderWelcome;

      // Inequality proves real translation (the DE delegate resolved a
      // distinct value, not the EN template fallback). Asserting inequality
      // -- rather than re-encoding the literal translations here -- keeps the
      // proof robust to copy changes while still proving DE and EN genuinely
      // diverge.
      expect(en, isNot(equals(de)));

      // The divergent DE string is actually rendered after the switch.
      expect(find.text(de), findsOneWidget);
    });
  });
}
