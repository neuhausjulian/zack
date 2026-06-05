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
  FakeEntryReader(
    Map<String, Map<String, dynamic>> days, {
    Map<String, Map<String, Uint8List>>? frameBytes,
  })  : _days = Map<String, Map<String, dynamic>>.from(days),
        _frameBytes = frameBytes ?? const <String, Map<String, Uint8List>>{};

  final Map<String, Map<String, dynamic>> _days;
  final Map<String, Map<String, Uint8List>> _frameBytes;

  @override
  Future<List<String>> listDays() async {
    final keys = _days.keys.toList()..sort();
    return keys;
  }

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) async {
    final raw = _days[dayFolder];
    if (raw == null) {
      // A folder that was never seeded/listed is a programming error, kept
      // distinct from corrupt content (which classifies to unknown, below).
      throw StateError('unknown day folder: $dayFolder');
    }
    if (identical(raw, corruptEntryJson) || raw['_corrupt'] == true) {
      return DayEntry(dayFolder, DayState.unknown, null);
    }
    try {
      final parsed = entryJsonParse(raw);
      return DayEntry(dayFolder, classifyDayState(parsed), parsed);
    } on FormatException {
      // A parse failure (e.g. an unknown lens token) is isolated to this one
      // day rather than aborting the list.
      return DayEntry(dayFolder, DayState.unknown, null);
    }
  }

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) async {
    final raw = _days[dayFolder];
    if (raw == null) {
      // An unlisted folder is a programming error, matching readEntryForDay.
      throw StateError('unknown day folder: $dayFolder');
    }
    // Additive read-modify-write of the note slot: fill only `note` via the
    // production helper (no in-place mutation) and store the result back, so a
    // follow-up readEntryForDay / entryJsonNote observes the written note while
    // the rest of the record is untouched. Mirrors the real adapter's seam.
    _days[dayFolder] = entryJsonWithNote(raw, note);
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
  });

  /// The delegate that backs listDays/readEntryForDay and the non-throwing legs
  /// of writeNoteForDay/readFrameBytes.
  final FakeEntryReader inner;

  /// When true, [writeNoteForDay] throws instead of delegating — forces S04's
  /// neutral save-failed state.
  final bool throwOnWrite;

  /// When true, [readFrameBytes] throws instead of delegating — exercises the
  /// detail view's placeholder-on-read-failure path.
  final bool throwOnReadBytes;

  @override
  Future<List<String>> listDays() => inner.listDays();

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) =>
      inner.readEntryForDay(dayFolder);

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
