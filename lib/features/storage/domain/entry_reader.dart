// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:zack/features/storage/domain/entry_json.dart';

/// How a day folder reads to the diary, derived purely from its entry.json.
///
/// None of these are failure or blame states in the UI: a missed prompt is not
/// the user's fault, an unparseable record is not the user's fault, and an
/// empty day is simply an empty day. S03's calendar renders each as a neutral,
/// localizable cell — there is no "bad day" cell.
///
/// - [hasPhoto]: the entry.json parsed and carries non-empty frames (a real
///   back+front capture).
/// - [noPhoto]: the entry.json parsed with empty frames and `missed != true`
///   (a day folder with no valid capture — e.g. a folder whose only capture was
///   interrupted before the commit marker, leaving an empty-frames record).
/// - [unanswered]: the entry.json parsed with empty frames AND `missed == true`
///   (a scheduled prompt that rolled over unanswered, written by
///   `entryJsonMissed`).
/// - [unknown]: the entry.json could not be parsed (corrupt). The day is still
///   listed and rendered neutrally rather than aborting the list; the parse
///   failure is isolated to this one cell.
enum DayState {
  /// The entry.json parsed with non-empty frames (a real back+front capture).
  hasPhoto,

  /// The entry.json parsed with empty frames and `missed != true` — a day
  /// folder with no valid capture. Neutral, not a failure state.
  noPhoto,

  /// The entry.json parsed with empty frames AND `missed == true` — a scheduled
  /// prompt that rolled over unanswered. Neutral, not a blame state.
  unanswered,

  /// The entry.json could not be parsed (corrupt); the day is still listed and
  /// rendered neutrally, isolating the parse failure to this one cell.
  unknown,
}

/// Classifies parsed entry [data] into its [DayState].
///
/// Pure decision function — the single source of truth both the fake and the
/// real S02 adapter reuse so classification cannot drift between them:
/// - null (the entry.json was corrupt/unparseable) -> [DayState.unknown];
/// - non-empty frames -> [DayState.hasPhoto];
/// - `missed == true` (with empty frames) -> [DayState.unanswered];
/// - otherwise (empty frames, not missed) -> [DayState.noPhoto].
DayState classifyDayState(EntryJsonData? data) {
  if (data == null) {
    return DayState.unknown;
  }
  if (data.frames.isNotEmpty) {
    return DayState.hasPhoto;
  }
  if (data.missed) {
    return DayState.unanswered;
  }
  return DayState.noPhoto;
}

/// One day folder resolved into the diary's read model.
///
/// Plain immutable value (freezed-free, mirroring PersistedEntry) so the
/// read-side contract stays readable on a fake without codegen. [entry] is null
/// exactly when [state] is [DayState.unknown] (the entry.json could not be
/// parsed); otherwise it holds the parsed record the calendar and detail views
/// render.
class DayEntry {
  /// Creates the resolved day for [dayFolder] in [state], carrying the parsed
  /// [entry] (null when [state] is [DayState.unknown]) and the on-disk
  /// [entryFile] commit-marker name this record was read from (empty when the
  /// record has no addressable marker -- an unknown day with no parseable
  /// marker, or a fake seeded without a marker name).
  const DayEntry(
    this.dayFolder,
    this.state,
    this.entry, {
    this.entryFile = '',
  });

  /// The YYYY-MM-DD day-folder name this entry describes.
  final String dayFolder;

  /// How this day reads to the diary (has-photo / no-photo / unanswered /
  /// unknown).
  final DayState state;

  /// The parsed entry.json, or null when the record was corrupt
  /// ([DayState.unknown]).
  final EntryJsonData? entry;

  /// The on-disk `..._entry.json` commit-marker filename this record was read
  /// from. Used to address a SPECIFIC capture-pair's note write
  /// ([EntryReader.writeNoteForCapture]) or delete ([EntryReader.deleteEntry])
  /// when a day holds several pairs (M005 UAT round 3). Empty when the record
  /// has no addressable marker (an unknown day, or a fake seeded without one).
  final String entryFile;
}

/// The app-level port the diary uses to read and list persisted entries.
///
/// Project-owned read seam mirroring EntryRepository's write port
/// (D009/MEM020): it imports no SAF/plugin package and no `dart:io`, so the
/// calendar (S03) and detail (S04) views stay plugin-free and are proven on a
/// FakeEntryReader under the VM before the real adapter exists. The real SAF
/// adapter lands in S02, implements this interface on top of saf_util/saf_stream,
/// and translates plugin failures into neutral states at the adapter boundary.
///
/// Kept as a type (not top-level functions) so the fake and the real adapter
/// each provide their own implementation of the list + read contract.
abstract interface class EntryReader {
  /// Lists the YYYY-MM-DD day-folder names in ascending chronological order.
  ///
  /// Ordering is part of the contract: the diary renders days oldest-to-newest,
  /// so the adapter sorts folder names (which sort lexically the same as
  /// chronologically for the YYYY-MM-DD shape) before returning.
  Future<List<String>> listDays();

  /// Reads and classifies the entry.json in [dayFolder] into a [DayEntry].
  ///
  /// A corrupt/unparseable entry.json is isolated to [DayState.unknown]
  /// (entry: null) rather than throwing, so one bad day does not abort the list
  /// or crash the calendar — the diary still shows every other day. A genuinely
  /// unknown folder (never listed) is a programming error and may throw.
  Future<DayEntry> readEntryForDay(String dayFolder);

