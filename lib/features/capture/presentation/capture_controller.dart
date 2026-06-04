// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/data/real_camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';

part 'capture_controller.g.dart';

/// The injection seam for the [CameraPlatform] the controller orchestrates.
///
/// Production resolves to the [RealCameraPlatform] adapter over the `camera`
/// plugin; unit tests override it with a `FakeCameraPlatform` via
/// `cameraPlatformProvider.overrideWithValue(fake)`, so the real adapter is
/// never invoked under the VM. The controller only ever reads this provider, so
/// it stays plugin-free — the plugin import lives solely in the adapter
/// (D009/MEM020).
@riverpod
CameraPlatform cameraPlatform(Ref ref) => const RealCameraPlatform();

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
@riverpod
class CaptureController extends _$CaptureController {
  @override
  CaptureState build() => const CaptureState.idle();

  /// Captures one image from the back camera, then one from the front, in that
  /// strict order, and publishes the result through [state].
  ///
  /// On success [state] ends as [CaptureState.captured] carrying a
  /// [CaptureRecord] whose `frames` are `[back, front]`. On a denied or
  /// permanently-denied permission it ends as [CaptureState.missed] with the
  /// matching [MissedReason] and no files beyond what an earlier successful
  /// lens already wrote for this attempt.
  Future<void> captureSequential() async {
    final platform = ref.read(cameraPlatformProvider);
    final startedAt = DateTime.now();

    try {
      final back = await _captureLens(platform, CameraLens.back, startedAt);
      final front = await _captureLens(platform, CameraLens.front, startedAt);

      state = CaptureState.captured(
        CaptureRecord(
          captureId: startedAt.microsecondsSinceEpoch.toString(),
          startedAt: startedAt,
          frames: [back, front],
        ),
      );
    } on CameraPermissionPermanentlyDenied {
      state = const CaptureState.missed(
        MissedReason.permissionPermanentlyDenied,
      );
    } on CameraPermissionDenied {
      state = const CaptureState.missed(MissedReason.permissionDenied);
    }
  }

  /// Opens [lens], captures one frame, disposes the session, and returns the
  /// recorded [CapturedFrame]. Emits `capturing(lens)` before opening.
  Future<CapturedFrame> _captureLens(
    CameraPlatform platform,
    CameraLens lens,
    DateTime startedAt,
  ) async {
    state = CaptureState.capturing(lens);
    final session = await platform.open(lens);
    try {
      final filePath = await session.capture();
      return CapturedFrame(
        lens: lens,
        filePath: filePath,
        capturedAt: DateTime.now(),
      );
    } finally {
      await session.dispose();
    }
  }
}
