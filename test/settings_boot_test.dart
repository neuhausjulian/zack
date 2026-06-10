// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/onboarding/presentation/onboarding_screen.dart';
import 'package:zack/features/settings/presentation/settings_screen.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/storage/data/fake_entry_reader.dart';

/// Boot-reachability proof for the M006 Settings surface (slice S01's First
/// Proof): a `/settings` route can pass an isolated widget test yet be
/// unreachable from a cold start (MEM031/MEM029). This boots the FULL assembled
/// app (`ProviderScope` + [ZackApp] + the real go_router) and drives navigation
/// through the genuine composition-root router -- never rendering
/// [SettingsScreen] in isolation -- to prove the route is reachable both
/// programmatically and via the calendar home app-bar affordance, in BOTH `en`
/// and `de`, and that a fresh install's first-run gate still redirects
/// `/settings` away to onboarding (MEM065).
///
/// Runs on the Flutter **test VM** with the standard `flutter_test` binding
/// (MEM006/MEM009), NOT `package:integration_test`: that would switch to
/// on-device mode and be silently skipped by `fvm flutter test`. Mirrors
/// `calendar_boot_test.dart`, reusing its [bootApp] helper verbatim.

/// Boots the assembled app in [locale] (forcing the device locale the router
/// resolves against) for a [completed] install, settles, and returns the boot
/// [ProviderContainer] so the caller can drive navigation through the real
/// router (the same instance the assembled app watches).
///
/// Mirrors the locale-forcing of the other boot tests: `MaterialApp.router`
/// resolves against the ordered `locales` list, so set BOTH the single and the
/// list test values and clear them on teardown (MEM010).
Future<ProviderContainer> bootApp(
  WidgetTester tester,
  Locale locale, {
  required bool completed,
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
        // Empty fake → a neutral month grid resolves with no SAF/hardware.
        entryReaderProvider.overrideWithValue(
          FakeEntryReader(const <String, Map<String, dynamic>>{}),
        ),
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: completed)),
      ],
      child: const ZackApp(),
    ),
  );
  await tester.pumpAndSettle();

  return ProviderScope.containerOf(tester.element(find.byType(ZackApp)));
}

void main() {
  group('Settings boot (full composition root)', () {
    testWidgets('/settings is reachable via the real router (en)',
        (tester) async {
      final container = await bootApp(tester, const Locale('en'),
          completed: true);

      // Drive the genuine composition-root router, not an isolated mount.
      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      // The geo toggle and folder-pick affordance both render.
      expect(find.byType(SwitchListTile), findsWidgets);
      final settingsContext = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(settingsContext);
      expect(find.text(l10n.captureFolderPickButton), findsOneWidget);
      expect(Localizations.localeOf(settingsContext), const Locale('en'));
    });

    testWidgets('/settings is reachable and reads the DE title (de)',
        (tester) async {
      final container = await bootApp(tester, const Locale('de'),
          completed: true);

      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      final settingsContext = tester.element(find.byType(SettingsScreen));
      // Read the title off the mounted settings element so it proves real DE
      // divergence reached the assembled route, not the EN fallback (MEM017).
      final title = AppLocalizations.of(settingsContext).settingsScreenTitle;
      expect(title, 'Einstellungen');
      expect(find.text(title), findsOneWidget);
    });

    testWidgets('the calendar app-bar affordance reaches /settings (en)',
        (tester) async {
      // Boot to `/` (the calendar home) and discharge "reachable from home" via
      // the actual UI affordance -- tap the settings IconButton, not a
      // programmatic .go.
      await bootApp(tester, const Locale('en'), completed: true);
      expect(find.byType(CalendarScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('a fresh install redirects /settings to onboarding (MEM065)',
        (tester) async {
      // The first-run gate must not be weakened: a fresh install attempting
      // /settings lands on onboarding, never on the settings surface.
      final container = await bootApp(tester, const Locale('en'),
          completed: false);

      // After a fresh-install boot the router is the onboarding-gated instance;
      // re-read appRouterProvider from the container rather than caching a
      // reference, since the router rebuilds on flag resolution (MEM065).
      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(SettingsScreen), findsNothing);
    });
  });
}
