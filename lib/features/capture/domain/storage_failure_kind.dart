// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// Which retryable storage failure caused a `CaptureState.persistFailed`.
///
/// The persist phase distinguishes two recoverable causes so each maps to its
/// own neutral localized copy (R010): a generic write failure versus a privacy
/// geo-strip failure. The no-folder-picked and folder-unreachable causes are
/// not modelled here — they are distinct `CaptureState` variants
/// (`needsFolderPick`, `folderUnreachable`) with their own guided treatment.
/// The repository's typed errors translate into these kinds at the controller
/// boundary, keeping the cause inspectable in tests rather than thrown.
///
/// New kinds can be appended in later milestones without breaking the sealed
/// `CaptureState` union.
enum StorageFailureKind {
  /// A photo or entry.json byte write did not complete (I/O error, out of
  /// space). Maps from `StorageWriteFailed`; the pending record can be retried.
  writeFailed,

  /// GPS metadata could not be stripped while geo was off, so persist aborted
  /// rather than leak location. Maps from `GeoStripFailed`; retryable.
  geoStripFailed,
}
