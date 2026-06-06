// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:typed_data';

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';
import 'package:zack/features/storage/data/jpeg_thumbnail.dart';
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
        return DayEntry(
          dayFolder,
          classifyDayState(parsed),
          parsed,
          entryFile: marker.name,
        );
      }
      // Empty-frames record (missed / no-photo). Remember the most recent one
      // (first seen, since markers are descending) as the fallback if no real
      // capture turns up.
      mostRecentParseable ??= DayEntry(
        dayFolder,
        classifyDayState(parsed),
        parsed,
        entryFile: marker.name,
      );
    }
    // No non-empty-frames capture: fall back to the most-recent parseable
    // record, or unknown when every candidate failed to parse.
    return mostRecentParseable ?? DayEntry(dayFolder, DayState.unknown, null);
  }

  @override
  Future<List<DayEntry>> readEntriesForDay(String dayFolder) async {
    // Resolve the day dir; an unlisted folder is a programming error (null
    // child), kept visible as a StateError to match readEntryForDay.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }
    final dayDir = await _safUtil.child(treeUri, <String>[dayFolder]);
    if (dayDir == null) {
      throw StateError('unknown day folder: $dayFolder');
    }

    // List every commit marker in the day dir. Newest-first by descending name
    // (== descending chronological for the sortable timestamp prefix), so the
    // detail view's pair list leads with the most recent capture.
    final children = await _safUtil.list(dayDir.uri);
    final markers = [
      for (final child in children)
        if (!child.isDir && child.name.endsWith(_entryJsonSuffix)) child,
    ]..sort((a, b) => b.name.compareTo(a.name));

    // Parse each marker isolated: a corrupt/unreadable marker is SKIPPED (absent
    // from the list) rather than surfaced as an unknown entry, since a corrupt
    // marker has no addressable frames or note for the detail view to show.
    final entries = <DayEntry>[];
    for (final marker in markers) {
      final parsed = await _tryReadEntry(marker.uri);
      if (parsed == null) {
        continue;
      }
      entries.add(
        DayEntry(
          dayFolder,
          classifyDayState(parsed),
          parsed,
          entryFile: marker.name,
        ),
      );
    }
    return entries;
  }

  @override
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  ) async {
    // Resolve the stored tree; its absence is the "no folder picked" state.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // Write reachability (a note write writes), so checkWrite:true (MEM043).
    final reachable =
        await _safUtil.hasPersistedPermission(treeUri, checkWrite: true);
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted write permission for tree $treeUri',
      );
    }

    // Resolve the day dir, then the NAMED marker directly as a child. A null
    // day dir or null marker child is a programming error (the caller passed an
    // entryFile readEntriesForDay never yielded), kept visible as a StateError.
    final dayDir = await _safUtil.child(treeUri, <String>[dayFolder]);
    if (dayDir == null) {
      throw StateError('unknown day folder: $dayFolder');
    }
    final markerChild =
        await _safUtil.child(treeUri, <String>[dayFolder, entryFile]);
    if (markerChild == null) {
      throw StateError('unknown entry marker: $dayFolder/$entryFile');
    }

    // Read the named marker's current bytes, additively fill its note slot, and
    // re-persist over the SAME child name (overwrite). A read failure here is a
    // programming/corruption error on a marker the caller just listed — surface
    // it as the typed write failure rather than silently dropping the note.
    final Map<String, dynamic> current;
    try {
      final bytes = await _safStream.readFileBytes(markerChild.uri);
      current = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } on Object catch (error) {
      throw StorageWriteFailed(
        'failed to read marker $dayFolder/$entryFile for note write: $error',
      );
    }

    final updated = entryJsonWithNote(current, note);
    final outBytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(updated),
    );
    try {
      await _safStream.writeFileBytes(
        dayDir.uri,
        entryFile,
        'application/json',
        Uint8List.fromList(outBytes),
        overwrite: true,
      );
    } on Object catch (error) {
      throw StorageWriteFailed(
        'failed to write note for $dayFolder/$entryFile: $error',
      );
    }
  }

  @override
  Future<void> deleteEntry(String dayFolder, String entryFile) async {
    // Resolve the stored tree; its absence is the "no folder picked" state.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // A delete writes, so checkWrite:true reachability (MEM043).
    final reachable =
        await _safUtil.hasPersistedPermission(treeUri, checkWrite: true);
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted write permission for tree $treeUri',
      );
    }

    // Resolve the named marker; read its frame references so the photos are
    // deleted too (no orphan files after a delete/retake). A missing marker is
    // tolerated as already-deleted (idempotent), not an error.
    final markerChild =
        await _safUtil.child(treeUri, <String>[dayFolder, entryFile]);
    if (markerChild == null) {
      return; // already gone — idempotent delete.
    }

    // Best-effort: collect the marker's frame filenames before deleting it, so
    // the two photos can be removed by name. A parse failure leaves frames
    // empty -- we still delete the marker itself below.
    final frameFiles = <String>[];
    final parsed = await _tryReadEntry(markerChild.uri);
    if (parsed != null) {
      for (final frame in parsed.frames) {
        frameFiles.add(frame.file);
      }
    }

    // Delete each frame photo, then the commit marker. Each delete is isolated:
    // an already-absent file (a partial prior delete) does not abort the rest,
    // so the operation converges on "this pair's files are gone" idempotently.
    for (final fileName in frameFiles) {
      final frameChild =
          await _safUtil.child(treeUri, <String>[dayFolder, fileName]);
      if (frameChild != null) {
        try {
          await _safUtil.delete(frameChild.uri, false);
        } on Object {
          // Tolerate a failed individual frame delete (best effort).
        }
      }
    }
    try {
      await _safUtil.delete(markerChild.uri, false);
    } on Object catch (error) {
      throw StorageWriteFailed(
        'failed to delete marker $dayFolder/$entryFile: $error',
      );
    }
  }

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) async {
    // Resolve the stored tree; its absence is the "no folder picked" state,
    // signalled with the same typed error the write seam uses.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // Verify WRITE reachability before touching the file — a note write
    // performs a write, so checkWrite:true (NOT checkRead, MEM043): the correct
    // unreachable signal here is a missing WRITE grant. Translate false to the
    // typed unreachable error so a future agent can localize a revoked-grant
    // fault distinctly from a write I/O fault below.
    final reachable =
        await _safUtil.hasPersistedPermission(treeUri, checkWrite: true);
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted write permission for tree $treeUri',
      );
    }

    // Resolve the day directory under the stored tree. A null child means the
    // folder was never listed / no longer exists — a programming error, kept
    // visible as a StateError to match readEntryForDay and FakeEntryReader.
    final dayDir = await _safUtil.child(treeUri, <String>[dayFolder]);
    if (dayDir == null) {
      throw StateError('unknown day folder: $dayFolder');
    }

    // Select the SAME most-recent commit marker readEntryForDay would render
    // (D028: a real capture wins over a same-day missed marker), so the note is
    // written onto the record the detail view is showing.
    final selected = await _selectMarker(dayDir.uri);
    if (selected == null) {
      // No parseable commit marker to attach a note to — the day has no record
      // (empty/interrupted/corrupt). A programming error from the write path's
      // perspective: the caller is noting a day with no entry to note.
      throw StateError('no writable entry.json for day folder: $dayFolder');
    }

    // Additive fill of the note slot, then re-persist over the SAME child name
    // so the write targets the existing entry.json. overwrite:true is required
    // (D-confirmed): overwrite:false generates a NEW name and would orphan a
    // duplicate entry.json. The map is copied (entryJsonWithNote), never
    // mutated in place. Any writeFileBytes failure becomes the typed write so a
    // write I/O fault is localizable, distinct from the unreachable case above.
    final updated = entryJsonWithNote(selected.map, note);
    final bytes = utf8.encode(
      const JsonEncoder.withIndent('  ').convert(updated),
    );
    try {
      await _safStream.writeFileBytes(
        dayDir.uri,
        selected.name,
        'application/json',
        Uint8List.fromList(bytes),
        overwrite: true,
      );
    } on Object catch (error) {
      throw StorageWriteFailed(
        'failed to write note for $dayFolder/${selected.name}: $error',
      );
    }
  }

  @override
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName) async {
    // Resolve the stored tree; its absence is the "no folder picked" state,
    // signalled with the same typed error the siblings use.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // Resolve the frame file directly as a [dayFolder, fileName] descendant of
    // the tree. A null child means the frame file is absent (never written,
    // partial capture, or a moved/deleted day): return null so the detail view
    // shows a neutral placeholder rather than throwing — a missing frame is not
    // a failure state. This intentionally does NOT throw on an unknown day
    // folder: child() collapses both a missing folder and a missing file to
    // null, and the read-side contract is that any missing/unreadable frame is
    // a placeholder, never a crash.
    final child = await _safUtil.child(treeUri, <String>[dayFolder, fileName]);
    if (child == null) {
      return null;
    }

    // Read the frame's bytes. Any plugin failure (corrupt file, revoked grant,
    // I/O error) is isolated to null here — the real-adapter mirror of
    // _tryReadEntry — so the detail view renders a placeholder and the failure
    // boundary stays inside this adapter, never reaching the plugin-free UI.
    try {
      return await _safStream.readFileBytes(child.uri);
    } on Object {
      return null;
    }
  }

  @override
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  }) async {
    // Reuse the existing SAF byte-read seam: a missing/unreadable frame returns
    // null exactly as readFrameBytes does, so the cell degrades to a neutral
    // placeholder rather than throwing.
    final bytes = await readFrameBytes(dayFolder, fileName);
    if (bytes == null) {
      return null;
    }
    // Downscale via the pure jpeg_thumbnail helper (the second sanctioned
    // package:image importer, D033) — NOT package:image directly, so this read
    // adapter's import surface stays SAF-only and seam_discipline stays green.
    // The helper already degrades a failed downscale to passthrough; the extra
    // try/catch here is belt-and-suspenders so any unexpected throw still leaves
    // a heavy-but-valid raw frame rather than a crashed cell.
    try {
      return downscaleJpegToThumbnail(bytes, maxEdge: maxEdge);
    } on Object {
      return bytes;
    }
  }

  /// Selects the most-recent commit marker for the day dir at [dayDirUri] using
  /// the same D028 rule as [readEntryForDay] — real-capture-wins, else the
  /// most-recent parseable record — and returns its on-disk child name
  /// alongside the decoded raw map (as a [_SelectedMarker]), or null when no
  /// candidate parses.
  ///
  /// Sharing this selection with [readEntryForDay]'s semantics guarantees a
  /// note is written onto the SAME record the detail view renders, so the write
  /// target never drifts from the read target.
  Future<_SelectedMarker?> _selectMarker(String dayDirUri) async {
    final children = await _safUtil.list(dayDirUri);
    final markers = [
      for (final child in children)
        if (!child.isDir && child.name.endsWith(_entryJsonSuffix)) child,
    ];
    if (markers.isEmpty) {
      return null;
    }
    // Descending name == descending chronological; prefer the first real
    // (non-empty frames) capture, else fall back to the most-recent parseable.
    markers.sort((a, b) => b.name.compareTo(a.name));
    _SelectedMarker? fallback;
    for (final marker in markers) {
      final map = await _tryReadRaw(marker.uri);
      if (map == null) {
        continue; // corrupt/unreadable candidate — skip, stay isolated.
      }
      final parsed = _tryParse(map);
      if (parsed != null && parsed.frames.isNotEmpty) {
        return _SelectedMarker(marker.name, map);
      }
      fallback ??= _SelectedMarker(marker.name, map);
    }
    return fallback;
  }

  /// Reads and decodes one entry.json candidate at [uri] into its raw JSON map,
  /// returning null on any read/decode failure (so the caller skips it).
  Future<Map<String, dynamic>?> _tryReadRaw(String uri) async {
    try {
      final bytes = await _safStream.readFileBytes(uri);
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  /// Parses [map] into [EntryJsonData], returning null on any parse failure.
  EntryJsonData? _tryParse(Map<String, dynamic> map) {
    try {
      return entryJsonParse(map);
    } on Object {
      return null;
    }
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

/// The commit marker [RealEntryReader.writeNoteForDay] selected to attach a
/// note to: its on-disk child [name] (reused as the write target so overwrite
/// hits the existing file) and the decoded raw entry.json [map] the additive
/// note fill is applied to.
class _SelectedMarker {
  const _SelectedMarker(this.name, this.map);

  /// The selected entry.json child filename under the day dir.
  final String name;

  /// The decoded raw entry.json map of the selected marker.
  final Map<String, dynamic> map;
}
