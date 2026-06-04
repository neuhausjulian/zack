// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';
import 'package:zack/features/storage/data/picked_tree_store.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

/// The per-capture entry.json commit-marker suffix.
///
/// `readEntryForDay` selects the day's record(s) by matching children whose
/// name ends with this suffix (see `entryJsonFileName`:
/// `YYYY-MM-DD_HH-MM-SS_±HHMM_entry.json`). The photos in the same folder end
/// in `_back.jpg`/`_front.jpg`, so this suffix unambiguously picks commit
/// markers only.
const String _entryJsonSuffix = '_entry.json';

/// Matches the YYYY-MM-DD day-folder shape (e.g. `2026-06-04`).
///
/// A user-picked SAF tree may hold unrelated directories and files; only
/// children whose name is exactly this shape are treated as day folders, so a
/// stray folder never becomes a phantom diary day.
final RegExp _dayFolderShape = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// The production [EntryReader] adapter over `saf_util` + `saf_stream`.
///
/// Read-side sibling of `RealEntryRepository` (MEM079): this is the ONLY new
/// app file permitted to import the SAF read APIs (`saf_util` list/child/stat,
/// `saf_stream` readFileBytes), the boundary where SAF document-tree listing
/// and plugin read failures are translated into the project-owned [EntryReader]
/// seam, so the calendar (S03) and detail (S04) views stay plugin-free. The
/// seam_discipline_test asserts this confinement.
///
/// It mirrors `FakeEntryReader`'s sequence: resolve the stored tree, verify
/// read reachability, list the YYYY-MM-DD day folders (per-day isolation lands
/// in `readEntryForDay` in T02). Reachability uses `checkRead` — NOT
/// `checkWrite` (MEM043): the read path's correct unreachable signal is a
/// missing read grant, whereas the write adapter passes `checkWrite:true`
/// precisely because it writes. The contract is proven on the fake and on this
/// adapter under the VM (via a fake platform interface); the real device legs
/// are proven on-device at S05 UAT (D006/MEM006: analyze-only in CI).
class RealEntryReader implements EntryReader {
  /// Creates the production reader from the `store` that durably remembers the
  /// picked tree URI and the [safUtil]/[safStream] plugin handles.
  ///
  /// [safUtil] and [safStream] default to fresh real handles for production;
  /// they are injectable so the adapter stays unit-constructable — a test
  /// installs fake `SafUtilPlatform`/`SafStreamPlatform` instances and passes
  /// real handles that delegate to them. Constructor mirrors
  /// `RealEntryRepository` exactly.
  RealEntryReader(
    this._store, {
    SafUtil? safUtil,
    SafStream? safStream,
  })  : _safUtil = safUtil ?? SafUtil(),
        _safStream = safStream ?? SafStream();

  final PickedTreeStore _store;
  final SafUtil _safUtil;
  final SafStream _safStream;

