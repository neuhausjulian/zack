// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:saf_stream/saf_stream.dart';
import 'package:saf_util/saf_util.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/data/geo_exif_embed.dart';
import 'package:zack/features/storage/data/geo_exif_strip.dart';
import 'package:zack/features/storage/data/picked_tree_store.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// The production [EntryRepository] adapter over `saf_util` + `saf_stream`.
///
/// This is the ONLY file in the app permitted to import BOTH
/// `package:saf_util` AND `package:saf_stream` (D009/D016; T05 asserts the
/// boundary, mirroring `RealCameraPlatform` and `geo_exif_strip`): it is where
/// the SAF document-tree write target and plugin write failures are translated
/// into the project-owned [EntryRepository] seam and its typed errors, so the
/// controller, UI, and domain stay plugin-free.
///
/// It mirrors `FakeEntryRepository`'s persist sequence EXACTLY -- resolve the
/// stored tree, verify reachability, mkdirp the YYYY-MM-DD day folder, write
/// the timestamp-named back then front photos (stripping GPS when geo is off),
/// and write entry.json LAST as the commit marker -- but against a real
/// user-picked SAF tree instead of a temp dir. The contract is proven on the
/// fake under the
/// VM; this binding is proven on-device at milestone UAT (D006/MEM006:
/// analyze-only in CI, no emulator).
class RealEntryRepository implements EntryRepository {
  /// Creates the production adapter from the `store` that durably remembers the
  /// picked tree URI and the [safUtil]/[safStream] plugin handles.
  ///
  /// [safUtil] and [safStream] default to fresh real handles for production;
  /// they are injectable so the adapter stays unit-constructable.
  RealEntryRepository(
    this._store, {
    SafUtil? safUtil,
    SafStream? safStream,
  }) : _safUtil = safUtil ?? SafUtil(),
       _safStream = safStream ?? SafStream();

  final PickedTreeStore _store;
  final SafUtil _safUtil;
  final SafStream _safStream;

