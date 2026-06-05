// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

/// A sentinel raw value marking a day folder whose entry.json is corrupt.
///
/// Stored in place of a real entry.json map so [FakeEntryReader] can model a
/// day that exists on disk but whose record cannot be parsed, without depending
/// on a specific malformed shape. `readEntryForDay` maps it to
/// [DayState.unknown] exactly as a real parse failure would.
const Map<String, dynamic> corruptEntryJson = <String, dynamic>{
  '_corrupt': true,
};

/// One seeded capture-pair marker for a multi-pair day: the on-disk commit
/// marker [file] name and its raw entry.json [raw] map ([corruptEntryJson]
/// marks a corrupt marker). Used with [FakeEntryReader]'s `pairs` seed so a
/// test can model a day holding several pairs (M005 UAT round 3).
class FakePair {
  /// Creates a pair marker named [file] holding the raw entry.json [raw].
  const FakePair(this.file, this.raw);

  /// The `..._entry.json` commit-marker filename for this pair.
  final String file;

  /// The raw entry.json map for this pair ([corruptEntryJson] marks a corrupt
  /// marker).
  final Map<String, dynamic> raw;
}

/// A hardware-free, `dart:io`-free [EntryReader] for the read/list contract
/// suite.
///
/// Modeled in spirit on `FakeEntryRepository` but with no temp dirs: it holds
/// an in-memory map from YYYY-MM-DD day folder to that day's raw entry.json map
/// (or the [corruptEntryJson] sentinel for an unparseable day), so the
/// list/read/classify/corrupt-isolation contract is proven entirely under the
/// VM. The real SAF adapter lands in S02.
class FakeEntryReader implements EntryReader {
  /// Creates a fake seeded with [days], mapping each day folder to its raw
  /// entry.json map ([corruptEntryJson] marks a corrupt day).
  ///
  /// Optionally seeds [frameBytes] — a (dayFolder -> fileName -> bytes) map
  /// that backs [readFrameBytes] so S04's detail view can render real frame
  /// bytes over the VM. A (dayFolder, fileName) pair left unseeded reads null,
  /// exercising the missing-frame placeholder path. Named so existing
  /// `FakeEntryReader(days)` call sites (S03 calendar tests) keep compiling.
  ///
  /// Optionally seeds [pairs] — a (dayFolder -> ordered list of (entryFile,
  /// raw) markers) map for MULTI-PAIR days (M005 UAT round 3). When a day
  /// appears in [pairs], [readEntriesForDay] returns them (corrupt skipped),
  /// [readEntryForDay] selects the D028 representative across them, and the
  /// marker-keyed note write / delete mutate that list. A day NOT in [pairs]
  /// falls back to its single [days] record wrapped in one synthesized marker,
  /// so existing single-record call sites keep their exact behaviour.
  FakeEntryReader(
    Map<String, Map<String, dynamic>> days, {
    Map<String, Map<String, Uint8List>>? frameBytes,
    Map<String, List<FakePair>>? pairs,
  })  : _days = Map<String, Map<String, dynamic>>.from(days),
        _frameBytes = frameBytes ?? const <String, Map<String, Uint8List>>{},
        _pairs = <String, List<FakePair>>{
          for (final entry
              in (pairs ?? const <String, List<FakePair>>{}).entries)
            entry.key: List<FakePair>.of(entry.value),
        };

  final Map<String, Map<String, dynamic>> _days;
  final Map<String, Map<String, Uint8List>> _frameBytes;
  final Map<String, List<FakePair>> _pairs;

  /// The synthetic marker filename for a single-record [_days] day, derived
  /// from the record's parsed `startedAt` as the real adapter would name it,
  /// so a marker-keyed write/delete on a single-record day still addresses a
  /// deterministic name. Corrupt records get a stable sentinel name.
  String _syntheticMarker(Map<String, dynamic> raw) {
    if (identical(raw, corruptEntryJson) || raw['_corrupt'] == true) {
      return '_corrupt_entry.json';
    }
    try {
      final startedAt = DateTime.parse(raw['startedAt'] as String);
      return entryJsonFileName(startedAt);
    } on Object {
      return '_unparseable_entry.json';
    }
  }

  /// The mutable marker list for [dayFolder]: the seeded [_pairs] list if
  /// present, else a one-element list wrapping the single [_days] record under
  /// a synthetic marker name (lazily promoted into [_pairs] so a note write /
  /// delete mutates the same list a subsequent read observes). Null when the
  /// folder was never seeded.
  List<FakePair>? _markersFor(String dayFolder) {
    final existing = _pairs[dayFolder];
    if (existing != null) {
      return existing;
    }
    final raw = _days[dayFolder];
    if (raw == null) {
      return null;
    }
    final promoted = <FakePair>[FakePair(_syntheticMarker(raw), raw)];
    _pairs[dayFolder] = promoted;
    return promoted;
  }

