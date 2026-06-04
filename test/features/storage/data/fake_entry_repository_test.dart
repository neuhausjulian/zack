// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:exif/exif.dart' as exif;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

import 'fake_entry_repository.dart';

void main() {
  late FakeEntryRepository repo;

  /// Source temp paths for the two frames, populated per-test with whatever
  /// bytes the case needs (placeholder JPEG or a GPS-bearing one).
  late String backSrc;
  late String frontSrc;

  // A non-UTC instant so the day-folder proof exercises the toUtc() normalize.
  // 23:30 at +02:00 is 21:30 UTC the SAME day; we use a UTC-crossing instant in
  // the dedicated day-folder test below.
  final startedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CaptureRecord recordWith(String back, String front, {DateTime? when}) {
    final began = when ?? startedAt;
    return CaptureRecord(
      captureId: 'cap-1',
      startedAt: began,
      frames: [
        CapturedFrame(
          lens: CameraLens.back,
          filePath: back,
          capturedAt: began,
        ),
        CapturedFrame(
          lens: CameraLens.front,
          filePath: front,
          capturedAt: began.add(const Duration(seconds: 1)),
        ),
      ],
    );
  }

  setUp(() {
    repo = FakeEntryRepository();
    // Default sources: minimal valid JPEGs (SOI..EOI) the strip can decode.
    backSrc = _writeMinimalJpeg('${repo.tree.path}/raw-back.jpg');
    frontSrc = _writeMinimalJpeg('${repo.tree.path}/raw-front.jpg');
  });

  tearDown(() {
    if (repo.tree.existsSync()) {
      repo.tree.deleteSync(recursive: true);
    }
  });

  group('FakeEntryRepository.persist happy path (geo off)', () {
    test('writes timestamp-named back, front, entry.json all non-empty',
        () async {
      final result = await repo.persist(
        recordWith(backSrc, frontSrc),
        geoEnabled: false,
      );

      // The committed photo names carry the capture timestamp prefix, so a
      // second same-day capture cannot overwrite this one.
      final backName = entryFileName(startedAt, CameraLens.back);
      final frontName = entryFileName(startedAt, CameraLens.front);
      expect(backName, '2026-06-03_08-30-00_0000_back.jpg');
      expect(frontName, '2026-06-03_08-30-00_0000_front.jpg');

      final entryName = entryJsonFileName(startedAt);
      expect(entryName, '2026-06-03_08-30-00_0000_entry.json');

      final dayDir = Directory('${repo.tree.path}/${result.dayFolder}');
      final back = File('${dayDir.path}/$backName');
      final front = File('${dayDir.path}/$frontName');
      final entry = File('${dayDir.path}/$entryName');

      expect(back.existsSync(), isTrue, reason: 'back photo must exist');
      expect(front.existsSync(), isTrue, reason: 'front photo must exist');
      expect(entry.existsSync(), isTrue, reason: 'entry.json must exist');

      expect(back.lengthSync(), greaterThan(0));
      expect(front.lengthSync(), greaterThan(0));
      expect(entry.lengthSync(), greaterThan(0));

      // PersistedEntry reports the relative paths it committed.
      expect(result.backFile, '${result.dayFolder}/$backName');
      expect(result.frontFile, '${result.dayFolder}/$frontName');
      expect(result.entryFile, '${result.dayFolder}/$entryName');
    });

    test('two same-day captures land as distinct files (no overwrite)',
        () async {
      // The original collision bug: two Spontan captures on the same day both
      // wrote back.jpg/front.jpg AND entry.json into the same YYYY-MM-DD folder,
      // silently overwriting the first capture's photos and metadata. With
      // per-capture timestamped names all six files coexist.
      final first = DateTime.utc(2026, 6, 3, 8, 30);
      final second = DateTime.utc(2026, 6, 3, 8, 30, 5);
      final r1 = await repo.persist(
        recordWith(backSrc, frontSrc, when: first),
        geoEnabled: false,
      );
      final r2 = await repo.persist(
        recordWith(backSrc, frontSrc, when: second),
        geoEnabled: false,
      );

      expect(r1.dayFolder, r2.dayFolder, reason: 'same UTC day folder');
      expect(r1.backFile, isNot(r2.backFile), reason: 'distinct back files');
      expect(r1.frontFile, isNot(r2.frontFile), reason: 'distinct front files');
      expect(r1.entryFile, isNot(r2.entryFile),
          reason: 'distinct entry.json commit markers, no metadata loss');

      final dayDir = Directory('${repo.tree.path}/${r1.dayFolder}');
      final files = dayDir.listSync().whereType<File>().toList();
      final jpegs = files.where((f) => f.path.endsWith('.jpg'));
      final entries = files.where((f) => f.path.endsWith('_entry.json'));
      expect(jpegs, hasLength(4),
          reason: 'two captures => four photos coexist, none overwritten');
      expect(entries, hasLength(2),
          reason: 'two captures => two entry.json markers, none overwritten');
    });

    test('entry.json parses to the frozen schema, back then front', () async {
      final result = await repo.persist(
        recordWith(backSrc, frontSrc),
        geoEnabled: false,
      );

      final entry = File('${repo.tree.path}/${result.entryFile}');
      final decoded = jsonDecode(await entry.readAsString())
          as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, entryJsonSchemaVersion);
      expect(parsed.captureId, 'cap-1');
      expect(parsed.startedAt, startedAt);
      expect(parsed.frames, hasLength(2));

      // Back first, then front -- ordering is part of the frozen contract; the
      // recorded file is the per-capture timestamp name.
      expect(parsed.frames[0].lens, CameraLens.back);
      expect(parsed.frames[0].file, entryFileName(startedAt, CameraLens.back));
      expect(parsed.frames[1].lens, CameraLens.front);
      expect(parsed.frames[1].file, entryFileName(startedAt, CameraLens.front));

      // Additive M004/M005 slots stay reserved-null.
      expect(parsed.punctuality, isNull);
      expect(parsed.note, isNull);
    });
  });

  group('FakeEntryRepository per-day folder name', () {
    test('equals the UTC date of startedAt across a TZ boundary', () async {
      // Use an instant whose LOCAL date would differ from its UTC date to prove
      // the fake keys off UTC, not local time.
      final crossing = DateTime.utc(2026, 6, 4, 1, 15); // 01:15 UTC on the 4th
      final result = await repo.persist(
        recordWith(backSrc, frontSrc, when: crossing),
        geoEnabled: false,
      );

      expect(result.dayFolder, '2026-06-04');
      expect(
        Directory('${repo.tree.path}/2026-06-04').existsSync(),
        isTrue,
      );
    });
  });

  group('FakeEntryRepository partial-write (commit marker)', () {
    test('front-write failure throws and leaves no entry.json', () async {
      final failing = FakeEntryRepository(
        failPhotoWriteFor: CameraLens.front,
      );
      addTearDown(() {
        if (failing.tree.existsSync()) {
          failing.tree.deleteSync(recursive: true);
        }
      });
      final back = _writeMinimalJpeg('${failing.tree.path}/raw-back.jpg');
      final front = _writeMinimalJpeg('${failing.tree.path}/raw-front.jpg');

      await expectLater(
        failing.persist(
          recordWith(back, front),
          geoEnabled: false,
        ),
        throwsA(isA<StorageWriteFailed>()),
      );

      // Commit-marker proof: a photo-only folder is NOT a valid entry, so the
      // entry.json marker must be absent after the interrupted write.
      final dayDir = Directory('${failing.tree.path}/2026-06-03');
      final backName = entryFileName(startedAt, CameraLens.back);
      final frontName = entryFileName(startedAt, CameraLens.front);
      final entryName = entryJsonFileName(startedAt);
      expect(
        File('${dayDir.path}/$entryName').existsSync(),
        isFalse,
        reason: 'entry.json is the commit marker; an interrupted write '
            'must not produce one',
      );
      // The back photo (written before the front failure) is present but
      // uncommitted.
      expect(File('${dayDir.path}/$backName').existsSync(), isTrue);
      expect(File('${dayDir.path}/$frontName').existsSync(), isFalse);
    });
  });

  group('FakeEntryRepository geo-off end-to-end', () {
    test('written back photo has zero GPS tags', () async {
      // A real GPS-bearing source JPEG so the strip proof is non-vacuous.
      final gpsBack = writeGpsBearingJpeg('${repo.tree.path}/raw-back.jpg');
      final gpsFront = writeGpsBearingJpeg('${repo.tree.path}/raw-front.jpg');

      // Guard: the source actually carries GPS before persist strips it.
      expect(
        await _gpsTagCount(gpsBack),
        greaterThan(0),
        reason: 'source fixture must carry GPS for the strip proof to be real',
      );
      expect(await _gpsTagCount(gpsFront), greaterThan(0));

      final result = await repo.persist(
        recordWith('${repo.tree.path}/raw-back.jpg',
            '${repo.tree.path}/raw-front.jpg'),
        geoEnabled: false,
      );

      final writtenBack = await File(
        '${repo.tree.path}/${result.backFile}',
      ).readAsBytes();
      expect(await _gpsTagCount(writtenBack), 0,
          reason: 'geo-off persist must strip all GPS tags from the photo');
    });
  });
}

/// Counts EXIF tags in the GPS IFD (the exif package keys them `GPS <Tag>`).
Future<int> _gpsTagCount(Uint8List bytes) async {
  final tags = await exif.readExifFromBytes(bytes);
  return tags.keys.where((key) => key.startsWith('GPS')).length;
}

/// Writes a minimal valid JPEG (SOI + EOI markers) to [path] and returns the
/// path. Decodable enough that `stripGpsExif` does not throw.
String _writeMinimalJpeg(String path) {
  // A tiny real JPEG built by the codec, so decode/re-encode round-trips.
  final img = image.Image(width: 4, height: 4);
  File(path).writeAsBytesSync(image.encodeJpg(img));
  return path;
}
