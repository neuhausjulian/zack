// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/notifications/data/notification_scheduler_provider.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/onboarding/presentation/onboarding_screen.dart';
import 'package:zack/features/scheduling/data/schedule_config_store_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/notifications/data/fake_notification_scheduler.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';
import 'features/scheduling/data/fake_schedule_config_store.dart';

/// Full-boot VM proof of the first-run onboarding gate (D024, R013): the
/// assembled composition root ([ZackApp] + go_router + theme + gen-l10n) routes
/// a fresh install (durable flag `false`) to `/onboarding` and a returning
/// install (flag `true`) to the calendar home (`/`, [CalendarScreen]).
///
/// The redirect keys off the resolved [onboardingCompletedProvider], which
/// reads the durable [onboardingStoreProvider]. This boots the FULL app with
/// that store fake-overridden (no plugin under the VM, per the seam discipline)
/// plus the camera, notification-scheduler, and schedule-config seams faked so
/// the assembled onboarding screen has hardware-free ports. Destination is
/// asserted via `router.routerDelegate.currentConfiguration.uri.path` — the
/// same inspection surface the deep-link boot test uses — so a wrong start
/// screen localizes to either the stored flag or the redirect.
///
/// It runs on the Flutter **test VM** with the standard `flutter_test` binding
/// (MEM009/MEM013), NOT `package:integration_test`: that would switch to
/// on-device mode and be silently skipped by `fvm flutter test`. Both the
/// fresh-install and completed-install legs are asserted in BOTH `en` and `de`
/// (MEM010/MEM029/MEM031), mirroring `notification_deeplink_boot_test.dart`'s
/// locale-forcing.

/// The booted app's provider container + store fake, so a test can read the
/// LIVE router (re-resolving after an invalidation rebuilds the router
/// instance) and, for the fresh-install leg, drive the finish button and check
/// the flag.
class BootResult {
  /// Bundles the boot [container] and the seeded [onboardingStore] fake.
  BootResult({required this.container, required this.onboardingStore});

  /// The provider container the assembled app renders against.
  final ProviderContainer container;

  /// The onboarding-store fake whose flag was seeded at boot.
  final FakeOnboardingStore onboardingStore;

  /// The router instance the assembled app currently watches. Read fresh each
  /// time: finishing onboarding invalidates [onboardingCompletedProvider],
  /// which rebuilds [appRouterProvider] into a new [GoRouter], so a reference
  /// captured at boot would go stale.
  GoRouter get router => container.read(appRouterProvider);
}

/// Boots the assembled app in [locale] with all four onboarding seams faked and
/// the durable onboarding flag seeded to [completed], settles, and returns the
/// real router plus the store fake.
///
/// Mirrors `notification_deeplink_boot_test.dart`'s locale-forcing:
/// `MaterialApp.router` resolves against the ordered `locales` list, so set
/// BOTH the single and the list test values and clear them on teardown
/// (MEM010).
Future<BootResult> bootApp(
  WidgetTester tester, {
  required Locale locale,
  required bool completed,
}) async {
  tester.platformDispatcher.localeTestValue = locale;
  tester.platformDispatcher.localesTestValue = <Locale>[locale];
  addTearDown(() {
    tester.platformDispatcher
      ..clearLocaleTestValue()
      ..clearLocalesTestValue();
  });

  final fakeCamera = FakeCameraPlatform();
  addTearDown(() => fakeCamera.tempDir.deleteSync(recursive: true));

  final fakeScheduler = FakeNotificationScheduler();
  addTearDown(fakeScheduler.dispose);

  final fakeConfigStore = FakeScheduleConfigStore();
  final fakeOnboardingStore = FakeOnboardingStore(completed: completed);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(fakeCamera),
        notificationSchedulerProvider.overrideWithValue(fakeScheduler),
        scheduleConfigStoreProvider.overrideWithValue(fakeConfigStore),
        onboardingStoreProvider.overrideWithValue(fakeOnboardingStore),
      ],
      child: const ZackApp(),
    ),
  );
  // Settle so the boot FutureProvider resolves the flag, the router rebuilds,
  // and the redirect runs against the now-known value.
  await tester.pumpAndSettle();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(ZackApp)),
  );

  return BootResult(
    container: container,
    onboardingStore: fakeOnboardingStore,
  );
}

void main() {
  group('first-run onboarding gate (full composition root)', () {
    for (final locale in const [Locale('en'), Locale('de')]) {
      final tag = locale.languageCode;

      testWidgets('a fresh install lands on /onboarding ($tag)',
          (tester) async {
        final boot = await bootApp(tester, locale: locale, completed: false);

        // The durable flag resolved false, so the redirect forced the boot into
        // the flow — NOT capture.
        expect(
          boot.router.routerDelegate.currentConfiguration.uri.path,
          '/onboarding',
        );
        expect(find.byType(OnboardingScreen), findsOneWidget);
        expect(find.byType(CaptureScreen), findsNothing);
      });

      testWidgets('a completed install stays on / with the calendar ($tag)',
          (tester) async {
        final boot = await bootApp(tester, locale: locale, completed: true);

        // The flag resolved true, so `/` stays on the calendar home and
        // onboarding is never mounted.
        expect(
          boot.router.routerDelegate.currentConfiguration.uri.path,
          '/',
        );
        expect(find.byType(CalendarScreen), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);
      });
    }

    testWidgets(
        'finishing onboarding marks the flag and routes to the calendar (en)',
        (tester) async {
      final boot = await bootApp(
        tester,
        locale: const Locale('en'),
        completed: false,
      );

      // Sanity: a fresh install booted into the flow.
      expect(
        boot.router.routerDelegate.currentConfiguration.uri.path,
        '/onboarding',
      );

      // Drive the always-enabled finish button: complete() marks the durable
      // flag and the screen routes to the calendar home (`/`) through the same
      // router seam — so the user lands on the diary without an app restart.
      final l10n =
          AppLocalizations.of(tester.element(find.byType(OnboardingScreen)));
      await tester.tap(find.text(l10n.onboardingFinishButton));
      await tester.pumpAndSettle();

      expect(boot.onboardingStore.markCount, 1);
      expect(boot.onboardingStore.completed, isTrue);
      expect(
        boot.router.routerDelegate.currentConfiguration.uri.path,
        '/',
      );
      expect(find.byType(CalendarScreen), findsOneWidget);
    });
  });
}