  /// Parses [pair] into a [DayEntry], isolating a corrupt marker to unknown
  /// (entry null), mirroring [readEntryForDay]'s per-record isolation.
  DayEntry _toDayEntry(String dayFolder, FakePair pair) {
    final raw = pair.raw;
    if (identical(raw, corruptEntryJson) || raw['_corrupt'] == true) {
      return DayEntry(dayFolder, DayState.unknown, null, entryFile: pair.file);
    }
    try {
      final parsed = entryJsonParse(raw);
      return DayEntry(
        dayFolder,
        classifyDayState(parsed),
        parsed,
        entryFile: pair.file,
      );
    } on FormatException {
      return DayEntry(dayFolder, DayState.unknown, null, entryFile: pair.file);
    }
  }

  @override
  Future<List<String>> listDays() async {
    final keys = <String>{..._days.keys, ..._pairs.keys}.toList()..sort();
    return keys;
  }

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) async {
    final markers = _markersFor(dayFolder);
    if (markers == null) {
      // A folder that was never seeded/listed is a programming error, kept
      // distinct from corrupt content (which classifies to unknown, below).
      throw StateError('unknown day folder: $dayFolder');
    }
    // D028 representative selection across the day's markers, mirroring the
    // real adapter: prefer the most-recent (descending name) REAL capture, else
    // most-recent parseable record, else unknown.
    final sorted = [...markers]..sort((a, b) => b.file.compareTo(a.file));
    DayEntry? fallback;
    for (final pair in sorted) {
      final entry = _toDayEntry(dayFolder, pair);
      if (entry.state == DayState.hasPhoto) {
        return entry;
      }
      if (entry.state != DayState.unknown) {
        fallback ??= entry;
      }
    }
    // Preserve the original entryFile of the representative when falling back,
    // else surface unknown with the most-recent marker name (or none).
    return fallback ??
        DayEntry(
          dayFolder,
          DayState.unknown,
          null,
          entryFile: sorted.isEmpty ? '' : sorted.first.file,
        );
  }

  @override
  Future<List<DayEntry>> readEntriesForDay(String dayFolder) async {
    final markers = _markersFor(dayFolder);
    if (markers == null) {
      throw StateError('unknown day folder: $dayFolder');
    }
    // Newest-first, corrupt markers skipped (absent from the list).
    final sorted = [...markers]..sort((a, b) => b.file.compareTo(a.file));
    return <DayEntry>[
      for (final pair in sorted)
        if (_toDayEntry(dayFolder, pair) case final e when e.entry != null) e,
    ];
  }

  @override
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  ) async {
    final markers = _markersFor(dayFolder);
    if (markers == null) {
      throw StateError('unknown day folder: $dayFolder');
    }
    final index = markers.indexWhere((p) => p.file == entryFile);
    if (index < 0) {
      throw StateError('unknown entry marker: $dayFolder/$entryFile');
    }
    // Additive fill of only this marker's note slot (no in-place mutation), so
    // a follow-up read of this pair observes the note while the rest of the
    // pairs are untouched. Mirrors the real adapter's per-marker seam.
    markers[index] =
        FakePair(entryFile, entryJsonWithNote(markers[index].raw, note));
  }

  @override
  Future<void> deleteEntry(String dayFolder, String entryFile) async {
    final markers = _markersFor(dayFolder);
    if (markers == null) {
      throw StateError('unknown day folder: $dayFolder');
    }
    // Idempotent: removing an already-absent marker is a no-op. The VM fake has
    // no separate frame files to drop (frameBytes is keyed independently); the
    // real adapter deletes the marker AND its frame photos.
    markers.removeWhere((p) => p.file == entryFile);
    // Keep the legacy single-record map coherent for any reader that still
    // consults _days directly: drop the day's record once no markers remain.
    if (markers.isEmpty) {
      _days.remove(dayFolder);
    }
  }

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) async {
    // Back-compat single-note write: select the D028 representative and write
    // onto its marker via the per-capture path, so old call sites keep working.
    final representative = await readEntryForDay(dayFolder);
    await writeNoteForCapture(dayFolder, representative.entryFile, note);
  }

  @override
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName) async {
    // Returns the seeded bytes, or null when the (dayFolder, fileName) pair was
    // never seeded — the VM-level mirror of the real adapter's missing/unread-
    // able frame returning null, so S04 can prove the placeholder path without
    // hardware. Does not throw on an unknown day folder: a missing frame is a
    // neutral placeholder regardless of whether the folder is seeded.
    return _frameBytes[dayFolder]?[fileName];
  }

  @override
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  }) async {
    // Returns the seeded frame bytes unchanged: the bytes are VM fixtures, not
    // real JPEGs, so there is nothing to downscale — the real downscale is
    // proven separately in jpeg_thumbnail_test.dart. null when unseeded,
    // mirroring readFrameBytes' missing-frame placeholder path.
    return _frameBytes[dayFolder]?[fileName];
  }
}

