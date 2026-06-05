// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

part 'day_detail_controller.g.dart';

/// One day folder resolved into the detail view's read model: the parsed entry
/// plus both frames' real bytes (resolved by lens) and the current note.
///
/// Plain immutable value (freezed-free, mirroring [DayEntry] / [EntryJsonData])
/// so the detail-view contract stays readable on a fake without codegen.
///
/// [backBytes] / [frontBytes] are the raw JPEG bytes of each lens's frame, or
/// null when that frame is missing/unreadable (the read-side
/// [EntryReader.readFrameBytes] returns null on a missing frame) — a null lens
/// surfaces the missing-frame condition as a neutral placeholder in the PiP
/// flip-card rather than an exception. Both are null for any non-[DayState]
/// `hasPhoto` day (no flip-card, only the neutral panel + note editor).
///
/// [note] is the day's current free-text note (via [entryJsonNote]) or null
/// when none has been written yet — the value the detail view's editor seeds
/// from before writing back through [EntryReader.writeNoteForDay].
class DayDetailView {
  /// Creates the resolved detail view for [entry], carrying the per-lens frame
  /// [backBytes] / [frontBytes] (null when missing) and the current [note].
  const DayDetailView({
    required this.entry,
    required this.backBytes,
    required this.frontBytes,
    required this.note,
  });

  /// The resolved day record (state + parsed entry.json, parsed entry null when
  /// the record was corrupt / [DayState.unknown]).
  final DayEntry entry;

  /// The back-lens frame's raw bytes, or null when the frame is missing or
  /// unreadable (the missing-frame placeholder path), or for a non-has-photo
  /// day.
  final Uint8List? backBytes;

  /// The front-lens frame's raw bytes, or null when the frame is missing or
  /// unreadable (the missing-frame placeholder path), or for a non-has-photo
  /// day.
  final Uint8List? frontBytes;

  /// The day's current note, or null when none has been written yet.
  final String? note;
}

/// Resolves one day folder into a [DayDetailView] by fanning the read seam
/// across that day's parsed entry plus both frames' real bytes.
///
/// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
/// folder instead of month: reads [entryReaderProvider], calls
/// [EntryReader.readEntryForDay] once, and — only when the day is
/// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
/// frames, resolving each frame to its lens so the detail view can place the
/// back and front frames in the PiP flip-card.
///
/// A frame whose bytes come back null (missing / unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
/// any
/// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
/// stay null: there is no flip-card, only the neutral panel and the note
/// editor.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.
@riverpod
Future<DayDetailView> dayDetail(Ref ref, String dayFolder) async {
  final reader = ref.watch(entryReaderProvider);
  final entry = await reader.readEntryForDay(dayFolder);

  // Non-has-photo days (no-photo / unanswered / unknown) carry no frames to
  // render: both lens byte slots stay null and the detail view shows only the
  // neutral panel + note editor.
  if (entry.state != DayState.hasPhoto) {
    return DayDetailView(
      entry: entry,
      backBytes: null,
      frontBytes: null,
      note: _noteOf(entry),
    );
  }

  // hasPhoto implies a parsed entry with non-empty frames (classifyDayState).
  final frames = entry.entry!.frames;

  // Fan readFrameBytes across the entry's frames, resolving each to its lens.
  // A missing/unreadable frame reads back null, which lands in the view-model
  // as a null lens slot (the neutral placeholder), so the day still renders.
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
