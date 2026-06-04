// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// Why a capture sequence was missed instead of producing a `CaptureRecord`.
///
/// A missed capture is the failure-visibility contract (R010): the controller
/// surfaces it as `CaptureState.missed(reason)` with zero files on disk rather
/// than throwing or silently no-op'ing. The camera-platform seam translates
/// plugin permission failures into these typed reasons at the adapter boundary,
/// keeping the controller plugin-free and the cause inspectable in tests.
///
/// New reasons (e.g. hardware-unavailable, capture-timeout) can be appended in
/// later milestones without breaking the sealed `CaptureState` union.
enum MissedReason {
  /// Camera permission was denied for this attempt; the user may be re-prompted
  /// on a subsequent attempt.
  permissionDenied,

  /// Camera permission was denied with "don't ask again"; the user must enable
  /// it from system settings before a capture can succeed.
  permissionPermanentlyDenied,
}
