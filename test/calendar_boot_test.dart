// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/onboarding/presentation/onboarding_screen.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/storage/data/fake_entry_reader.dart';

/// Boot-reachability proof for the M005 calendar home surface: boots the FULL
/// assembled app (`ProviderScope` + [ZackApp] + go_router + theme + gen-l10n)
/// and asserts that for a completed install `/` leads with [CalendarScreen] in
/// BOTH `en` and `de`, that `/capture` stays reachable through the real router
/// (FR-16 deep link), and that the calendar title genuinely diverges DE!=EN.
///
/// Mirrors `capture_route_boot_test.dart` but anchored on `/` (the calendar)
/// rather than driven to `/capture`. Unlike the calendar widget test — which
/// mounts [CalendarScreen] under `home:` — this exercises the assembled
/// `MaterialApp.router`, so it proves the calendar is the genuinely registered
/// home route inside the composition root, not just a routable widget.
///
/// It runs on the Flutter **test VM** with the standard `flutter_test` binding
/// (MEM006/MEM009), NOT `package:integration_test`: that would switch to
/// on-device mode and be silently skipped by `fvm flutter test`. The calendar
/// reads day-states through [entryReaderProvider] (overridden with an empty
/// [FakeEntryReader] → a neutral month grid), and [cameraPlatformProvider] is
/// overridden with a [FakeCameraPlatform] so the reachable `/capture` screen has
/// a hardware-free platform under the VM.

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
  group('Calendar home boot (full composition root)', () {
    testWidgets('/ leads with the calendar, and /capture stays reachable (en)',
        (tester) async {
      final container = await bootApp(tester, const Locale('en'),
          completed: true);

      // The completed install booted straight to the calendar home surface.
      expect(find.byType(CalendarScreen), findsOneWidget);
      final calContext = tester.element(find.byType(CalendarScreen));
      expect(Localizations.localeOf(calContext), const Locale('en'));
      final l10n = AppLocalizations.of(calContext);
      expect(l10n.calendarScreenTitle, 'Diary');
      expect(find.textContaining(l10n.calendarScreenTitle), findsOneWidget);

      // Capture remains reachable from the home surface via the real router.
      container.read(appRouterProvider).go('/capture');
      await tester.pumpAndSettle();
      expect(find.byType(CaptureScreen), findsOneWidget);
    });

    testWidgets('/ leads with the calendar, and /capture stays reachable (de)',
        (tester) async {
      final container = await bootApp(tester, const Locale('de'),
          completed: true);

      expect(find.byType(CalendarScreen), findsOneWidget);
      final calContext = tester.element(find.byType(CalendarScreen));
      expect(Localizations.localeOf(calContext), const Locale('de'));
      final l10n = AppLocalizations.of(calContext);
      expect(l10n.calendarScreenTitle, 'Tagebuch');
      expect(find.textContaining(l10n.calendarScreenTitle), findsOneWidget);

      container.read(appRouterProvider).go('/capture');
      await tester.pumpAndSettle();
      expect(find.byType(CaptureScreen), findsOneWidget);
    });

    testWidgets('the booted calendar title genuinely diverges en vs de',
        (tester) async {
      // Boot the full app in each locale and read the divergent calendar title
      // from the mounted home screen, proving real per-locale translation (not
      // the EN template fallback) reaches the assembled home route (MEM017).
      await bootApp(tester, const Locale('en'), completed: true);
      final enElement = tester.element(find.byType(CalendarScreen));
      final en = AppLocalizations.of(enElement).calendarScreenTitle;

      await bootApp(tester, const Locale('de'), completed: true);
      final deElement = tester.element(find.byType(CalendarScreen));
      final de = AppLocalizations.of(deElement).calendarScreenTitle;

      expect(en, isNot(equals(de)));
    });

    testWidgets('a fresh install still redirects / to onboarding (MEM065)',
        (tester) async {
      // The calendar leading at `/` must not weaken the first-run gate: a fresh
      // install (onboarding not completed) is redirected away from the calendar
      // into the onboarding flow, never landing on the diary.
      await bootApp(tester, const Locale('en'), completed: false);

      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.byType(CalendarScreen), findsNothing);
    });
  });
}
