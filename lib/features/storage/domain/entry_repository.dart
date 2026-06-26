// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// The app-level port the capture flow uses to persist one [CaptureRecord].
///
/// Project-owned storage seam mirroring the `CameraPlatform` port from M002
/// (D009/MEM020): it imports no SAF/plugin package and no `dart:io`, so the
/// caller stays plugin-free and the slice's entry-write proof runs on a
/// FakeEntryRepository with no hardware. The real SAF adapter (S02) implements
/// this interface on top of saf_util/saf_stream and translates plugin failures
/// into the typed errors below at the adapter boundary.
///
/// Kept as a type (not a top-level function) so a fake and a real adapter each
/// provide their own implementation of the persist + missed-entry contract.
abstract interface class EntryRepository {
  /// Persists [record] into the user-picked tree, stripping GPS metadata from
  /// the photos unless [geoEnabled] is true, and returns the [PersistedEntry]
  /// describing what was written.
  ///
  /// The per-day folder (YYYY-MM-DD) gets back.jpg, front.jpg, then entry.json
  /// LAST as the commit marker: if persistence is interrupted, a photo-only
  /// folder is left without an entry.json and is therefore not a valid entry.
  ///
  /// When [punctuality] is non-null (a scheduled capture answering its prompt),
  /// the reserved entry.json `punctuality` slot is filled additively at
  /// schemaVersion 1; when null (a spontaneous capture) the slot stays null.
  ///
  /// GPS handling (the geo-tag ON path, R009/MEM116) is driven by [geoEnabled]
  /// and the optional [fix], additive like [punctuality]:
  /// - when [geoEnabled] and [fix] is non-null, the fix's lat/lon are embedded
  ///   into the photo's GPS EXIF via `embedGpsExif`;
  /// - when [geoEnabled] and [fix] is null (no fix obtainable — denied, timed
  ///   out, or no provider), the photo is written UN-TAGGED: a missing fix is a
  ///   soft outcome, never an abort, so the capture is never stranded;
  /// - when not [geoEnabled], all GPS metadata is stripped via `stripGpsExif`.
  ///
  /// The two byte-transform failures are asymmetric by privacy intent:
  /// [GeoEmbedFailed] (geo on, embed failed) is handled SOFTLY by the adapter —
  /// it falls back to the un-tagged bytes rather than aborting — whereas
  /// [GeoStripFailed] (geo off, strip failed) ABORTS the persist rather than
  /// risk leaking location.
  ///
  /// Throws [StorageNoFolderPicked] when no destination tree has been chosen,
  /// [StorageFolderUnreachable] when the chosen tree cannot be opened,
  /// [StorageWriteFailed] when a photo or entry.json write fails, or
  /// [GeoStripFailed] when GPS metadata could not be removed with geo off.
  Future<PersistedEntry> persist(
    CaptureRecord record, {
    required bool geoEnabled,
    Punctuality? punctuality,
    GpsFix? fix,
  });

  /// Records a neutral missed entry for an unanswered scheduled prompt planned
  /// at [plannedAt], writing ONLY the entry.json commit marker (no photos) via
  /// `entryJsonMissed`, and returns the [PersistedEntry] with empty back/front
  /// paths and the entry.json path.
  ///
  /// The on-disk record (frames:[] + missed:true) is the durable marker that a
  /// day's prompt rolled over unanswered. Throws the same typed storage errors
  /// as [persist] — [StorageNoFolderPicked] when no tree is chosen and
  /// [StorageFolderUnreachable] when the chosen tree cannot be opened — so a
  /// failure to record a miss is visible, not silent.
  Future<PersistedEntry> persistMissed(DateTime plannedAt);
}

/// The result of a successful [EntryRepository.persist]: the day folder name
/// and the relative paths written under it.
///
/// Plain immutable value (freezed-free, like the port) so the contract stays
/// readable on a fake without codegen. Paths are relative to the picked tree;
/// [dayFolder] is the YYYY-MM-DD per-day folder, and [entryFile] is written
/// last as the commit marker.
class PersistedEntry {
  /// Creates the persisted-entry descriptor for [dayFolder] holding the
  /// [backFile], [frontFile], and [entryFile] relative paths.
  const PersistedEntry({
    required this.dayFolder,
    required this.backFile,
    required this.frontFile,
    required this.entryFile,
  });

