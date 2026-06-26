// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as image;
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/data/geo_exif_embed.dart';
import 'package:zack/features/storage/data/geo_exif_strip.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// A hardware-free [EntryRepository] for the entry-write contract suite.
///
/// Models `FakeCameraPlatform` from M002: the constructor creates a fresh
/// `Directory.systemTemp` subdir that stands in for the user-picked SAF tree
/// (exposed as [tree]), so the layout, commit-marker, and geo-off contracts are
/// proven on real bytes with no SAF/plugin. The real adapter lands in S02.
///
/// [persist] computes the YYYY-MM-DD folder from `record.startedAt.toUtc()`,
/// writes the timestamp-named back then front photos, and ONLY THEN writes
/// entry.json as the commit marker. GPS handling mirrors the real adapter: when
/// `geoEnabled` and `fix` is non-null it runs each photo through `embedGpsExif`
/// (soft-falling-back to the un-tagged bytes on [GeoEmbedFailed]); when
/// `geoEnabled` and `fix` is null it writes un-tagged; when not `geoEnabled` it
/// runs each through `stripGpsExif`. Tests delete [tree] in tearDown.
class FakeEntryRepository implements EntryRepository {
  /// Creates a fake whose [tree] is a fresh temp directory standing in for the
  /// picked SAF tree. Set [failPhotoWriteFor] to make that lens's photo write
  /// throw [StorageWriteFailed] before entry.json is written, exercising the
  /// partial-write (no commit marker) path.
  FakeEntryRepository({this.failPhotoWriteFor})
    : tree = Directory.systemTemp.createTempSync('fake_entry_repository_');

  /// The fake picked tree all entries are written under. Tests should delete it
  /// when done.
  final Directory tree;

  /// When non-null, the photo write for this lens throws [StorageWriteFailed]
  /// before entry.json is written, leaving a photo-only (uncommitted) folder.
  final CameraLens? failPhotoWriteFor;

  @override
  Future<PersistedEntry> persist(
    CaptureRecord record, {
    required bool geoEnabled,
    Punctuality? punctuality,
    GpsFix? fix,
  }) async {
    final dayFolder = _dayFolderName(record.startedAt);
    final dayDir = Directory('${tree.path}/$dayFolder')
      ..createSync(recursive: true);

    // Photos first, in the record's order (back then front by contract), so an
    // interruption leaves a photo-only folder with no entry.json commit marker.
    final written = <CapturedFrame, String>{};
    for (final frame in record.frames) {
      final fileName = entryFileName(record.startedAt, frame.lens);
      if (failPhotoWriteFor == frame.lens) {
        throw StorageWriteFailed(
          'fake photo write failure for ${frame.lens.name} ($fileName)',
        );
      }
      final sourceBytes = await File(frame.filePath).readAsBytes();
      // Mirror the real adapter exactly: embed on geo-ON+fix (soft-fallback on
      // GeoEmbedFailed), write un-tagged on geo-ON+null fix, strip on geo-OFF.
      final Uint8List outBytes;
      if (geoEnabled) {
        outBytes = fix == null
            ? sourceBytes
            : _embedOrFallback(sourceBytes, fix);
      } else {
        outBytes = stripGpsExif(sourceBytes);
      }
      File('${dayDir.path}/$fileName').writeAsBytesSync(outBytes);
      written[frame] = fileName;
    }

    // entry.json LAST: its presence is the commit marker that promotes a
    // photo-only folder to a valid entry. Named per-capture so a second
    // same-day capture cannot overwrite this capture's metadata.
    final entryJsonName = entryJsonFileName(record.startedAt);
    // Mirror the real adapter: fill the reserved punctuality slot additively
    // when this capture answered a scheduled prompt, else leave it null.
    final baseJson = entryJsonFromRecord(record);
    final entryJson = const JsonEncoder.withIndent('  ').convert(
      punctuality == null
          ? baseJson
          : entryJsonWithPunctuality(baseJson, punctuality),
    );
    File('${dayDir.path}/$entryJsonName').writeAsStringSync(entryJson);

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
    // Mirror the real adapter: write ONLY the entry.json commit marker (no
    // photos) under the UTC day folder, so frames:[] + missed:true is the
    // durable on-disk record of a rolled-over miss.
    final dayFolder = _dayFolderName(plannedAt);
    final dayDir = Directory('${tree.path}/$dayFolder')
      ..createSync(recursive: true);

    final entryJsonName = entryJsonFileName(plannedAt);
    final entryJson = const JsonEncoder.withIndent(
      '  ',
    ).convert(entryJsonMissed(plannedAt));
    File('${dayDir.path}/$entryJsonName').writeAsStringSync(entryJson);

    return PersistedEntry(
      dayFolder: dayFolder,
      backFile: '',
      frontFile: '',
      entryFile: '$dayFolder/$entryJsonName',
    );
  }

  /// Embeds [fix] into [sourceBytes], soft-falling-back to the un-tagged bytes
  /// on [GeoEmbedFailed] — the same soft geo-ON behavior as the real adapter.
  Uint8List _embedOrFallback(Uint8List sourceBytes, GpsFix fix) {
    try {
      return embedGpsExif(sourceBytes, fix);
    } on GeoEmbedFailed {
      return sourceBytes;
    }
  }

  /// The YYYY-MM-DD per-day folder name for [instant], computed in UTC so the
  /// folder is timezone-stable on disk.
  String _dayFolderName(DateTime instant) {
    final utc = instant.toUtc();
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

/// Writes a small JPEG carrying a populated GPS IFD to [path], returning its
/// bytes.
///
/// Mirrors the non-vacuous fixture from the geo strip test: GPS tags are set as
/// `IfdValue` objects by their numeric GPS-IFD ids so the codec actually
/// persists them, making the geo-off end-to-end assertion (zero GPS tags on the
/// written photo) a real proof rather than a vacuous one.
Uint8List writeGpsBearingJpeg(String path) {
  final img = image.Image(width: 8, height: 8);
  final gps = img.exif.gpsIfd;
  gps[0x1] = image.IfdValueAscii('N'); // GPSLatitudeRef
  gps[0x2] = image.IfdValueRational(47, 1); // GPSLatitude (degrees)
  gps[0x3] = image.IfdValueAscii('E'); // GPSLongitudeRef
  gps[0x4] = image.IfdValueRational(8, 1); // GPSLongitude (degrees)
  final bytes = image.encodeJpg(img);
  File(path).writeAsBytesSync(bytes);
  return bytes;
}
