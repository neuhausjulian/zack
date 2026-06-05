// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

part 'day_detail_controller.g.dart';

/// One capture-pair resolved into the detail view's read model: the parsed
/// entry plus both frames' real bytes (resolved by lens) and that pair's note.
///
/// Plain immutable value (freezed-free, mirroring [DayEntry] / [EntryJsonData])
/// so the detail-view contract stays readable on a fake without codegen.
///
/// A day may hold SEVERAL pairs (M005 UAT round 3): each capture writes its own
/// `..._entry.json` commit marker, so the detail screen shows one
/// [DayDetailView] per pair in a scrollable list. [entryFile] is that pair's
/// marker name, used to address its per-pair note write
/// ([EntryReader.writeNoteForCapture]).
///
/// [backBytes] / [frontBytes] are the raw JPEG bytes of each lens's frame, or
/// null when that frame is missing/unreadable (the read-side
/// [EntryReader.readFrameBytes] returns null on a missing frame) — a null lens
/// surfaces the missing-frame condition as a neutral placeholder in the PiP
/// flip-card rather than an exception. Both are null for any non-`hasPhoto`
/// pair (no flip-card, only the neutral panel + note editor).
///
/// [note] is the pair's current free-text note (via [entryJsonNote]) or null
/// when none has been written yet — the value the editor seeds from before
/// writing back through [EntryReader.writeNoteForCapture].
class DayDetailView {
  /// Creates the resolved detail view for [entry], carrying its [entryFile]
  /// marker name, the per-lens frame [backBytes] / [frontBytes] (null when
  /// missing), and the current [note].
  const DayDetailView({
    required this.entry,
    required this.entryFile,
    required this.backBytes,
    required this.frontBytes,
    required this.note,
  });

  /// The resolved pair record (state + parsed entry.json, parsed entry null
  /// when the record was corrupt / [DayState.unknown]).
  final DayEntry entry;

  /// The on-disk commit-marker filename this pair was read from, used to
  /// address this pair's per-pair note write
  /// ([EntryReader.writeNoteForCapture]).
  final String entryFile;

  /// The back-lens frame's raw bytes, or null when the frame is missing or
  /// unreadable (the missing-frame placeholder path), or for a non-has-photo
  /// pair.
  final Uint8List? backBytes;

  /// The front-lens frame's raw bytes, or null when the frame is missing or
  /// unreadable (the missing-frame placeholder path), or for a non-has-photo
  /// pair.
  final Uint8List? frontBytes;

  /// This pair's current note, or null when none has been written yet.
  final String? note;
}

/// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
/// by fanning the read seam across EVERY parseable capture-pair plus each
/// pair's frame bytes.
///
/// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
/// get every pair newest-first, and for each has-photo pair fans
/// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
/// lens so the detail view can place the back/front frames in that pair's PiP
/// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
/// byte slots: only the neutral panel + its note editor render for it.
///
/// A frame whose bytes come back null (missing/unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of the reader's corrupt-isolation.
///
/// An empty list means the day has no parseable pair at all (an interrupted or
/// fully-corrupt day): the detail screen shows a single neutral no-photo panel
/// with no note editor, since there is no marker to attach a note to.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.
@riverpod
Future<List<DayDetailView>> dayDetail(Ref ref, String dayFolder) async {
  final reader = ref.watch(entryReaderProvider);
  final entries = await reader.readEntriesForDay(dayFolder);

  // Resolve each pair's bytes in parallel, preserving the newest-first order.
  return Future.wait(
    entries.map((entry) => _resolvePair(reader, dayFolder, entry)),
  );
}

/// Resolves one [DayEntry] into a [DayDetailView]: for a has-photo pair, fans
/// the frame-byte reads by lens; for any other state, leaves both byte slots
/// null. The note is read off the pair's own parsed record.
Future<DayDetailView> _resolvePair(
  EntryReader reader,
  String dayFolder,
  DayEntry entry,
) async {
  if (entry.state != DayState.hasPhoto) {
    return DayDetailView(
      entry: entry,
      entryFile: entry.entryFile,
      backBytes: null,
      frontBytes: null,
      note: _noteOf(entry),
    );
  }

  // hasPhoto implies a parsed entry with non-empty frames (classifyDayState).
  final frames = entry.entry!.frames;
  Uint8List? backBytes;
  Uint8List? frontBytes;
  await Future.wait(
    frames.map((frame) async {
      final bytes = await reader.readFrameBytes(dayFolder, frame.file);
      switch (frame.lens) {
        case CameraLens.back:
          backBytes = bytes;
        case CameraLens.front:
          frontBytes = bytes;
      }
    }),
  );

  return DayDetailView(
    entry: entry,
    entryFile: entry.entryFile,
    backBytes: backBytes,
    frontBytes: frontBytes,
    note: _noteOf(entry),
  );
}

/// The current note for [entry] via [entryJsonNote], or null when the record is
/// corrupt (no parsed entry) or no note has been written yet.
String? _noteOf(DayEntry entry) {
  final parsed = entry.entry;
  if (parsed == null) {
    return null;
  }
  return entryJsonNote(parsed);
}
