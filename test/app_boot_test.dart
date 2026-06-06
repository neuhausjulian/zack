// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/storage/data/fake_entry_reader.dart';

/// Boots the FULL assembled app — `ProviderScope` + [ZackApp] + go_router +
/// theme + gen-l10n — and asserts that a cold launch lands directly on the
/// calendar home surface with its localized title visible, in BOTH `en` and
/// `de` (acceptance #4: integration-complete, both locales). This is the
/// runtime proof that the composition root works AND that M005's calendar leads
/// at `/` from a cold launch — no forced navigation. It gates CI.
///
/// It runs on the Flutter **test VM** with no emulator (MEM006), so it lives
/// under `test/` and is discovered by `fvm flutter test`. It deliberately does
/// NOT use `package:integration_test` / `IntegrationTestWidgetsFlutterBinding`,
/// which would force a Gradle/adb on-device build — on-device automation is
/// explicitly deferred. The full-app boot assertions below are the same
/// integration contract, exercised on the host VM.
///
/// The home route renders [CalendarScreen] for a completed install, which reads
/// persisted day-states through [entryReaderProvider]. That provider is
/// overridden with an empty [FakeEntryReader] at boot scope so the assembled app
/// resolves its month grid with no SAF/hardware under the VM;
/// [cameraPlatformProvider] is still overridden with a [FakeCameraPlatform] so
/// the `/capture` route (reachable from the calendar) has a hardware-free
/// platform. The durable onboarding flag is overridden to completed (the
/// realistic returning-install state) so the first-run gate leaves `/` on the
/// calendar rather than redirecting to onboarding.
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

  final fake = FakeCameraPlatform();
  addTearDown(() => fake.tempDir.deleteSync(recursive: true));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(fake),
        // The calendar home surface reads day-states through this seam; an empty
        // fake resolves a neutral month grid with no SAF/hardware under the VM.
        entryReaderProvider.overrideWithValue(
          FakeEntryReader(const <String, Map<String, dynamic>>{}),
        ),
        // Boot as a completed install so the first-run gate leaves `/` on the
        // calendar; a fresh install would be redirected to onboarding. This
        // returning-install state is the one this cold-launch contract targets.
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: true)),
      ],
      child: const ZackApp(),
    ),
  );
  await tester.pumpAndSettle();

  // The composition root pumped straight to the calendar home surface on `/` —
  // the diary leads from a cold launch.
  expect(find.byType(CalendarScreen), findsOneWidget);

  // The calendar title resolved its ARB string and is visible on boot, proving
  // the gen-l10n delegates resolved end-to-end inside the assembled app. The
  // AppBar title is "<calendarScreenTitle> · <monthLabel>", so match by prefix.
  final context = tester.element(find.byType(CalendarScreen));
  expect(Localizations.localeOf(context), locale);
  expect(
    find.textContaining(AppLocalizations.of(context).calendarScreenTitle),
    findsOneWidget,
  );
}

/// Boots the assembled app in [locale] and returns the calendar title string
/// resolved by the gen-l10n delegates for that locale (divergent DE/EN).
Future<String> bootAndReadCalendarTitle(
  WidgetTester tester,
  Locale locale,
) async {
  await bootAppInLocale(tester, locale);
  final context = tester.element(find.byType(CalendarScreen));
  return AppLocalizations.of(context).calendarScreenTitle;
}

// S04-OWNED CONTRACT: this is the milestone's DE+EN boot-integration test, the
// integration leg of the CI quality bar (see docs/CI_QUALITY_BAR.md). It MUST
// stay under `test/` with the standard `flutter_test` binding so `fvm flutter
// test` discovers and runs it on the host VM — there is no emulator (MEM006).
// Do NOT migrate it to `package:integration_test` /
// `IntegrationTestWidgetsFlutterBinding`: that would force an on-device
// Gradle/adb build and silently drop it from `flutter test`, breaking the CI
// integration contract. Boot assertions only — no on-device automation here.
void main() {
  group('App boot (full composition root)', () {
    testWidgets('boots to the calendar home surface (en)', (tester) async {
      await bootAppInLocale(tester, const Locale('en'));
    });

    testWidgets('boots to the calendar home surface (de)', (tester) async {
      await bootAppInLocale(tester, const Locale('de'));
    });

    testWidgets('booted calendar title differs between en and de',
        (tester) async {
      // Integration-level DE!=EN proof: boot the full app twice and assert the
      // rendered calendar title genuinely diverges per locale (real
      // translation, not the EN template fallback).
      final en = await bootAndReadCalendarTitle(tester, const Locale('en'));
      final de = await bootAndReadCalendarTitle(tester, const Locale('de'));
      expect(en, isNot(equals(de)));
    });
  });
}
