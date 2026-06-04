// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';

part 'capture_record.freezed.dart';

/// A single image acquired from one [CameraLens] during a capture sequence.
///
/// Pure, immutable domain value with no plugin or hardware dependency. The
/// [filePath] points at the on-disk image produced by the camera adapter.
@freezed
abstract class CapturedFrame with _$CapturedFrame {
  /// Creates a frame recording which [lens] produced the image at [filePath]
  /// and the instant it was [capturedAt].
  const factory CapturedFrame({
    required CameraLens lens,
    required String filePath,
    required DateTime capturedAt,
  }) = _CapturedFrame;
}

/// The frozen contract for one back-then-front dual-camera capture.
///
/// Frozen by D010/MEM021: M003 persists this shape and M004 attaches
/// punctuality to it, so the field set and ordering semantics are a stable
/// contract. By convention [frames] holds the [CameraLens.back] frame first and
/// the [CameraLens.front] frame second.
@freezed
abstract class CaptureRecord with _$CaptureRecord {
  /// Creates a record identified by [captureId], begun at [startedAt], holding
  /// the ordered [frames] of the sequence (back first, then front).
  const factory CaptureRecord({
    required String captureId,
    required DateTime startedAt,
    required List<CapturedFrame> frames,
  }) = _CaptureRecord;
}
