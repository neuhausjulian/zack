// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/data/location_source.dart';
import 'package:zack/features/capture/data/location_source_provider.dart';
import 'package:zack/features/capture/data/real_camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/domain/storage_failure_kind.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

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
  /// On success the captured [CaptureRecord] is routed straight into
  /// [persistRecord], so [state] ends as [CaptureState.persisted] (or one of
  /// the neutral, recoverable persist-failure states). On a denied or
  /// permanently-denied permission it ends as [CaptureState.missed] with the
  /// matching [MissedReason] and no files beyond what an earlier successful
  /// lens already wrote for this attempt.
  Future<void> captureSequential() async {
    final platform = ref.read(cameraPlatformProvider);
    final startedAt = DateTime.now();

    final CaptureRecord record;
    try {
      final back = await _captureLens(platform, CameraLens.back, startedAt);
      final front = await _captureLens(platform, CameraLens.front, startedAt);

      record = CaptureRecord(
        captureId: startedAt.microsecondsSinceEpoch.toString(),
        startedAt: startedAt,
        frames: [back, front],
      );
    } on CameraPermissionPermanentlyDenied {
      state = const CaptureState.missed(
        MissedReason.permissionPermanentlyDenied,
      );
      return;
    } on CameraPermissionDenied {
      state = const CaptureState.missed(MissedReason.permissionDenied);
      return;
    }

    await persistRecord(record);
  }

  /// Interactive two-step shutter, step 1 (M005 UAT round 3): captures the BACK
  /// frame, then parks in [CaptureState.awaitingSecond] holding that frame so
  /// the screen can minimize it to a PiP corner and show the live front preview
  /// for the second tap.
  ///
  /// Mirrors `captureSequential`'s permission handling: a denied/permanently-
  /// denied back open resolves to the matching neutral [CaptureState.missed]
  /// (R010) and parks NOT in awaitingSecond, so the flow never strands the user
  /// half-captured.
  Future<void> captureFirst() async {
    final platform = ref.read(cameraPlatformProvider);
    final startedAt = DateTime.now();
    try {
      final back = await _captureLens(platform, CameraLens.back, startedAt);
      state = CaptureState.awaitingSecond(back);
    } on CameraPermissionPermanentlyDenied {
      state = const CaptureState.missed(
        MissedReason.permissionPermanentlyDenied,
      );
    } on CameraPermissionDenied {
      state = const CaptureState.missed(MissedReason.permissionDenied);
    }
  }

  /// Interactive two-step shutter, step 2 (M005 UAT round 3): captures the
  /// FRONT frame, assembles the back+front [CaptureRecord] (preserving strict
  /// back-then-front order), and routes it through [persistRecord] so the pair
  /// lands under review.
  ///
  /// A no-op unless the controller is in [CaptureState.awaitingSecond] (the
  /// first frame must already be captured). The record's `startedAt` is taken
  /// from the held back frame so both frames share one capture prefix on disk.
  /// A denied front open resolves to the matching neutral missed state.
  Future<void> captureSecond() async {
    final current = state;
    if (current is! CaptureAwaitingSecond) {
      return;
    }
    final back = current.firstFrame;
    final platform = ref.read(cameraPlatformProvider);
    final startedAt = back.capturedAt;

    final CaptureRecord record;
    try {
      final front = await _captureLens(platform, CameraLens.front, startedAt);
      record = CaptureRecord(
        captureId: startedAt.microsecondsSinceEpoch.toString(),
        startedAt: startedAt,
        frames: [back, front],
      );
    } on CameraPermissionPermanentlyDenied {
      state = const CaptureState.missed(
        MissedReason.permissionPermanentlyDenied,
      );
      return;
    } on CameraPermissionDenied {
      state = const CaptureState.missed(MissedReason.permissionDenied);
      return;
    }

    await persistRecord(record);
  }

  /// Review action (M005 UAT round 3): KEEP the just-persisted pair. The pair
  /// is already on disk (keep is the default), so this simply returns to
  /// [CaptureState.idle] so the next capture can start. A no-op off review.
  void keepReviewed() {
    if (state is! CaptureReviewing) {
      return;
    }
    state = const CaptureState.idle();
  }

  /// Review action (M005 UAT round 3): DELETE the just-persisted pair from disk
  /// (both photos + entry.json) through the read seam's deleteEntry, then go to
  /// [CaptureState.idle]. A no-op off review.
  ///
  /// Addresses the pair by its day folder ([PersistedEntry.dayFolder]) and bare
  /// marker filename (reconstructed from the record's `startedAt`), the same
  /// name the repository committed. A delete failure still returns to idle: the
  /// pair stays on disk but the user is not stranded on the review surface (the
  /// failure is logged for a future agent rather than surfaced as an alarm).
  Future<void> deleteReviewed() async {
    final current = state;
    if (current is! CaptureReviewing) {
      return;
    }
    await _deletePair(current.entry, current.record);
    state = const CaptureState.idle();
  }

  /// Review action (M005 UAT round 3): RETAKE — delete the just-persisted pair
  /// from disk (so no orphan lingers) and return to [CaptureState.idle] so the
  /// user starts a fresh two-step capture. A no-op off review.
  Future<void> retakeReviewed() async {
    final current = state;
    if (current is! CaptureReviewing) {
      return;
    }
    await _deletePair(current.entry, current.record);
    state = const CaptureState.idle();
  }

  /// Deletes the on-disk pair for [entry]/[record] through the read seam's
  /// deleteEntry, addressed by day folder + the bare entry.json marker name.
  /// Best-effort: a delete failure is swallowed (the review action
  /// still completes) so the user is never stranded; the failure is left to the
  /// adapter's diagnostics rather than surfaced as an alarm.
  Future<void> _deletePair(PersistedEntry entry, CaptureRecord record) async {
    final reader = ref.read(entryReaderProvider);
    final markerName = entryJsonFileName(record.startedAt);
    try {
      await reader.deleteEntry(entry.dayFolder, markerName);
    } on Object {
      // Best-effort delete: leave the pair on disk rather than strand the user.
    }
  }

  /// Durably persists [record] through the [EntryRepository], honouring the
  /// off-by-default geo-tag preference, and maps each typed storage error to
  /// its matching neutral [CaptureState] (R010/D018).
  ///
  /// Public so the UI can retry the same pending record after the user picks a
  /// folder ([CaptureState.needsFolderPick]), reconnects an unreachable one
  /// ([CaptureState.folderUnreachable]), or dismisses a generic/geo-strip
  /// failure ([CaptureState.persistFailed]) — without re-running the camera.
  /// The controller only reads providers, so it stays plugin-free: the four
  /// typed errors are translated into observable states here rather than
  /// thrown.
  ///
  /// Geo-tag ON path (R009/MEM116): when geo is enabled the controller
  /// acquires a best-effort [GpsFix] through the [LocationSource] port BEFORE
  /// persisting, then hands it to `persist`. Acquisition is opportunistic — a
  /// null fix or a typed [LocationPermissionDenied] /
  /// [LocationPermissionPermanentlyDenied] is folded to a null fix (the photo
  /// is written un-tagged) rather than converted to a missed/failed state, so a
  /// denied or absent location never strands the capture. The fix is acquired
  /// ONLY when geo is on, keeping the geo-OFF path (and its proven
  /// GeoStripFailed abort) byte-for-byte unchanged.
  Future<void> persistRecord(CaptureRecord record) async {
    final repo = ref.read(entryRepositoryProvider);
    final store = ref.read(geoTagPreferenceStoreProvider);
    final scheduleStore = ref.read(scheduleStateStoreProvider);

    state = const CaptureState.persisting();
    final geoEnabled = await store.readGeoEnabled();

    // Geo ON: acquire an opportunistic fix. A denied/permanently-denied
    // permission or any null outcome folds to a null fix — geo is
    // opportunistic, so the capture still proceeds (un-tagged) rather than
    // landing on a missed or failed state. The fix is NOT acquired when geo is
    // off, so the strip path is untouched.
    GpsFix? fix;
    if (geoEnabled) {
      try {
        fix = await ref.read(locationSourceProvider).currentFix();
      } on LocationPermissionDenied {
        fix = null;
      } on LocationPermissionPermanentlyDenied {
        fix = null;
      }
    }

    // Scheduled-vs-spontaneous discriminator (D023, R001): if a plan exists for
    // this capture's local calendar date, this capture answers it — compute its
    // punctuality against the planned instant. Otherwise the capture is
    // spontaneous and the slot stays null.
    final planned = await scheduleStore.readPlanned();
    final answersPlan =
        planned != null && _isSameLocalDay(planned.forDate, record.startedAt);
    final punctuality = answersPlan
        ? computePunctuality(planned.plannedAt, record.startedAt)
        : null;

    try {
      final entry = await repo.persist(
        record,
        geoEnabled: geoEnabled,
        punctuality: punctuality,
        fix: geoEnabled ? fix : null,
      );
      // The pair is durably saved; land on the REVIEW surface (keep is the
      // default) so the user can keep / delete / retake (M005 UAT round 3).
      state = CaptureState.reviewing(entry, record);
      // Clearing the plan is the durable 'answered' signal MissedEntrySweep
      // keys off; only do it once the entry committed, and only for a capture
      // that actually answered today's plan.
      if (answersPlan) {
        await scheduleStore.clearPlanned();
      }
    } on StorageNoFolderPicked {
      state = CaptureState.needsFolderPick(record);
    } on StorageFolderUnreachable {
      state = CaptureState.folderUnreachable(record);
    } on StorageWriteFailed {
      state = CaptureState.persistFailed(
        StorageFailureKind.writeFailed,
        record,
      );
    } on GeoStripFailed {
      state = CaptureState.persistFailed(
        StorageFailureKind.geoStripFailed,
        record,
      );
    }
  }

  /// Resets the controller back to [CaptureState.idle] so the user can start a
  /// fresh capture.
  ///
  /// Drives the "done / take another" affordance the UI shows on the terminal
  /// result and saved-confirmation states (and on the neutral recoverable
  /// failure states as a way out): without this, those states have no path back
  /// to idle and the screen is stuck on the confirmation with no shutter.
  void reset() {
    state = const CaptureState.idle();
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

  /// Whether [a] and [b] fall on the same local calendar day (Y/M/D).
  ///
  /// Both instants are compared in local time so the "is this capture answering
  /// today's plan" decision uses the user's wall-clock day — matching how the
  /// plan's `forDate` is drawn for the local calendar date.
  static bool _isSameLocalDay(DateTime a, DateTime b) {
    final localA = a.toLocal();
    final localB = b.toLocal();
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }
}
