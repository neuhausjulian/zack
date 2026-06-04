// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/notifications/data/notification_scheduler_provider.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/onboarding/presentation/onboarding_controller.dart';
import 'package:zack/features/onboarding/presentation/onboarding_screen.dart';
import 'package:zack/features/scheduling/data/schedule_config_store_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../capture/data/fake_camera_platform.dart';
import '../../notifications/data/fake_notification_scheduler.dart';
import '../../scheduling/data/fake_schedule_config_store.dart';
import '../data/fake_onboarding_store.dart';

/// Bundles the four fakes a pumped [OnboardingScreen] runs over, so each test
/// can assert against the same instances it injected.
class OnboardingFakes {
  OnboardingFakes({
    required this.camera,
    required this.scheduler,
    required this.onboardingStore,
  });

  final FakeCameraPlatform camera;
  final FakeNotificationScheduler scheduler;
  final FakeOnboardingStore onboardingStore;
}

/// Pumps [OnboardingScreen] over the four project-owned seams as in-memory
/// fakes (camera, notification scheduler, schedule-config store, onboarding
/// store), so the flow proves on the VM with no plugin touched (D024). Mirrors
/// the capture screen's pump helper: a [ProviderScope] of overrides plus a
/// [MaterialApp] carrying the gen-l10n delegates and a fixed [locale].
Future<OnboardingFakes> pumpOnboardingScreen(
  WidgetTester tester, {
  required Locale locale,
}) async {
  final camera = FakeCameraPlatform();
  final scheduler = FakeNotificationScheduler();
  final configStore = FakeScheduleConfigStore();
  final onboardingStore = FakeOnboardingStore();

  addTearDown(() => camera.tempDir.deleteSync(recursive: true));
  addTearDown(scheduler.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(camera),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        scheduleConfigStoreProvider.overrideWithValue(configStore),
        onboardingStoreProvider.overrideWithValue(onboardingStore),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const OnboardingScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return OnboardingFakes(
    camera: camera,
    scheduler: scheduler,
    onboardingStore: onboardingStore,
  );
}

/// Resolves [AppLocalizations] from the pumped screen's element.
AppLocalizations _l10n(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(OnboardingScreen)));

void main() {
  group('OnboardingScreen', () {
    testWidgets('renders the localized title and a stable root key (en)',
        (tester) async {
      await pumpOnboardingScreen(tester, locale: const Locale('en'));
      final l10n = _l10n(tester);

      expect(find.byKey(onboardingScreenKey), findsOneWidget);
      expect(find.text(l10n.onboardingTitle), findsOneWidget);
      expect(l10n.onboardingTitle, 'Welcome');
    });

    testWidgets('title diverges in de (Willkommen != Welcome)', (tester) async {
      await pumpOnboardingScreen(tester, locale: const Locale('de'));
      final l10n = _l10n(tester);

      expect(find.text(l10n.onboardingTitle), findsOneWidget);
      expect(l10n.onboardingTitle, 'Willkommen');
    });

    testWidgets(
        'notification step schedules exactly one test notification with the '
        'onboarding id and surfaces the 09:00-22:00 window', (tester) async {
      final fakes = await pumpOnboardingScreen(
        tester,
        locale: const Locale('en'),
      );
      final l10n = _l10n(tester);

      // Advance camera -> notification, then drive the notification step.
      await tester.tap(find.text(l10n.onboardingCameraButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.onboardingNotificationButton));
      await tester.pumpAndSettle();

      // Exactly one scheduled notification, carrying the dedicated onboarding
      // test id.
      expect(fakes.scheduler.scheduled, hasLength(1));
      expect(
        fakes.scheduler.scheduled.single.id,
        onboardingTestNotificationId,
      );

      // The surfaced default window (09:00-22:00) renders on the summary step.
      // fireTestNotification advances to the test-capture step, so run it too.
      await tester.tap(find.text(l10n.onboardingCaptureButton));
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.onboardingWindowSummary('09:00', '22:00')),
        findsOneWidget,
      );
    });

    testWidgets(
        'test-capture opens back then front and persists nothing',
        (tester) async {
      final fakes = await pumpOnboardingScreen(
        tester,
        locale: const Locale('en'),
      );
      final l10n = _l10n(tester);

      // Walk to the test-capture step: camera -> notification -> testCapture.
      await tester.tap(find.text(l10n.onboardingCameraButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.onboardingNotificationButton));
      await tester.pumpAndSettle();

      // Before the demonstration capture, only the screen's preview open has
      // run (back). Driving the demonstration capture adds back+front.
      await tester.tap(find.text(l10n.onboardingCaptureButton));
      await tester.pumpAndSettle();

      // The demonstration capture opened back then front (the screen's own
      // preview open also opens back; the controller's discarded capture then
      // opens back, front). Assert the controller's strict back→front order is
      // present and front follows back.
      final lenses = fakes.camera.openedLenses;
      expect(lenses.contains(CameraLens.back), isTrue);
      expect(lenses.contains(CameraLens.front), isTrue);
      expect(
        lenses.lastIndexOf(CameraLens.back) <
            lenses.lastIndexOf(CameraLens.front),
        isTrue,
        reason: 'front must be acquired after back',
      );

      // Nothing was persisted: the onboarding flow never marks completion from
      // the capture step, and no EntryRepository is wired into this scope.
      expect(fakes.onboardingStore.markCount, 0);
    });

    testWidgets('finishing marks onboarding complete exactly once (en)',
        (tester) async {
      final fakes = await pumpOnboardingScreen(
        tester,
        locale: const Locale('en'),
      );
      final l10n = _l10n(tester);

      await tester.tap(find.text(l10n.onboardingFinishButton));
      await tester.pumpAndSettle();

      expect(fakes.onboardingStore.markCount, 1);
      expect(fakes.onboardingStore.completed, isTrue);
    });

    testWidgets('a denied camera permission surfaces the neutral message but '
        'keeps the finish button enabled (en)', (tester) async {
      // Override the camera with a denying fake for this test only.
      final camera = FakeCameraPlatform(denyWith: FakeDenial.denied);
      final scheduler = FakeNotificationScheduler();
      final configStore = FakeScheduleConfigStore();
      final onboardingStore = FakeOnboardingStore();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      addTearDown(scheduler.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cameraPlatformProvider.overrideWithValue(camera),
            notificationSchedulerProvider.overrideWithValue(scheduler),
            scheduleConfigStoreProvider.overrideWithValue(configStore),
            onboardingStoreProvider.overrideWithValue(onboardingStore),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = _l10n(tester);

      // Drive the camera step; the denial flips the neutral message on.
      await tester.tap(find.text(l10n.onboardingCameraButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.onboardingPermissionDenied), findsOneWidget);

      // The finish button stays usable: completing still marks onboarding done.
      await tester.tap(find.text(l10n.onboardingFinishButton));
      await tester.pumpAndSettle();
      expect(onboardingStore.markCount, 1);
    });
  });
}
