// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'capture_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The injection seam for the [CameraPlatform] the controller orchestrates.
///
/// Production resolves to the [RealCameraPlatform] adapter over the `camera`
/// plugin; unit tests override it with a `FakeCameraPlatform` via
/// `cameraPlatformProvider.overrideWithValue(fake)`, so the real adapter is
/// never invoked under the VM. The controller only ever reads this provider, so
/// it stays plugin-free — the plugin import lives solely in the adapter
/// (D009/MEM020).

@ProviderFor(cameraPlatform)
final cameraPlatformProvider = CameraPlatformProvider._();

/// The injection seam for the [CameraPlatform] the controller orchestrates.
///
/// Production resolves to the [RealCameraPlatform] adapter over the `camera`
/// plugin; unit tests override it with a `FakeCameraPlatform` via
/// `cameraPlatformProvider.overrideWithValue(fake)`, so the real adapter is
/// never invoked under the VM. The controller only ever reads this provider, so
/// it stays plugin-free — the plugin import lives solely in the adapter
/// (D009/MEM020).

final class CameraPlatformProvider
    extends $FunctionalProvider<CameraPlatform, CameraPlatform, CameraPlatform>
    with $Provider<CameraPlatform> {
  /// The injection seam for the [CameraPlatform] the controller orchestrates.
  ///
  /// Production resolves to the [RealCameraPlatform] adapter over the `camera`
  /// plugin; unit tests override it with a `FakeCameraPlatform` via
  /// `cameraPlatformProvider.overrideWithValue(fake)`, so the real adapter is
  /// never invoked under the VM. The controller only ever reads this provider, so
  /// it stays plugin-free — the plugin import lives solely in the adapter
  /// (D009/MEM020).
  CameraPlatformProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraPlatformProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraPlatformHash();

  @$internal
  @override
  $ProviderElement<CameraPlatform> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CameraPlatform create(Ref ref) {
    return cameraPlatform(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraPlatform value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraPlatform>(value),
    );
  }
}

String _$cameraPlatformHash() => r'a4b2c4bec73087c9b224ed45a9b7c904249921c8';

/// Drives the sequential back→front dual-camera capture and exposes progress as
/// an exhaustive [CaptureState] union.
///
/// `captureSequential()` acquires the [CameraLens.back] camera, captures and
/// disposes it, then does the same for [CameraLens.front], emitting
/// `capturing(lens)` for each phase and finally `captured(record)` with a
/// [CaptureRecord] holding the two frames in back-then-front order plus the
/// instant the sequence began.
///
/// Failure visibility (R010): if [CameraPlatform.open] throws a typed
/// permission error, the controller writes no further files and resolves to
/// `missed(reason)` rather than rethrowing or silently no-op'ing. Only the
/// typed permission exceptions are mapped here; S01 does not handle
/// non-permission
/// `CameraException`s (those never reach this plugin-free controller — the
/// adapter translates plugin codes at its boundary per D009), so any other
/// error propagates as a normal exception.

@ProviderFor(CaptureController)
final captureControllerProvider = CaptureControllerProvider._();

/// Drives the sequential back→front dual-camera capture and exposes progress as
/// an exhaustive [CaptureState] union.
///
/// `captureSequential()` acquires the [CameraLens.back] camera, captures and
/// disposes it, then does the same for [CameraLens.front], emitting
/// `capturing(lens)` for each phase and finally `captured(record)` with a
/// [CaptureRecord] holding the two frames in back-then-front order plus the
/// instant the sequence began.
///
/// Failure visibility (R010): if [CameraPlatform.open] throws a typed
/// permission error, the controller writes no further files and resolves to
/// `missed(reason)` rather than rethrowing or silently no-op'ing. Only the
/// typed permission exceptions are mapped here; S01 does not handle
/// non-permission
/// `CameraException`s (those never reach this plugin-free controller — the
/// adapter translates plugin codes at its boundary per D009), so any other
/// error propagates as a normal exception.
final class CaptureControllerProvider
    extends $NotifierProvider<CaptureController, CaptureState> {
  /// Drives the sequential back→front dual-camera capture and exposes progress as
  /// an exhaustive [CaptureState] union.
  ///
  /// `captureSequential()` acquires the [CameraLens.back] camera, captures and
  /// disposes it, then does the same for [CameraLens.front], emitting
  /// `capturing(lens)` for each phase and finally `captured(record)` with a
  /// [CaptureRecord] holding the two frames in back-then-front order plus the
  /// instant the sequence began.
  ///
  /// Failure visibility (R010): if [CameraPlatform.open] throws a typed
  /// permission error, the controller writes no further files and resolves to
  /// `missed(reason)` rather than rethrowing or silently no-op'ing. Only the
  /// typed permission exceptions are mapped here; S01 does not handle
  /// non-permission
  /// `CameraException`s (those never reach this plugin-free controller — the
  /// adapter translates plugin codes at its boundary per D009), so any other
  /// error propagates as a normal exception.
  CaptureControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'captureControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$captureControllerHash();

  @$internal
  @override
  CaptureController create() => CaptureController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CaptureState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CaptureState>(value),
    );
  }
}

String _$captureControllerHash() => r'9288738f52ed074a2814d21b7ceb4ad694a23604';

/// Drives the sequential back→front dual-camera capture and exposes progress as
/// an exhaustive [CaptureState] union.
///
/// `captureSequential()` acquires the [CameraLens.back] camera, captures and
/// disposes it, then does the same for [CameraLens.front], emitting
/// `capturing(lens)` for each phase and finally `captured(record)` with a
/// [CaptureRecord] holding the two frames in back-then-front order plus the
/// instant the sequence began.
///
/// Failure visibility (R010): if [CameraPlatform.open] throws a typed
/// permission error, the controller writes no further files and resolves to
/// `missed(reason)` rather than rethrowing or silently no-op'ing. Only the
/// typed permission exceptions are mapped here; S01 does not handle
/// non-permission
/// `CameraException`s (those never reach this plugin-free controller — the
/// adapter translates plugin codes at its boundary per D009), so any other
/// error propagates as a normal exception.

abstract class _$CaptureController extends $Notifier<CaptureState> {
  CaptureState build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<CaptureState, CaptureState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CaptureState, CaptureState>,
              CaptureState,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
