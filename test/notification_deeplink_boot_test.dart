// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/notifications/data/notification_scheduler_provider.dart';
import 'package:zack/features/notifications/domain/notification_scheduler.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';

import 'features/capture/data/fake_camera_platform.dart';
import 'features/notifications/data/fake_notification_scheduler.dart';
import 'features/onboarding/data/fake_onboarding_store.dart';

/// VM proof that a notification tap reaches `/capture` through the real router
/// from the assembled composition root (FR-16, MEM029/MEM031).
///
/// A registered `/capture` route is invisible unless a real path drives it. The
/// composition root ([ZackApp]) subscribes to the notification scheduler port's
/// `taps` stream (via `notificationSchedulerProvider`) and routes each
/// [NotificationTapPayload] through the assembled go_router router. This test
/// boots the FULL app with the scheduler fake-overridden (no plugin under the
/// VM, per the seam discipline) and the
/// [cameraPlatformProvider] fake-overridden (no hardware), injects a synthetic
/// tap through the fake, and asserts the real router landed on `/capture` with
/// [CaptureScreen] mounted.
///
/// Because the home route `/` already renders [CaptureScreen], asserting the
/// screen type alone would pass without any routing. So the test first asserts
/// the router boots at `/`, then — only after the injected tap — asserts the
/// location became `/capture`, proving the tap genuinely drove navigation.
///
/// It runs on the Flutter **test VM** with the standard `flutter_test` binding
/// (MEM009/MEM013), NOT `package:integration_test`: that would switch to
/// on-device mode and be silently skipped by `fvm flutter test`. Reachability
/// is asserted in BOTH `en` and `de` (MEM010/MEM029/MEM031), mirroring
/// `capture_route_boot_test.dart`'s locale-forcing.

/// Boots the assembled app in [locale] with a [FakeNotificationScheduler] and a
/// [FakeCameraPlatform], injects a synthetic notification tap, settles, and
/// asserts the real router navigated to `/capture` with [CaptureScreen] mounted.
///
/// Mirrors `capture_route_boot_test.dart`'s locale-forcing:
/// `MaterialApp.router` resolves against the ordered `locales` list, so set
/// BOTH the single and the list test values and clear them on teardown
/// (MEM010).
Future<void> bootAndTapNotification(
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

  final fakeScheduler = FakeNotificationScheduler();
  addTearDown(fakeScheduler.dispose);

  final fakeCamera = FakeCameraPlatform();
  addTearDown(() => fakeCamera.tempDir.deleteSync(recursive: true));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationSchedulerProvider.overrideWithValue(fakeScheduler),
        cameraPlatformProvider.overrideWithValue(fakeCamera),
        // A completed install is the realistic post-onboarding state, and the
        // only one where `/` boots on capture (a fresh install is redirected to
        // onboarding by the T03 gate). Override so this deep-link proof asserts
        // the capture path against the state it actually targets.
        onboardingStoreProvider
            .overrideWithValue(FakeOnboardingStore(completed: true)),
      ],
      child: const ZackApp(),
    ),
  );
  await tester.pumpAndSettle();

  // Read the same router instance the assembled app watches.
  final router = ProviderScope.containerOf(
    tester.element(find.byType(ZackApp)),
  ).read(appRouterProvider);

  // Sanity: the app booted on the home route, NOT on /capture. This makes the
  // post-tap assertion meaningful (both routes render CaptureScreen).
  expect(router.routerDelegate.currentConfiguration.uri.path, '/');

  // Inject a synthetic tap, exactly as the real adapter would on a real tap.
  fakeScheduler.injectTap();
  await tester.pumpAndSettle();

  // The composition root routed the tap through the real router to /capture.
  expect(router.routerDelegate.currentConfiguration.uri.path, '/capture');
  expect(find.byType(CaptureScreen), findsOneWidget);
}

void main() {
  group('notification tap -> /capture deep-link (full composition root)', () {
    testWidgets('a synthetic tap mounts CaptureScreen via the real router (en)',
        (tester) async {
      await bootAndTapNotification(tester, const Locale('en'));
    });

    testWidgets('a synthetic tap mounts CaptureScreen via the real router (de)',
        (tester) async {
      await bootAndTapNotification(tester, const Locale('de'));
    });
  });
}
