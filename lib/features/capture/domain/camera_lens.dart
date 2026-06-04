// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// Identifies which physical camera a `CapturedFrame` came from.
///
/// The sequential capture engine (S01) always acquires [back] first, then
/// [front]; downstream milestones (M003 persistence, M004 punctuality) bind to
/// this ordering via the frozen `CaptureRecord` contract.
enum CameraLens {
  /// The rear-facing camera, captured first in the sequence.
  back,

  /// The front-facing (selfie) camera, captured second in the sequence.
  front,
}
