// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'onboarding_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(OnboardingController)
final onboardingControllerProvider = OnboardingControllerProvider._();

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
final class OnboardingControllerProvider
    extends $NotifierProvider<OnboardingController, OnboardingState> {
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
  OnboardingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingControllerHash();

  @$internal
  @override
  OnboardingController create() => OnboardingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OnboardingState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OnboardingState>(value),
    );
  }
}

String _$onboardingControllerHash() =>
    r'6b1156cd540891492b6b663cd317651b86d2fc85';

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

abstract class _$OnboardingController extends $Notifier<OnboardingState> {
  OnboardingState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<OnboardingState, OnboardingState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OnboardingState, OnboardingState>,
              OnboardingState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
