// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';

/// Boots the FULL assembled app — `ProviderScope` + [ZackApp] + go_router +
/// theme + gen-l10n — and asserts that a cold launch lands directly on the
/// capture screen with its Spontan shutter visible, in BOTH `en` and `de`
/// (acceptance #4: integration-complete, both locales). This is the runtime
/// proof that the composition root works AND that M002's "a user can trigger a
/// capture" success criterion is reachable from boot — no forced navigation,
/// no hidden photo button. It gates CI.
///
/// It runs on the Flutter **test VM** with no emulator (MEM006), so it lives
/// under `test/` and is discovered by `fvm flutter test`. It deliberately does
/// NOT use `package:integration_test` / `IntegrationTestWidgetsFlutterBinding`,
/// which would force a Gradle/adb on-device build — on-device automation is
/// explicitly deferred. The full-app boot assertions below are the same
/// integration contract, exercised on the host VM.
///
/// The home route renders [CaptureScreen] for a completed install, whose
/// `initState` opens the back preview through [cameraPlatformProvider]. That
/// provider is overridden with a [FakeCameraPlatform] at boot scope so the
/// assembled app has a hardware-free camera platform under the VM. The durable
/// onboarding flag is overridden to completed (the realistic returning-install
/// state) so the T03 first-run gate leaves `/` on capture rather than
/// redirecting to onboarding.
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
        // Boot as a completed install so the T03 first-run gate leaves `/` on
        // capture; a fresh install would be redirected to onboarding. This
        // returning-install state is the one this cold-launch contract targets.
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: true)),
      ],
      child: const ZackApp(),
    ),
  );
  await tester.pumpAndSettle();

  // The composition root pumped straight to the capture screen on `/` — the
  // photo button is reachable from a cold launch.
  expect(find.byType(CaptureScreen), findsOneWidget);

  // The Spontan shutter resolved its ARB string and is visible on boot, proving
  // the gen-l10n delegates resolved end-to-end inside the assembled app and the
  // capture trigger is actually present (not just routable).
  final context = tester.element(find.byType(CaptureScreen));
  expect(Localizations.localeOf(context), locale);
  expect(
    find.text(AppLocalizations.of(context).captureSpontan),
    findsOneWidget,
  );
}

/// Boots the assembled app in [locale] and returns the Spontan shutter string
/// resolved by the gen-l10n delegates for that locale (divergent DE/EN).
Future<String> bootAndReadSpontanString(
  WidgetTester tester,
  Locale locale,
) async {
  await bootAppInLocale(tester, locale);
  final context = tester.element(find.byType(CaptureScreen));
  return AppLocalizations.of(context).captureSpontan;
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
    testWidgets('boots to the capture screen with the Spontan shutter (en)',
        (tester) async {
      await bootAppInLocale(tester, const Locale('en'));
    });

    testWidgets('boots to the capture screen with the Spontan shutter (de)',
        (tester) async {
      await bootAppInLocale(tester, const Locale('de'));
    });

    testWidgets('booted Spontan string differs between en and de',
        (tester) async {
      // Integration-level DE!=EN proof: boot the full app twice and assert the
      // rendered Spontan string genuinely diverges per locale (real
      // translation, not the EN template fallback).
      final en = await bootAndReadSpontanString(tester, const Locale('en'));
      final de = await bootAndReadSpontanString(tester, const Locale('de'));
      expect(en, isNot(equals(de)));
    });
  });
}