  @override
  Future<List<String>> listDays() async {
    // Resolve the durably-stored tree URI; its absence is the "no folder
    // picked yet" state S03 maps to a neutral choose-a-folder prompt. Reuse the
    // write seam's typed error so the read side signals the same shape.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // Verify the granted tree is still reachable WITH read access before
    // listing it — the user may have deleted/moved the folder or the OS may
    // have dropped the persisted grant. checkRead (the default), NOT
    // checkWrite: listing only reads.
    final reachable = await _safUtil.hasPersistedPermission(treeUri);
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted read permission for tree $treeUri',
      );
    }

    final children = await _safUtil.list(treeUri);
    // Keep only real day folders: directories whose name is exactly YYYY-MM-DD.
    // A non-day directory or a file (e.g. a stray .nomedia) is ignored rather
    // than surfaced as a phantom day. Sort ascending — lexical order equals
    // chronological order for this shape, per the EntryReader port contract.
    final dayFolders = <String>[
      for (final child in children)
        if (child.isDir && _dayFolderShape.hasMatch(child.name)) child.name,
    ]..sort();
    return dayFolders;
  }

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) async {
    // Resolve the day directory under the stored tree. A null child means the
    // folder was never listed / no longer exists: a genuine programming error
    // (the caller passed a day listDays() did not yield), kept visible as a
    // StateError to match FakeEntryReader — distinct from corrupt CONTENT,
    // which is isolated to unknown below.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }
    final dayDir = await _safUtil.child(treeUri, <String>[dayFolder]);
    if (dayDir == null) {
      throw StateError('unknown day folder: $dayFolder');
    }

    // Collect the day's commit markers. A capture writes
    // `..._entry.json` last; a day folder may hold several (multiple same-day
    // captures, or a missed marker plus a later real capture — D028). A folder
    // with no marker at all is an empty/interrupted day: isolated to unknown,
    // never thrown.
    final children = await _safUtil.list(dayDir.uri);
    // Element type is inferred from list()'s return (SafDocumentFile) rather
    // than named, so this file imports only the saf_util barrel — never the
    // platform-interface path — keeping the seam surface minimal.
    final markers = [
      for (final child in children)
        if (!child.isDir && child.name.endsWith(_entryJsonSuffix)) child,
    ];
    if (markers.isEmpty) {
      return DayEntry(dayFolder, DayState.unknown, null);
    }

    // D028 selection: prefer the most-recent REAL capture. Names share the
    // sortable `YYYY-MM-DD_HH-MM-SS_±HHMM_entry.json` prefix, so descending
    // lexical order is descending chronological order. Read most-recent-first;
    // return the first whose parsed frames are non-empty (a real capture wins
    // over a same-day missed marker regardless of which was written later).
    // Each candidate's read+decode+parse is isolated: any failure (missing
    // bytes, non-JSON, FormatException, bad cast) skips that one candidate
    // rather than aborting the day. If none parse, the day is unknown.
    markers.sort((a, b) => b.name.compareTo(a.name));
    DayEntry? mostRecentParseable;
    for (final marker in markers) {
      final parsed = await _tryReadEntry(marker.uri);
      if (parsed == null) {
        continue; // corrupt/unreadable candidate — skip, stay isolated.
      }
      if (parsed.frames.isNotEmpty) {
        // A real capture: best possible match, return immediately.
        return DayEntry(dayFolder, classifyDayState(parsed), parsed);
      }
      // Empty-frames record (missed / no-photo). Remember the most recent one
      // (first seen, since markers are descending) as the fallback if no real
      // capture turns up.
      mostRecentParseable ??= DayEntry(
        dayFolder,
        classifyDayState(parsed),
        parsed,
      );
    }
    // No non-empty-frames capture: fall back to the most-recent parseable
    // record, or unknown when every candidate failed to parse.
    return mostRecentParseable ?? DayEntry(dayFolder, DayState.unknown, null);
  }

  /// Reads and parses one entry.json candidate at [uri], returning the parsed
  /// record or null on ANY read/decode/parse failure.
  ///
  /// Corrupt-isolation boundary: a missing file, non-JSON bytes, a non-object
  /// top-level, a [FormatException] from an unknown lens, or a type-cast
  /// failure from [entryJsonParse] all collapse to null so the caller skips
  /// this candidate without aborting the day or the surrounding list. This is
  /// the real-adapter mirror of FakeEntryReader's per-day try/catch.
  Future<EntryJsonData?> _tryReadEntry(String uri) async {
    try {
      final bytes = await _safStream.readFileBytes(uri);
      final decoded = jsonDecode(utf8.decode(bytes));
      return entryJsonParse(decoded as Map<String, dynamic>);
    } on Object {
      // Deliberately broad: the contract is that no single corrupt day can
      // surface as a thrown error to the calendar. The neutral unknown cell is
      // the user-facing signal; per-file fault localization (which day, which
      // marker) is left to S05 on-device diagnostics, not a VM log here.
      return null;
    }
  }
}
