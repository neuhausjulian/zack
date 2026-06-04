// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';

/// The current entry.json schema version.
///
/// Forward-compat hook: M004 (punctuality) and M005 (note) fill the reserved
/// null slots additively, so unchanged consumers keep reading version 1. Bump
/// only on a breaking shape change, never for an additive field.
const int entryJsonSchemaVersion = 1;

/// The per-capture, collision-free relative filename for [lens], derived from
/// the capture instant [startedAt]:
/// `YYYY-MM-DD_HH-MM-SS_±HHMM_back.jpg` (e.g.
/// `2026-06-04_14-30-12_0200_back.jpg`).
///
/// This is the on-disk name under the YYYY-MM-DD folder, NOT the source temp
/// path the camera adapter produced. The serializer records this name so the
/// entry.json frame points at the committed file, not a transient capture path.
///
/// Why the timestamp prefix: the day folder alone (YYYY-MM-DD) is shared by
/// every capture on the same day, so a flat `back.jpg`/`front.jpg` let a second
/// same-day capture overwrite the first (and its entry.json). Embedding the
/// capture time makes each filename unique per capture and chronologically
/// sortable; the signed offset suffix keeps it unambiguous across DST and time
/// zones. The offset separator is `_` (not `+`) so the name stays a portable
/// SAF/filesystem token. The instant is formatted in its OWN offset, so a
/// device-local capture keeps the user-facing wall-clock time while a UTC
/// instant (used in tests) renders a deterministic `_0000`. Both frames of one
/// capture share [startedAt], so they share the prefix and differ only by the
/// trailing lens token.
String entryFileName(DateTime startedAt, CameraLens lens) {
  final lensToken = switch (lens) {
    CameraLens.back => 'back',
    CameraLens.front => 'front',
  };
  return '${_captureStamp(startedAt)}_$lensToken.jpg';
}

/// The per-capture entry.json commit-marker filename, derived from [startedAt]:
/// `YYYY-MM-DD_HH-MM-SS_±HHMM_entry.json`.
///
/// Shares the photos' timestamp prefix so a capture's three files (back, front,
/// entry.json) cluster together when the day folder is sorted by name. Per
/// capture, NOT per day: the day folder (YYYY-MM-DD) is shared by every capture
/// on that day, so a flat `entry.json` let a second same-day capture overwrite
/// the first capture's metadata even after the photo names were made unique.
/// Naming the commit marker per capture keeps each capture's metadata intact
/// while preserving the written-last semantics within that capture.
String entryJsonFileName(DateTime startedAt) =>
    '${_captureStamp(startedAt)}_entry.json';

/// Formats [instant] as `YYYY-MM-DD_HH-MM-SS_±HHMM` using its own fields and
/// [DateTime.timeZoneOffset].
///
/// Dart's [DateTime] has only two zones — UTC or local — so [instant]'s offset
/// is either `+00:00` (a UTC instant, e.g. in tests) or the device offset (a
/// local instant from `DateTime.now()` in production). Date and time use the
/// instant's own fields so a device-local capture reflects the wall-clock time
/// the user experienced; the signed offset suffix makes the stamp globally
/// unambiguous. A UTC instant renders `_0000`; a device at -05:00 renders
/// `_-0500`.
String _captureStamp(DateTime instant) {
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${instant.year.toString().padLeft(4, '0')}'
      '-${two(instant.month)}-${two(instant.day)}';
  final time =
      '${two(instant.hour)}-${two(instant.minute)}-${two(instant.second)}';
  final offset = instant.timeZoneOffset;
  final sign = offset.isNegative ? '-' : '';
  final absMinutes = offset.inMinutes.abs();
  final offsetToken = '$sign${two(absMinutes ~/ 60)}${two(absMinutes % 60)}';
  return '${date}_${time}_$offsetToken';
}

