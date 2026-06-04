// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';
import 'package:zack/features/storage/data/picked_tree_store.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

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
  // ignore: unused_field — read by readEntryForDay/writeNoteForDay in T02/T03.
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
    // Filled in T02 (real read + classify + per-day corrupt isolation).
    throw UnimplementedError('readEntryForDay lands in T02');
  }
}
