// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/notifications/data/notification_scheduler_provider.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/scheduling/data/schedule_config_store_provider.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

part 'onboarding_controller.g.dart';

/// The dedicated notification id the onboarding flow uses for its one-off test
/// reminder.
///
/// Distinct from the daily-prompt id space (S02) so the test reminder can be
/// scheduled and inspected without colliding with the production schedule.
const int onboardingTestNotificationId = 2001;

/// The sequential phase the first-run onboarding flow is on.
///
/// Drives the onboarding screen stepper. The flow always advances forward; a
/// denied permission does not block reaching [OnboardingStep.finished] (R010
/// tone), it only flips the matching `*Denied` flag on [OnboardingState].
enum OnboardingStep {
  /// Requesting camera permission.
  camera,

  /// Requesting notification permission + firing the test reminder.
  notification,

  /// Showing the discarded dual-camera demonstration capture.
  testCapture,

  /// Showing the surfaced default reminder window.
  windowSummary,

  /// The user has finished onboarding (it has been marked complete).
  finished,
}

/// The immutable state the [OnboardingController] publishes.
///
/// Carries the current [step], the neutral denial flags (so the UI can surface
/// the R010 message without crashing or blocking finish), and the surfaced
/// [window] the summary step reads its 09:00-22:00 bounds from.
@immutable
class OnboardingState {
  /// Creates an onboarding state.
  const OnboardingState({
    this.step = OnboardingStep.camera,
    this.cameraDenied = false,
    this.notificationDenied = false,
    this.window,
  });

  /// The sequential phase the flow is on.
  final OnboardingStep step;

  /// Whether the camera permission was denied for this run. A denial surfaces a
  /// neutral message but never blocks finishing (R010).
  final bool cameraDenied;

  /// Whether the notification permission was denied for this run. Surfaced
  /// neutrally; does not block finishing (R010).
  final bool notificationDenied;

  /// The surfaced scheduling window, populated once [OnboardingController.
  /// fireTestNotification] reads it. Null until then.
  final SchedulingWindow? window;

