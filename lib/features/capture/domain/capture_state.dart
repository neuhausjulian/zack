// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';

part 'capture_state.freezed.dart';

/// The exhaustive phase of the sequential dual-camera capture controller.
///
/// A `sealed` freezed union so callers (the controller, S02 preview, S03
/// failure handling) can `switch` over every phase with no default arm and let
/// the analyzer enforce exhaustiveness. The [CaptureState.missed] variant is
/// the failure-visibility seam (R010): a denied capture is observable here,
/// carrying a [MissedReason], rather than as a thrown exception or silent
/// no-op.
@freezed
sealed class CaptureState with _$CaptureState {
  /// Nothing is happening; no capture has started.
  const factory CaptureState.idle() = CaptureIdle;

  /// A capture is in progress on [lens] (back first, then front).
  const factory CaptureState.capturing(CameraLens lens) = CaptureCapturing;

  /// The sequence completed, producing [record].
  const factory CaptureState.captured(CaptureRecord record) = CaptureCaptured;

  /// The sequence was missed for [reason]; zero files were written.
  const factory CaptureState.missed(MissedReason reason) = CaptureMissed;
}