  @override
  Future<PersistedEntry> persist(
    CaptureRecord record, {
    required bool geoEnabled,
    Punctuality? punctuality,
    GpsFix? fix,
  }) async {
    // Resolve the durably-stored tree URI; its absence is the "no folder
    // picked yet" state S03 maps to a neutral choose-a-folder prompt.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }

    // Verify the granted tree is still reachable WITH write access before
    // touching it -- the user may have deleted/moved the folder or the OS may
    // have dropped the persisted grant. checkWrite:true because this adapter's
    // whole job is to write into the tree.
    final reachable = await _safUtil.hasPersistedPermission(
      treeUri,
      checkWrite: true,
    );
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted write permission for tree $treeUri',
      );
    }

    // The YYYY-MM-DD day folder, computed in UTC for timezone-stable on-disk
    // naming -- identical logic to FakeEntryRepository.
    final dayFolder = _dayFolderName(record.startedAt);
    final String dayDirUri;
    try {
      final dayDir = await _safUtil.mkdirp(treeUri, <String>[dayFolder]);
      dayDirUri = dayDir.uri;
    } on Object catch (error) {
      // mkdirp failing means the otherwise-permitted tree cannot be written
      // into (revoked underneath us, storage gone); surface it as unreachable.
      throw StorageFolderUnreachable(
        'failed to create day folder $dayFolder under $treeUri: $error',
      );
    }

    // Photos first, in the record's order (back then front by contract), so an
    // interruption leaves a photo-only folder with no entry.json commit
    // marker. The source path is an app-temp file the camera adapter wrote, a
    // plain dart:io path -- NOT a SAF uri -- so it is read with dart:io File.
    for (final frame in record.frames) {
      final fileName = entryFileName(record.startedAt, frame.lens);
      final sourceBytes = await File(frame.filePath).readAsBytes();
      // Geo ON: embed the fix when present (soft-fallback to the un-tagged
      // source bytes on a missing fix or a GeoEmbedFailed hiccup, so a writer
      // problem never strands the capture). Geo OFF: stripGpsExif throws
      // GeoStripFailed on a strip failure; let it propagate so persist ABORTS
      // rather than leaking a geotagged photo — the asymmetry is by design.
      final outBytes = geoEnabled
          ? (fix == null ? sourceBytes : _embedOrFallback(sourceBytes, fix))
          : stripGpsExif(sourceBytes);
      try {
        await _safStream.writeFileBytes(
          dayDirUri,
          fileName,
          'image/jpeg',
          outBytes,
        );
      } on Object catch (error) {
        // Translate any plugin write error into the typed failure, naming the
        // failing lens + file so S03 can render a neutral retry and a future
        // agent can localize the fault.
        throw StorageWriteFailed(
          '${frame.lens.name} photo write failed ($fileName): $error',
        );
      }
    }

    // entry.json LAST: its presence is the commit marker that promotes a
    // photo-only folder to a valid entry. Named per-capture (same timestamp
    // prefix as the photos) so a second same-day capture cannot overwrite this
    // capture's metadata. Same 2-space indent as the fake.
    final entryJsonName = entryJsonFileName(record.startedAt);
    // When this capture answered a scheduled prompt, fill the reserved
    // punctuality slot additively (schemaVersion stays 1); a spontaneous
    // capture (punctuality == null) leaves the slot null.
    final baseJson = entryJsonFromRecord(record);
    final entryJson = const JsonEncoder.withIndent('  ').convert(
      punctuality == null
          ? baseJson
          : entryJsonWithPunctuality(baseJson, punctuality),
    );
    try {
      await _safStream.writeFileBytes(
        dayDirUri,
        entryJsonName,
        'application/json',
        utf8.encode(entryJson),
      );
    } on Object catch (error) {
      throw StorageWriteFailed('entry.json commit marker write failed: $error');
    }

    return PersistedEntry(
      dayFolder: dayFolder,
      backFile:
          '$dayFolder/${entryFileName(record.startedAt, CameraLens.back)}',
      frontFile:
          '$dayFolder/${entryFileName(record.startedAt, CameraLens.front)}',
      entryFile: '$dayFolder/$entryJsonName',
    );
  }

  @override
  Future<PersistedEntry> persistMissed(DateTime plannedAt) async {
    // Resolve + reachability-check the tree EXACTLY like persist so a failure
    // to record a miss surfaces the same typed errors, not a silent no-op.
    final treeUri = await _store.readTreeUri();
    if (treeUri == null) {
      throw const StorageNoFolderPicked('no SAF tree URI persisted');
    }
    final reachable = await _safUtil.hasPersistedPermission(
      treeUri,
      checkWrite: true,
    );
    if (!reachable) {
      throw StorageFolderUnreachable(
        'no persisted write permission for tree $treeUri',
      );
    }

    final dayFolder = _dayFolderName(plannedAt);
    final String dayDirUri;
    try {
      final dayDir = await _safUtil.mkdirp(treeUri, <String>[dayFolder]);
      dayDirUri = dayDir.uri;
    } on Object catch (error) {
      throw StorageFolderUnreachable(
        'failed to create day folder $dayFolder under $treeUri: $error',
      );
    }

    // ONLY the entry.json commit marker — no photos. frames:[] + missed:true is
    // the durable, inspectable on-disk record of a rolled-over miss.
    final entryJsonName = entryJsonFileName(plannedAt);
    final entryJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(entryJsonMissed(plannedAt));
    try {
      await _safStream.writeFileBytes(
        dayDirUri,
        entryJsonName,
        'application/json',
        utf8.encode(entryJson),
      );
    } on Object catch (error) {
      throw StorageWriteFailed(
        'missed entry.json commit marker write failed: $error',
      );
    }

    return PersistedEntry(
      dayFolder: dayFolder,
      backFile: '',
      frontFile: '',
      entryFile: '$dayFolder/$entryJsonName',
    );
  }

  /// Embeds [fix] into [sourceBytes] via `embedGpsExif`, soft-falling-back to
  /// the un-tagged [sourceBytes] if the writer throws [GeoEmbedFailed]
  /// (MEM116).
  ///
  /// This is the geo-ON inverse of the geo-OFF `stripGpsExif` abort: a writer
  /// hiccup with geo on is opportunistic, so we keep the capture (un-tagged)
  /// rather than stranding the user — privacy is only at stake with geo OFF,
  /// where strip failure must abort.
  Uint8List _embedOrFallback(Uint8List sourceBytes, GpsFix fix) {
    try {
      return embedGpsExif(sourceBytes, fix);
    } on GeoEmbedFailed {
      return sourceBytes;
    }
  }

  /// The YYYY-MM-DD per-day folder name for [instant], computed in UTC so the
  /// folder is timezone-stable on disk. Identical to FakeEntryRepository.
  String _dayFolderName(DateTime instant) {
    final utc = instant.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
