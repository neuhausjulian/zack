// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/settings/presentation/language_override_controller.dart';
import 'package:zack/features/settings/presentation/settings_screen.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/data/language_override_store_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/storage/data/fake_entry_reader.dart';
import 'features/storage/data/fake_language_override_store.dart';

/// Composition-root proof for the in-app language override (M006/S03's
/// integration-closing task T04): the override only becomes real when
/// `MaterialApp.router` consumes it, so the live-flip + persistence proof must
/// run through the GENUINE go_router boot, not an isolated `SettingsScreen`
/// mount (MEM074). Mirrors `settings_boot_test.dart`'s [bootApp] helper but
/// also injects a [FakeLanguageOverrideStore] for the override store provider
/// so the persisted override is VM-seedable with no plugin touched.
///
/// Three proofs:
///   - LIVE FLIP: boot following an `en` system; toggle the override to `de`
///     in-session and assert the strings flip with no restart, then back to en.
///   - PERSISTENCE: boot following an `en` system but with a fake pre-seeded to
///     `de`; assert the cold-boot app already renders de WITHOUT any toggle.
///   - DEFAULT FOLLOW-SYSTEM: with no override the app tracks the system locale
///     (de stays de, en stays en) -- the `locale: null` path is preserved.
///
/// Runs on the Flutter test VM with the standard `flutter_test` binding
/// (MEM006/MEM009), forcing BOTH the single and the list locale test values and
/// clearing them on teardown (MEM010).

/// Boots the assembled app following [locale] for a completed install, with the
/// language override store backed by [overrideStore] (seed it to prove a
/// persisted override drives a cold boot), settles, and returns the boot
/// [ProviderContainer] so the caller can drive the Notifier and the router.
Future<ProviderContainer> bootApp(
  WidgetTester tester,
  Locale locale, {
  required FakeLanguageOverrideStore overrideStore,
}) async {
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = <Locale>[locale];
  addTearDown(() {
    tester.platformDispatcher
      ..clearLocaleTestValue()
      ..clearLocalesTestValue();
  });

  final fake = FakeCameraPlatform();
  addTearDown(() => fake.tempDir.deleteSync(recursive: true));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(fake),
        entryReaderProvider.overrideWithValue(
          FakeEntryReader(const <String, Map<String, dynamic>>{}),
        ),
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: true)),
        languageOverrideStoreProvider.overrideWithValue(overrideStore),
      ],
      child: const ZackApp(),
    ),
  );
  // Settle once: this also lets the Notifier's unawaited _load resolve, so a
  // seeded override is already applied by the time control returns.
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(ZackApp)));
}

void main() {
  group('Language override boot (full composition root)', () {
    testWidgets('LIVE FLIP: override flips strings en->de->en with no restart',
        (tester) async {
      // Boot following an English system with no persisted override.
      final container = await bootApp(
        tester,
        const Locale('en'),
        overrideStore: FakeLanguageOverrideStore(),
      );

      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      // Baseline: the assembled route renders English (follow-system).
      final enContext = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(enContext), const Locale('en'));
      expect(
        AppLocalizations.of(enContext).settingsScreenTitle,
        'Settings',
      );

      // Force DE live through the genuine Notifier the assembled app watches.
      await container.read(languageOverrideProvider.notifier).set(
            const Locale('de'),
          );
      await tester.pumpAndSettle();

      // The strings flipped to German with NO restart -- the live-flip proof.
      final deContext = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(deContext), const Locale('de'));
      expect(
        AppLocalizations.of(deContext).settingsScreenTitle,
        'Einstellungen', // real DE divergence (MEM017), not the EN fallback
      );

      // And it flips back to English when the override returns to en.
      await container.read(languageOverrideProvider.notifier).set(
            const Locale('en'),
          );
      await tester.pumpAndSettle();

      final backContext = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(backContext), const Locale('en'));
      expect(
        AppLocalizations.of(backContext).settingsScreenTitle,
        'Settings',
      );
    });

    testWidgets('PERSISTENCE: a seeded de override drives a cold en boot',
        (tester) async {
      // System is English, but a persisted `de` override was stored last run.
      final container = await bootApp(
        tester,
        const Locale('en'),
        overrideStore: FakeLanguageOverrideStore(
          seededLocale: const Locale('de'),
        ),
      );

      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      // WITHOUT any in-session toggle, the assembled app already renders de:
      // the Notifier's _load read the seeded override and MaterialApp.router
      // forced the locale on the cold boot.
      final context = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(context), const Locale('de'));
      expect(
        AppLocalizations.of(context).settingsScreenTitle,
        'Einstellungen',
      );
    });

    testWidgets('DEFAULT FOLLOW-SYSTEM: no override tracks the system locale',
        (tester) async {
      // System de, no override -> de (the locale: null follow-system path).
      final deContainer = await bootApp(
        tester,
        const Locale('de'),
        overrideStore: FakeLanguageOverrideStore(),
      );
      deContainer.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      final deContext = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(deContext), const Locale('de'));
      expect(
        AppLocalizations.of(deContext).settingsScreenTitle,
        'Einstellungen',
      );
    });

    testWidgets('DEFAULT FOLLOW-SYSTEM: an en system with no override stays en',
        (tester) async {
      final enContainer = await bootApp(
        tester,
        const Locale('en'),
        overrideStore: FakeLanguageOverrideStore(),
      );
      enContainer.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      final enContext = tester.element(find.byType(SettingsScreen));
      expect(Localizations.localeOf(enContext), const Locale('en'));
      expect(
        AppLocalizations.of(enContext).settingsScreenTitle,
        'Settings',
      );
    });
  });
}
