// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/onboarding/presentation/onboarding_controller.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// A stable [Key] for the onboarding screen root, so the composition-root boot
/// test (T03) can assert a fresh install lands on onboarding rather than
/// `/capture`.
const Key onboardingScreenKey = ValueKey('onboarding-screen');

/// The first-run onboarding flow (R013): a sequential stepper that requests
/// camera + notification permission through the existing project-owned ports,
/// shows a discarded dual-camera demonstration capture, surfaces the default
/// 09:00-22:00 reminder window, fires one test notification, and finally marks
/// onboarding complete and routes to the calendar home (`/`).
///
/// All side effects run through [OnboardingController], which reads only
/// providers, so this screen mounts under the VM with the same fakes that prove
/// the capture/scheduling slices (D024). A denied permission renders the neutral
/// R010 message but leaves the finish button enabled — the user can always
/// finish setup. The screen owns the back preview session for the dual-camera
/// demonstration step, opening it lazily and releasing it in `dispose` (mirrors
/// `CaptureScreen`'s session ownership / D011 single-active-controller).
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates the onboarding screen.
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  /// The opened back-camera session feeding the demonstration preview slot, or
  /// null until the test-capture step opens it (or if it fails — the slot then
  /// stays on its placeholder).
  CameraSession? _backSession;

  Future<void> _openBackPreview() async {
    if (_backSession != null) {
      return;
    }
    // Best-effort: acquire the back session purely to render its preview in the
    // demonstration step. A denial leaves the placeholder in place; the
    // controller owns the neutral denial messaging.
    try {
      final session =
          await ref.read(cameraPlatformProvider).open(CameraLens.back);
      if (!mounted) {
        await session.dispose();
        return;
      }
      setState(() => _backSession = session);
    } on CameraPermissionDenied {
      // Leave the placeholder in place.
    } on CameraPermissionPermanentlyDenied {
      // Leave the placeholder in place.
    }
  }

  @override
  void dispose() {
    // The screen owns the preview session, so it releases it here.
    unawaited(_backSession?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(onboardingControllerProvider);
    final controller = ref.read(onboardingControllerProvider.notifier);

    return Scaffold(
      key: onboardingScreenKey,
      appBar: AppBar(title: Text(l10n.onboardingTitle)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _StepBody(
                        l10n: l10n,
                        state: state,
                        controller: controller,
                        backPreview: _backSession?.buildPreview(),
                        onTestCaptureStep: () =>
                            unawaited(_openBackPreview()),
                      ),
                      if (state.cameraDenied || state.notificationDenied) ...[
                        const SizedBox(height: 16),
                        _NeutralDeniedMessage(l10n: l10n),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // The finish button is always enabled — even after a denial the
              // user can complete setup (R010 tone).
              ElevatedButton(
                onPressed: () => unawaited(_finish(controller)),
                child: Text(l10n.onboardingFinishButton),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finish(OnboardingController controller) async {
    await controller.complete();
    if (!mounted) {
      return;
    }
    // The router's redirect gates on the resolved [onboardingCompletedProvider]
    // future, which was resolved to `false` at boot. complete() flipped the
    // durable flag, so refresh that future and AWAIT its new value before
    // navigating — otherwise the redirect still sees the stale `false` (or a
    // mid-flight loading state) and bounces /capture back to /onboarding,
    // stranding the user who just finished (D024).
    ref.invalidate(onboardingCompletedProvider);
    await ref.read(onboardingCompletedProvider.future);
    if (!mounted) {
      return;
    }
    // Route to the calendar home (`/`) through the same router seam the
    // composition root uses, so a freshly-onboarded user lands on the diary
    // month-grid — the same surface a returning install boots to — rather than
    // on /capture (which left the user needing an app restart to reach home).
    // The flag now resolves `true`, so the redirect lets `/` stand on the
    // calendar.
    ref.read(appRouterProvider).go('/');
  }
}

/// Renders the body for the current [OnboardingStep], with the action button
/// that advances the flow. Each step's button drives the matching controller
/// method; the persistent finish button lives on the screen scaffold.
class _StepBody extends StatelessWidget {
  const _StepBody({
    required this.l10n,
    required this.state,
    required this.controller,
    required this.backPreview,
    required this.onTestCaptureStep,
  });

  final AppLocalizations l10n;
  final OnboardingState state;
  final OnboardingController controller;
  final Widget? backPreview;

  /// Called when the test-capture step renders, so the screen can lazily open
  /// the back preview session for the demonstration row.
  final VoidCallback onTestCaptureStep;

  @override
  Widget build(BuildContext context) {
    switch (state.step) {
      case OnboardingStep.camera:
        return _StepScaffold(
          prompt: l10n.onboardingCameraPrompt,
          buttonLabel: l10n.onboardingCameraButton,
          onPressed: () => unawaited(controller.requestCameraPermission()),
        );
      case OnboardingStep.notification:
        return _StepScaffold(
          prompt: l10n.onboardingNotificationPrompt,
          buttonLabel: l10n.onboardingNotificationButton,
          onPressed: () => unawaited(
            controller.fireTestNotification(
              title: l10n.dailyPromptNotificationTitle,
              body: l10n.dailyPromptNotificationBody,
            ),
          ),
        );
      case OnboardingStep.testCapture:
        // Lazily open the back preview for the demonstration row.
        onTestCaptureStep();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.onboardingCaptureStep, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            _DualPreviewRow(l10n: l10n, backPreview: backPreview),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => unawaited(controller.runTestCapture()),
              child: Text(l10n.onboardingCaptureButton),
            ),
          ],
        );
      case OnboardingStep.windowSummary:
      case OnboardingStep.finished:
        final window = state.window ?? const SchedulingWindow.defaults();
        return Text(
          l10n.onboardingWindowSummary(
            _formatMinuteOfDay(window.startMinuteOfDay),
            _formatMinuteOfDay(window.endMinuteOfDay),
          ),
          textAlign: TextAlign.center,
        );
    }
  }

  /// Formats a minute-of-day (0..1440) as a zero-padded `HH:MM` string, e.g.
  /// 540 -> `09:00`, 1320 -> `22:00`.
  static String _formatMinuteOfDay(int minuteOfDay) {
    final hours = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
    final minutes = (minuteOfDay % 60).toString().padLeft(2, '0');
    return '$hours:$minutes';
  }
}

/// A prompt + single action button, the shared shape of the camera and
/// notification steps.
class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.prompt,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String prompt;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(prompt, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: onPressed, child: Text(buttonLabel)),
      ],
    );
  }
}