/// An [EntryReader] test double that can be forced to throw on its write and
/// byte-read paths, wrapping an inner [FakeEntryReader].
///
/// [FakeEntryReader] always succeeds, but S04's detail view must prove its
/// NEUTRAL save-failed banner (a forced [writeNoteForDay] failure) and its
/// placeholder-on-error path distinctly from the placeholder-on-missing path.
/// This double delegates the read/list contract to [inner] and throws a
/// [StateError] from [writeNoteForDay] when [throwOnWrite] is set and from
/// [readFrameBytes] when [throwOnReadBytes] is set, so a widget test can drive
/// each failure boundary deterministically.
class ThrowingEntryReader implements EntryReader {
  /// Wraps [inner], throwing from [writeNoteForDay] when [throwOnWrite] and
  /// from [readFrameBytes] when [throwOnReadBytes].
  ThrowingEntryReader(
    this.inner, {
    this.throwOnWrite = false,
    this.throwOnReadBytes = false,
    this.throwOnDelete = false,
  });

  /// The delegate that backs listDays/readEntryForDay and the non-throwing legs
  /// of writeNoteForDay/readFrameBytes.
  final FakeEntryReader inner;

  /// When true, the note-write paths throw instead of delegating — forces S04's
  /// neutral save-failed state.
  final bool throwOnWrite;

  /// When true, [readFrameBytes] throws instead of delegating — exercises the
  /// detail view's placeholder-on-read-failure path.
  final bool throwOnReadBytes;

  /// When true, [deleteEntry] throws instead of delegating — exercises the
  /// capture-flow delete/retake failure path (M005 UAT round 3).
  final bool throwOnDelete;

  @override
  Future<List<String>> listDays() => inner.listDays();

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) =>
      inner.readEntryForDay(dayFolder);

  @override
  Future<List<DayEntry>> readEntriesForDay(String dayFolder) =>
      inner.readEntriesForDay(dayFolder);

  @override
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  ) async {
    if (throwOnWrite) {
      throw StateError('forced write failure for $dayFolder/$entryFile');
    }
    return inner.writeNoteForCapture(dayFolder, entryFile, note);
  }

  @override
  Future<void> deleteEntry(String dayFolder, String entryFile) async {
    if (throwOnDelete) {
      throw StateError('forced delete failure for $dayFolder/$entryFile');
    }
    return inner.deleteEntry(dayFolder, entryFile);
  }

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) async {
    if (throwOnWrite) {
      throw StateError('forced write failure for $dayFolder');
    }
    return inner.writeNoteForDay(dayFolder, note);
  }

  @override
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName) async {
    if (throwOnReadBytes) {
      throw StateError('forced frame-read failure for $dayFolder/$fileName');
    }
    return inner.readFrameBytes(dayFolder, fileName);
  }

  @override
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  }) async {
    // Shares the byte-read failure boundary with readFrameBytes: a thumbnail is
    // read through the same SAF leg, so throwOnReadBytes forces both, letting a
    // widget test drive the thumbnail-read failure path deterministically.
    if (throwOnReadBytes) {
      throw StateError('forced frame-read failure for $dayFolder/$fileName');
    }
    return inner.readThumbnailBytes(dayFolder, fileName, maxEdge: maxEdge);
  }
}

/// Builds a has-photo raw entry.json map (non-empty frames) from [record].
Map<String, dynamic> fakeHasPhotoDay(CaptureRecord record) =>
    entryJsonFromRecord(record);

/// Builds an unanswered raw entry.json map (empty frames + missed:true) for a
/// prompt planned at [plannedAt].
Map<String, dynamic> fakeUnansweredDay(DateTime plannedAt) =>
    entryJsonMissed(plannedAt);

/// Builds a no-photo raw entry.json map: a valid schemaVersion-1 record with
/// empty frames and no `missed` marker (a day folder with no valid capture).
Map<String, dynamic> fakeNoPhotoDay(DateTime startedAt) => <String, dynamic>{
      'schemaVersion': entryJsonSchemaVersion,
      'captureId': 'no-photo-${startedAt.microsecondsSinceEpoch}',
      'startedAt': startedAt.toUtc().toIso8601String(),
      'frames': <Map<String, dynamic>>[],
      'punctuality': null,
      'note': null,
    };

/// Builds a corrupt raw entry.json map whose `frames` carries an unknown lens
/// token, so `entryJsonParse` throws [FormatException] — exercising the real
/// parse-failure path rather than only the [corruptEntryJson] sentinel.
Map<String, dynamic> fakeCorruptByBadLensDay(DateTime startedAt) =>
    <String, dynamic>{
      'schemaVersion': entryJsonSchemaVersion,
      'captureId': 'corrupt-${startedAt.microsecondsSinceEpoch}',
      'startedAt': startedAt.toUtc().toIso8601String(),
      'frames': <Map<String, dynamic>>[
        <String, dynamic>{
          'lens': 'sideways', // unknown lens token -> FormatException on parse
          'file': '2026-06-04_00-00-00_0000_sideways.jpg',
          'capturedAt': startedAt.toUtc().toIso8601String(),
        },
      ],
      'punctuality': null,
      'note': null,
    };
