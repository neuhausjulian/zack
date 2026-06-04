// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';

/// The current entry.json schema version.
///
/// Forward-compat hook: M004 (punctuality) and M005 (note) fill the reserved
/// null slots additively, so unchanged consumers keep reading version 1. Bump
/// only on a breaking shape change, never for an additive field.
const int entryJsonSchemaVersion = 1;

/// The per-day relative filename for [lens]: back -> back.jpg, front ->
/// front.jpg.
///
/// This is the on-disk name under the YYYY-MM-DD folder, NOT the source temp
/// path the camera adapter produced. The serializer records this name so the
/// entry.json frame points at the committed file, not a transient capture path.
String entryFileNameForLens(CameraLens lens) {
  switch (lens) {
    case CameraLens.back:
      return 'back.jpg';
    case CameraLens.front:
      return 'front.jpg';
  }
}

/// Serializes [record] into the frozen entry.json shape.
///
/// Shape (D010 frozen contract, additive room for M004/M005):
/// ```json
/// {
///   "schemaVersion": 1,
///   "captureId": "<string>",
///   "startedAt": "<ISO-8601 UTC>",
///   "frames": [{"lens": "back|front", "file": "back.jpg|front.jpg",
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
          'file': entryFileNameForLens(frame.lens),
          'capturedAt': frame.capturedAt.toUtc().toIso8601String(),
        },
    ],
    'punctuality': null,
    'note': null,
  };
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

  /// The per-day relative filename (back.jpg or front.jpg).
  final String file;

  /// The instant the frame was captured (UTC).
  final DateTime capturedAt;
}

/// A deserialized entry.json record.
///
/// Inverse of [entryJsonFromRecord]: holds the parsed [schemaVersion],
/// [captureId], [startedAt], ordered [frames], and the reserved additive slots
/// [punctuality] (M004) and [note] (M005), both null until those milestones.
class EntryJsonData {
  /// Creates parsed entry data with its schema version and reserved slots.
  const EntryJsonData({
    required this.schemaVersion,
    required this.captureId,
    required this.startedAt,
    required this.frames,
    this.punctuality,
    this.note,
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