/// The dual back|front preview row for the discarded-demonstration step.
///
/// Reuses the two-equal-slot [Row] idiom from `CaptureScreen`'s
/// `_PreviewLayout`: the back slot renders the live [backPreview] when
/// available (else a placeholder); the front slot is always a static
/// iconographic decoration (D011, single-active-controller). The frames
/// produced by the demonstration capture are discarded by the controller —
/// this is layout only.
class _DualPreviewRow extends StatelessWidget {
  const _DualPreviewRow({required this.l10n, required this.backPreview});

  final AppLocalizations l10n;
  final Widget? backPreview;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: l10n.capturePreviewBackLabel,
              child: backPreview ?? const _PreviewPlaceholder(),
            ),
          ),
          Expanded(
            child: Semantics(
              label: l10n.capturePreviewFrontLabel,
              child: const _PreviewPlaceholder(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A static, hardware-free preview slot stand-in (mirrors the capture screen's
/// placeholder): a centered camera icon on a neutral surface.
class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.photo_camera_outlined)),
    );
  }
}

/// The neutral, non-alarming denial notice (R010): a calm message in the
/// [ZackColors.missed] token — never alarm-red — shown when a camera or
/// notification permission was denied. The finish button stays enabled, so a
/// denial never blocks completing setup.
class _NeutralDeniedMessage extends StatelessWidget {
  const _NeutralDeniedMessage({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, color: zack.missed, size: 12),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            l10n.onboardingPermissionDenied,
            style: TextStyle(color: zack.missed),
          ),
        ),
      ],
    );
  }
}