  /// Reads EVERY parseable capture-pair in [dayFolder], newest-first.
  ///
  /// Where [readEntryForDay] collapses a day to one representative record
  /// (D028, for the calendar's single state/thumbnail per cell), the detail
  /// view (M005 UAT round 3) shows ALL of a day's pairs as a scrollable list.
  /// This returns one [DayEntry] per `..._entry.json` commit marker, sorted by
  /// marker name descending (newest capture first), each carrying its own
  /// [DayEntry.entryFile] so the detail view can address that specific pair's
  /// note write / delete.
  ///
  /// A corrupt/unparseable marker is SKIPPED rather than surfaced as an unknown
  /// entry -- a corrupt marker has no addressable frames or note slot, so it is
  /// simply absent from the list, isolating the parse failure without aborting
  /// the others. A day with no parseable marker returns an empty list. A
  /// genuinely unknown folder (never listed) is a programming error and may
  /// throw, matching [readEntryForDay].
  Future<List<DayEntry>> readEntriesForDay(String dayFolder);

  /// Writes [note] onto the SPECIFIC capture-pair identified by [entryFile]
  /// under [dayFolder] (M005 UAT round 3: one note per pair).
  ///
  /// Additive read-modify-write of that marker's note slot: reads the named
  /// `..._entry.json`, fills only its `note` slot via `entryJsonWithNote`, and
  /// re-persists over the SAME child name (overwrite). schemaVersion stays 1
  /// and every other field is untouched, so a subsequent read of that pair
  /// observes the note while the rest round-trips unchanged. A missing/unlisted
  /// folder or a missing named marker is a programming error and may throw; the
  /// real adapter translates plugin reach/write failures into typed storage
  /// errors at the boundary.
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  );

  /// Deletes the capture-pair identified by [entryFile] under [dayFolder] from
  /// disk: the `..._entry.json` commit marker AND both of its frame photos
  /// (M005 UAT round 3: the capture-flow delete / retake path).
  ///
  /// Ordering is not load-bearing here (this is a destructive delete, not a
  /// commit), but the real adapter best-effort-deletes every file the marker
  /// references plus the marker itself, so no orphan photos linger after
  /// a delete or retake. A missing marker or already-deleted file is tolerated
  /// (idempotent); a genuinely unknown folder may throw, matching the siblings.
  /// The real adapter translates plugin failures into typed storage errors at
  /// the boundary; the port stays plugin-free.
  Future<void> deleteEntry(String dayFolder, String entryFile);

  /// Writes [note] into the day's entry.json note slot (D027).
  ///
  /// Co-located on the read port so S04's detail view writes notes back through
  /// the same seam the calendar reads from. This is an additive
  /// read-modify-write of the note slot: it reads the day's most-recent
  /// entry.json — the SAME record [readEntryForDay] selects (D028) — fills only
  /// its previously-reserved `note` slot via `entryJsonWithNote`, and
  /// re-persists it. schemaVersion stays 1 and every other field (captureId,
  /// startedAt, frames, punctuality, missed) is left untouched, so a subsequent
  /// [readEntryForDay] observes the note while the rest of the record
  /// round-trips unchanged.
  ///
  /// A genuinely unknown folder (never listed) is a programming error and may
  /// throw, matching [readEntryForDay]. The real adapter translates plugin
  /// reach/write failures into typed storage errors at the boundary; the port
  /// itself stays plugin-free.
  Future<void> writeNoteForDay(String dayFolder, String note);

  /// Reads the raw photo-frame bytes for [fileName] under [dayFolder].
  ///
  /// S04's day-detail view renders both real photo frames, but an entry.json
  /// frame carries only a relative SAF document-tree child name
  /// (YYYY-MM-DD_HH-MM-SS_±HHMM_back|front.jpg), not a dart:io path — so the
  /// capture screen's `Image.file(File(path))` pattern cannot be reused on SAF.
  /// This reads the frame's bytes through the same plugin-free seam, and the
  /// real adapter resolves the SAF child and reads its bytes at the boundary.
  ///
  /// Returns null when the frame file is missing or unreadable (corrupt,
  /// revoked grant, partial write), so a missing frame surfaces as a NEUTRAL
  /// placeholder in the detail view rather than a throw — the read-side mirror
  /// of [readEntryForDay]'s corrupt-isolation. A genuinely-unknown [dayFolder]
  /// (one [listDays] never yielded) is a programming error and may throw,
  /// matching [readEntryForDay].
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName);

  /// Reads a downscaled thumbnail of the photo frame [fileName] under
  /// [dayFolder], or null when the frame is missing/unreadable.
  ///
  /// S05's has-photo calendar cell renders a small thumbnail rather than the
  /// full-res frame (R012): a full JPEG per cell is far too heavy across a
  /// many-day tree. This mirrors [readFrameBytes] — it returns null on a
  /// missing/unreadable frame so a cell degrades to a NEUTRAL placeholder, never
  /// a throw — but the data adapter downscales the bytes (longer edge capped at
  /// [maxEdge]) before returning them. The downscale itself is cosmetic: if it
  /// fails the adapter degrades to the raw frame bytes rather than throwing, so
  /// a bad thumbnail stays a quiet cell. A genuinely-unknown [dayFolder] (one
  /// [listDays] never yielded) is a programming error and may throw, matching
  /// [readFrameBytes].
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  });
}
