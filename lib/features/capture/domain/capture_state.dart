// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/domain/storage_failure_kind.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

part 'capture_state.freezed.dart';

/// The exhaustive phase of the sequential dual-camera capture controller.
///
/// A `sealed` freezed union so callers (the controller, S02 preview, S03
/// failure handling) can `switch` over every phase with no default arm and let
/// the analyzer enforce exhaustiveness. The [CaptureState.missed] variant is
/// the failure-visibility seam (R010): a denied capture is observable here,
/// carrying a [MissedReason], rather than as a thrown exception or silent
/// no-op.
///
/// S03 adds the persist phase: once a [CaptureRecord] exists, the controller
/// routes it through the [EntryRepository], moving through
/// [CaptureState.persisting] to [CaptureState.persisted], or surfacing one of
/// the neutral, recoverable failure states ([CaptureState.needsFolderPick],
/// [CaptureState.folderUnreachable], [CaptureState.persistFailed]) — each
/// carrying the pending [CaptureRecord] so the UI can retry the write after the
/// user picks/reconnects a folder without re-running the camera.
@freezed
sealed class CaptureState with _$CaptureState {
  /// Nothing is happening; no capture has started.
  const factory CaptureState.idle() = CaptureIdle;

  /// A capture is in progress on [lens] (back first, then front).
  const factory CaptureState.capturing(CameraLens lens) = CaptureCapturing;

  /// The interactive two-step shutter (M005 UAT round 3): the back frame has
  /// been captured ([firstFrame]) and is shown minimized in a PiP corner while
  /// the live FRONT preview fills the screen, awaiting the second shutter tap.
  const factory CaptureState.awaitingSecond(CapturedFrame firstFrame) =
      CaptureAwaitingSecond;

  /// The sequence completed, producing [record].
  const factory CaptureState.captured(CaptureRecord record) = CaptureCaptured;

  /// The sequence was missed for [reason]; zero files were written.
  const factory CaptureState.missed(MissedReason reason) = CaptureMissed;

  /// The captured record is being written through the [EntryRepository].
  const factory CaptureState.persisting() = CapturePersisting;

  /// The record was durably persisted, producing [entry].
  const factory CaptureState.persisted(PersistedEntry entry) = CapturePersisted;

  /// The pair was captured AND durably persisted, and is now under REVIEW
  /// (M005 UAT round 3): the finished pair is shown with keep / delete / retake.
  /// [entry] is the on-disk record (for delete addressing); [record] carries
  /// the captured frames so the review can show them. "keep" is the default
  /// (the pair is already saved); "delete" and "retake" remove it from disk.
  const factory CaptureState.reviewing(
    PersistedEntry entry,
    CaptureRecord record,
  ) = CaptureReviewing;

  /// Persist needs a destination folder first; [pendingRecord] is held so the
  /// write can be retried after the user picks one (maps from
  /// [StorageNoFolderPicked]).
  const factory CaptureState.needsFolderPick(CaptureRecord pendingRecord) =
      CaptureNeedsFolderPick;

  /// The picked folder cannot be opened; [pendingRecord] is held so the write
  /// can be retried after the user reconnects it (maps from
  /// [StorageFolderUnreachable]).
  const factory CaptureState.folderUnreachable(CaptureRecord pendingRecord) =
      CaptureFolderUnreachable;

  /// Persist failed for [kind]; [pendingRecord] is held so the write can be
  /// retried (maps from [StorageWriteFailed] / [GeoStripFailed]).
  const factory CaptureState.persistFailed(
    StorageFailureKind kind,
    CaptureRecord pendingRecord,
  ) = CapturePersistFailed;
}