/// Serializes [record] into the frozen entry.json shape.
///
/// Shape (D010 frozen contract, additive room for M004/M005):
/// ```json
/// {
///   "schemaVersion": 1,
///   "captureId": "<string>",
///   "startedAt": "<ISO-8601 UTC>",
///   "frames": [{"lens": "back|front",
///               "file": "YYYY-MM-DD_HH-MM-SS_±HHMM_back|front.jpg",
///               "capturedAt": "<ISO-8601 UTC>"}],
///   "punctuality": null,
///   "note": null
/// }
/// ```
/// punctuality is reserved for M004 and note for M005; both stay null here.
///
/// Timestamps are normalized to UTC via toUtc().toIso8601String() so the record
/// is timezone-stable on disk. The frame `file` is the per-day relative name,
/// not the source temp path.
Map<String, dynamic> entryJsonFromRecord(CaptureRecord record) {
  return <String, dynamic>{
    'schemaVersion': entryJsonSchemaVersion,
    'captureId': record.captureId,
    'startedAt': record.startedAt.toUtc().toIso8601String(),
    'frames': <Map<String, dynamic>>[
      for (final frame in record.frames)
        <String, dynamic>{
          'lens': frame.lens.name,
          'file': entryFileName(record.startedAt, frame.lens),
          'capturedAt': frame.capturedAt.toUtc().toIso8601String(),
        },
    ],
    'punctuality': null,
    'note': null,
  };
}

/// Builds the neutral missed-entry shape for an unanswered scheduled prompt
/// planned at [plannedAt].
///
/// Shape (additive at schemaVersion 1, D010/D023/MEM038):
/// ```json
/// {
///   "schemaVersion": 1,
///   "captureId": "<plannedAt microsecondsSinceEpoch>",
///   "startedAt": "<ISO-8601 UTC of plannedAt>",
///   "frames": [],
///   "punctuality": null,
///   "note": null,
///   "missed": true
/// }
/// ```
/// The additive `missed` marker (absent on a real capture, true here) records
/// that the day's prompt rolled over unanswered. `frames` is the unambiguous
/// discriminator: a real capture always writes back+front, so an empty frames
/// list paired with `missed: true` is unambiguously a rolled-over miss for a
/// future agent (or M005's diary). schemaVersion stays 1 — `missed` is
/// additive, not a breaking shape change.
Map<String, dynamic> entryJsonMissed(DateTime plannedAt) {
  return <String, dynamic>{
    'schemaVersion': entryJsonSchemaVersion,
    'captureId': plannedAt.microsecondsSinceEpoch.toString(),
    'startedAt': plannedAt.toUtc().toIso8601String(),
    'frames': <Map<String, dynamic>>[],
    'punctuality': null,
    'note': null,
    'missed': true,
  };
}

/// Returns a copy of [entryJson] with the reserved `punctuality` slot filled
/// from [punctuality], leaving schemaVersion, captureId, startedAt, frames, and
/// note untouched.
///
/// Additive fill (D010/MEM038): the schema stays version 1 and unchanged
/// consumers keep reading it; only the previously-null `punctuality` slot is
/// populated. The input map is not mutated.
Map<String, dynamic> entryJsonWithPunctuality(
  Map<String, dynamic> entryJson,
  Punctuality punctuality,
) {
  return <String, dynamic>{
    ...entryJson,
    'punctuality': punctuality.toJson(),
  };
}

/// Reads the parsed [data]'s punctuality slot back into a [Punctuality], or
/// null when it was never filled.
///
/// Throws [FormatException] (via [Punctuality.fromJson]) on a corrupt status
/// string, so a malformed record fails loudly at the parse boundary.
Punctuality? entryJsonPunctuality(EntryJsonData data) {
  final raw = data.punctuality;
  if (raw == null) {
    return null;
  }
  return Punctuality.fromJson(raw as Map<String, dynamic>);
}

/// Returns a copy of [entryJson] with the reserved `note` slot filled from
/// [note], leaving schemaVersion, captureId, startedAt, frames, punctuality,
/// and missed untouched.
///
/// Additive fill (D010/MEM038): the schema stays version 1 and unchanged
/// consumers keep reading it; only the previously-null `note` slot is
/// populated. The input map is not mutated.
Map<String, dynamic> entryJsonWithNote(
  Map<String, dynamic> entryJson,
  String note,
) {
  return <String, dynamic>{
    ...entryJson,
    'note': note,
  };
}