  /// Returns a copy with the given fields replaced.
  OnboardingState copyWith({
    OnboardingStep? step,
    bool? cameraDenied,
    bool? notificationDenied,
    SchedulingWindow? window,
  }) {
    return OnboardingState(
      step: step ?? this.step,
      cameraDenied: cameraDenied ?? this.cameraDenied,
      notificationDenied: notificationDenied ?? this.notificationDenied,
      window: window ?? this.window,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is OnboardingState &&
      other.step == step &&
      other.cameraDenied == cameraDenied &&
      other.notificationDenied == notificationDenied &&
      other.window == window;

  @override
  int get hashCode =>
      Object.hash(step, cameraDenied, notificationDenied, window);
}

/// Orchestrates the first-run onboarding flow (R013) over the existing
/// project-owned ports.
///
/// It reads only providers — [cameraPlatformProvider],
/// [notificationSchedulerProvider], [scheduleConfigStoreProvider], and
/// [onboardingStoreProvider] — so it stays plugin-free and VM-provable (D024):
/// the same fakes that prove the capture and scheduling slices prove this flow.
///
/// Failure visibility (R010): a denied camera or notification permission is
/// caught and recorded as a neutral denial flag rather than rethrown, mirroring
/// the neutral-missed treatment in `CaptureController`. The flow never blocks
/// finishing on a denial. Each transition is `debugPrint`ed (booleans / instants
/// / enum names only — no PII) so a future agent can read the step sequence off
/// logcat.
@riverpod
class OnboardingController extends _$OnboardingController {
  @override
  OnboardingState build() => const OnboardingState();

  /// Requests camera permission by opening (and immediately discarding) a back
  /// session through [cameraPlatformProvider].
  ///
  /// On success the session is disposed at once — the open is purely the
  /// permission gesture, nothing is captured or kept. On a typed permission
  /// denial it records [OnboardingState.cameraDenied] and advances anyway
  /// (R010): the denial never crashes the flow nor blocks finishing.
  Future<void> requestCameraPermission() async {
    debugPrint('onboarding: camera-permission requested');
    final platform = ref.read(cameraPlatformProvider);
    try {
      final session = await platform.open(CameraLens.back);
      await session.dispose();
      debugPrint('onboarding: camera-permission granted');
      state = state.copyWith(step: OnboardingStep.notification);
    } on CameraPermissionDenied {
      debugPrint('onboarding: camera-permission denied');
      state = state.copyWith(
        step: OnboardingStep.notification,
        cameraDenied: true,
      );
    } on CameraPermissionPermanentlyDenied {
      debugPrint('onboarding: camera-permission permanently-denied');
      state = state.copyWith(
        step: OnboardingStep.notification,
        cameraDenied: true,
      );
    }
  }

  /// Drives a discarded back→front demonstration capture to show the
  /// dual-camera layout, then advances to the window-summary step.
  ///
  /// Opens, captures, and disposes the back lens, then the front lens, in that
  /// strict order through [cameraPlatformProvider] — and DISCARDS both
  /// resulting paths (no `EntryRepository`, nothing persisted). It exists only
  /// to demonstrate the layout. A denial leaves the flow intact and still
  /// advances (R010).
  Future<void> runTestCapture() async {
    debugPrint('onboarding: test-capture started');
    final platform = ref.read(cameraPlatformProvider);
    try {
      for (final lens in const [CameraLens.back, CameraLens.front]) {
        final session = await platform.open(lens);
        try {
          // Capture purely to exercise the layout; the path is discarded.
          await session.capture();
        } finally {
          await session.dispose();
        }
      }
      debugPrint('onboarding: test-capture discarded back+front');
    } on CameraPermissionDenied {
      debugPrint('onboarding: test-capture camera denied');
      state = state.copyWith(cameraDenied: true);
    } on CameraPermissionPermanentlyDenied {
      debugPrint('onboarding: test-capture camera permanently-denied');
      state = state.copyWith(cameraDenied: true);
    }
    state = state.copyWith(step: OnboardingStep.windowSummary);
  }

  /// Surfaces the configured reminder window and fires one test notification.
  ///
  /// Reads the window through [scheduleConfigStoreProvider] (defaulting to
  /// 09:00-22:00 on a fresh install) so the summary step can show its bounds,
  /// then schedules a single notification with [onboardingTestNotificationId] a
  /// second from now via [notificationSchedulerProvider]. [title] and [body]
  /// are passed in from the screen's localized strings (the controller is
  /// l10n-free to stay plugin- and context-free). Advances to the test-capture
  /// step.
  Future<void> fireTestNotification({
    required String title,
    required String body,
  }) async {
    debugPrint('onboarding: notification-permission requested');
    final window = await ref.read(scheduleConfigStoreProvider).readConfig();
    debugPrint(
      'onboarding: window surfaced '
      '[${window.startMinuteOfDay}, ${window.endMinuteOfDay})',
    );
    await ref.read(notificationSchedulerProvider).schedule(
          id: onboardingTestNotificationId,
          at: DateTime.now().add(const Duration(seconds: 1)),
          title: title,
          body: body,
        );
    debugPrint(
      'onboarding: test-notification scheduled '
      'id=$onboardingTestNotificationId',
    );
    state = state.copyWith(
      step: OnboardingStep.testCapture,
      window: window,
    );
  }

  /// Marks onboarding complete through [onboardingStoreProvider] so subsequent
  /// boots skip the flow, then moves to the [OnboardingStep.finished] step.
  ///
  /// Always allowed — a prior permission denial never blocks completion (R010).
  Future<void> complete() async {
    await ref.read(onboardingStoreProvider).markCompleted();
    debugPrint('onboarding: marked complete');
    state = state.copyWith(step: OnboardingStep.finished);
  }
}
