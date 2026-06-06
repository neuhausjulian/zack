// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/storage/data/fake_entry_reader.dart';

/// Integration leg of the S02 proof: boots the FULL assembled app
/// (`ProviderScope` + [ZackApp] + go_router + theme + gen-l10n) and drives
/// navigation to `/capture` through the real router, asserting the screen is
/// reachable and its strings localize, in BOTH `en` and `de` (FR-16 + R004).
///
/// Unlike T03's widget test — which mounts [CaptureScreen] under `home:` — this
/// exercises the assembled `MaterialApp.router`, so it proves `/capture` is a
/// genuinely registered, reachable route inside the composition root.
///
/// It runs on the Flutter **test VM** with the standard `flutter_test` binding
/// (MEM009/MEM013), NOT `package:integration_test`: that would switch to
/// on-device mode and be silently skipped by `fvm flutter test`. The
/// [cameraPlatformProvider] is overridden with a [FakeCameraPlatform] at boot
/// scope so the assembled `/capture` screen has a hardware-free platform under
/// the VM.

/// Boots the assembled app in [locale] (forcing the device locale the router
/// resolves against), navigates to `/capture` through the real router, settles,
/// and returns the [BuildContext] of the mounted [CaptureScreen].
///
/// Mirrors `app_boot_test.dart`'s locale-forcing: `MaterialApp.router` resolves
/// against the ordered `locales` list, so set BOTH the single and the list test
/// values and clear them on teardown (MEM010).
Future<BuildContext> bootAndNavigateToCapture(
  WidgetTester tester,
  Locale locale,
) async {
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
        // The completed-install boot lands on the calendar at `/` before we
        // navigate to `/capture`; the calendar reads through this seam, so an
        // empty fake keeps SAF/hardware out of the VM during that first frame.
        entryReaderProvider.overrideWithValue(
          FakeEntryReader(const <String, Map<String, dynamic>>{}),
        ),
        // Boot as a completed install — the realistic post-onboarding state.
        // A fresh install is redirected to onboarding by the first-run gate;
        // this keeps the route proof asserting the capture path it targets.
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: true)),
      ],
      child: const ZackApp(),
    ),
  );
  await tester.pumpAndSettle();

  // Drive navigation through the real router read from the boot container, the
  // same instance the assembled app watches.
  final container = ProviderScope.containerOf(
    tester.element(find.byType(ZackApp)),
  );
  container.read(appRouterProvider).go('/capture');
  await tester.pumpAndSettle();

  expect(find.byType(CaptureScreen), findsOneWidget);
  return tester.element(find.byType(CaptureScreen));
}

void main() {
  group('/capture route boot (full composition root)', () {
    testWidgets('reaches /capture with localized strings (en)',
        (tester) async {
      final context = await bootAndNavigateToCapture(
        tester,
        const Locale('en'),
      );

      // The screen resolved against the forced locale, end-to-end through the
      // assembled gen-l10n delegates.
      expect(Localizations.localeOf(context), const Locale('en'));

      final l10n = AppLocalizations.of(context);
      expect(l10n.captureScreenTitle, 'Capture');
      // The localized screen title is rendered on the reachable screen, and the
      // round camera shutter (icon, not text) is present.
      expect(find.text(l10n.captureScreenTitle), findsOneWidget);
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    });

    testWidgets('reaches /capture with localized strings (de)',
        (tester) async {
      final context = await bootAndNavigateToCapture(
        tester,
        const Locale('de'),
      );

      expect(Localizations.localeOf(context), const Locale('de'));

      final l10n = AppLocalizations.of(context);
      expect(l10n.captureScreenTitle, 'Aufnahme');
      expect(find.text(l10n.captureScreenTitle), findsOneWidget);
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    });

    testWidgets('a localized /capture string genuinely diverges en vs de',
        (tester) async {
      // Boot+navigate to /capture in each locale and read the divergent S02 key
      // from the mounted screen, proving real per-locale translation (not the
      // EN template fallback) reaches the assembled route (MEM017).
      final enContext = await bootAndNavigateToCapture(
        tester,
        const Locale('en'),
      );
      final en = AppLocalizations.of(enContext).captureScreenTitle;

      final deContext = await bootAndNavigateToCapture(
        tester,
        const Locale('de'),
      );
      final de = AppLocalizations.of(deContext).captureScreenTitle;

      expect(en, isNot(equals(de)));
    });
  });
}