  /// The per-day folder name in YYYY-MM-DD form (e.g. 2026-06-04).
  final String dayFolder;

  /// Relative path of the written back-lens photo (e.g. 2026-06-04/back.jpg).
  final String backFile;

  /// Relative path of the written front-lens photo (e.g. 2026-06-04/front.jpg).
  final String frontFile;

  /// Relative path of the entry.json commit marker, written last.
  final String entryFile;
}

/// No destination tree has been picked yet.
///
/// Thrown when persist is attempted before the user grants a SAF tree. Covers
/// the CONTEXT "no folder picked" error-handling clause; S03 maps it to a
/// neutral localized prompt to choose a folder. Plain Dart, no plugin import.
class StorageNoFolderPicked implements Exception {
  /// Creates the no-folder error with an optional human-readable [message].
  const StorageNoFolderPicked([this.message]);

  /// An optional description of the failure, surfaced in diagnostics.
  final String? message;

  @override
  String toString() =>
      'StorageNoFolderPicked${message == null ? '' : ': $message'}';
}

/// The picked tree exists but cannot be opened or written to.
///
/// Thrown when the granted tree is gone or permission was revoked (the user
/// deleted/moved the folder, or the OS dropped the grant). Covers the CONTEXT
/// "folder unreachable" clause; S03 renders a neutral re-pick state. Plain
/// Dart, no plugin import.
class StorageFolderUnreachable implements Exception {
  /// Creates the unreachable-folder error with an optional [message].
  const StorageFolderUnreachable([this.message]);

  /// An optional description of the failure, surfaced in diagnostics.
  final String? message;

  @override
  String toString() =>
      'StorageFolderUnreachable${message == null ? '' : ': $message'}';
}

/// A photo or entry.json write failed mid-persist.
///
/// Thrown when a byte write does not complete (I/O error, out of space).
/// Because entry.json is written last, a failure here can leave a photo-only
/// folder that is correctly not a valid entry. Covers the CONTEXT "write
/// failed" clause; S03 surfaces a neutral retry state. Plain Dart, no plugin
/// import.
class StorageWriteFailed implements Exception {
  /// Creates the write-failure error with an optional human-readable [message].
  const StorageWriteFailed([this.message]);

  /// An optional description of the failure, surfaced in diagnostics.
  final String? message;

  @override
  String toString() =>
      'StorageWriteFailed${message == null ? '' : ': $message'}';
}

/// GPS metadata could not be stripped while geo was off.
///
/// Thrown when the strip helper fails to remove GPS tags with geoEnabled false;
/// the persist must abort rather than write a geotagged photo. Covers the
/// CONTEXT "geo strip failed" privacy clause (R-geo); S03 surfaces a neutral
/// failure rather than silently leaking location. Plain Dart, no plugin import.
class GeoStripFailed implements Exception {
  /// Creates the geo-strip-failure error with an optional [message].
  const GeoStripFailed([this.message]);

  /// An optional description of the failure, surfaced in diagnostics.
  final String? message;

  @override
  String toString() => 'GeoStripFailed${message == null ? '' : ': $message'}';
}

/// GPS metadata could not be embedded while geo was on.
///
/// Thrown by `embedGpsExif` when the JPEG cannot be decoded or re-encoded with
/// the GPS tags applied. Mirrors [GeoStripFailed] as the typed byte-transform
/// boundary error for the geo-ON path: the controller treats it as a soft
/// failure (MEM116) — it falls back to persisting the un-tagged photo rather
/// than stranding the capture — so a writer hiccup is a named, catchable
/// outcome, never a raw ImageException. Plain Dart, no plugin import.
class GeoEmbedFailed implements Exception {
  /// Creates the geo-embed-failure error with an optional [message].
  const GeoEmbedFailed([this.message]);

  /// An optional description of the failure, surfaced in diagnostics.
  final String? message;

  @override
  String toString() => 'GeoEmbedFailed${message == null ? '' : ': $message'}';
}