/// Reads the parsed [data]'s note slot back into a [String], or null when it
/// was never filled.
///
/// Inverse reader of the additive M005 note slot: returns null until a note is
/// written, otherwise the stored free-text string.
String? entryJsonNote(EntryJsonData data) {
  return data.note == null ? null : data.note as String;
}

/// One deserialized frame from a parsed entry.json.
///
/// Mirrors a frame object: which [lens] produced it, the per-day relative
/// [file] name, and the [capturedAt] instant. Plain immutable value, no
/// codegen.
class EntryJsonFrame {
  /// Creates a parsed frame for [lens] written to [file] at [capturedAt].
  const EntryJsonFrame({
    required this.lens,
    required this.file,
    required this.capturedAt,
  });

  /// The lens that produced this frame.
  final CameraLens lens;

  /// The per-capture relative filename
  /// (YYYY-MM-DD_HH-MM-SS_±HHMM_back|front.jpg).
  final String file;

  /// The instant the frame was captured (UTC).
  final DateTime capturedAt;
}

/// A deserialized entry.json record.
///
/// Inverse of [entryJsonFromRecord]: holds the parsed [schemaVersion],
/// [captureId], [startedAt], ordered [frames], and the reserved additive slots
/// [punctuality] (M004) and [note] (M005), both null until those milestones.
/// [missed] is the additive M004 marker: false for a real capture (the key is
/// absent on disk) and true for a rolled-over unanswered prompt.
class EntryJsonData {
  /// Creates parsed entry data with its schema version and reserved slots.
  const EntryJsonData({
    required this.schemaVersion,
    required this.captureId,
    required this.startedAt,
    required this.frames,
    this.punctuality,
    this.note,
    this.missed = false,
  });

  /// The schema version read from disk.
  final int schemaVersion;

  /// The capture identifier.
  final String captureId;

  /// The instant the capture began (UTC).
  final DateTime startedAt;

  /// The ordered frames (back first, then front).
  final List<EntryJsonFrame> frames;

  /// Reserved M004 punctuality slot; null until M004 populates it.
  final Object? punctuality;

  /// Reserved M005 note slot; null until M005 populates it.
  final Object? note;

  /// Additive M004 marker: true when this is a rolled-over missed entry
  /// (unanswered scheduled prompt), false for a real capture. A real capture's
  /// entry.json omits the key, so it parses false.
  final bool missed;
}

/// Parses an entry.json [json] map back into [EntryJsonData].
///
/// Inverse of [entryJsonFromRecord]. Unknown lens strings throw a
/// [FormatException] so a malformed record fails loudly, not silently.
EntryJsonData entryJsonParse(Map<String, dynamic> json) {
  final rawFrames = json['frames'] as List<dynamic>;
  return EntryJsonData(
    schemaVersion: json['schemaVersion'] as int,
    captureId: json['captureId'] as String,
    startedAt: DateTime.parse(json['startedAt'] as String),
    frames: <EntryJsonFrame>[
      for (final raw in rawFrames)
        EntryJsonFrame(
          lens: _lensFromName((raw as Map<String, dynamic>)['lens'] as String),
          file: raw['file'] as String,
          capturedAt: DateTime.parse(raw['capturedAt'] as String),
        ),
    ],
    punctuality: json['punctuality'],
    note: json['note'],
    missed: json['missed'] == true,
  );
}

/// Maps a serialized lens [name] back to its [CameraLens].
///
/// Throws [FormatException] for an unknown name so corruption is visible.
CameraLens _lensFromName(String name) {
  switch (name) {
    case 'back':
      return CameraLens.back;
    case 'front':
      return CameraLens.front;
    default:
      throw FormatException('Unknown lens in entry.json: $name');
  }
}
