// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

void main() {
  // A non-UTC instant so we prove the serializer normalizes to UTC.
  final startedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CaptureRecord record() => CaptureRecord(
        captureId: 'cap-1',
        startedAt: startedAt,
        // Source temp paths -- the serializer must NOT carry these through;
        // it derives back.jpg/front.jpg from the lens instead.
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/raw-back-9281.jpg',
            capturedAt: startedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/raw-front-4410.jpg',
            capturedAt: startedAt.add(const Duration(seconds: 1)),
          ),
        ],
      );

  group('entryJsonFromRecord (schema serializer)', () {
    test('emits schemaVersion 1 and preserves captureId', () {
      final json = entryJsonFromRecord(record());
      expect(json['schemaVersion'], 1);
      expect(json['captureId'], 'cap-1');
    });

    test('startedAt is a parseable ISO-8601 string equal to the instant', () {
      final json = entryJsonFromRecord(record());
      final encoded = json['startedAt'] as String;
      expect(DateTime.parse(encoded), startedAt);
    });

    test('derives timestamp-named files from lens + startedAt, not temp path',
        () {
      final frames = entryJsonFromRecord(record())['frames'] as List<dynamic>;
      expect(frames, hasLength(2));
      // startedAt is a UTC instant, so the offset token is the deterministic
      // _0000; the name carries the date/time prefix, not the temp path.
      expect((frames[0] as Map)['lens'], 'back');
      expect((frames[0] as Map)['file'], '2026-06-03_08-30-00_0000_back.jpg');
      expect((frames[1] as Map)['lens'], 'front');
      expect((frames[1] as Map)['file'], '2026-06-03_08-30-00_0000_front.jpg');
    });

    test('reserves punctuality and note as present null slots', () {
      final json = entryJsonFromRecord(record());
      expect(json.containsKey('punctuality'), isTrue);
      expect(json.containsKey('note'), isTrue);
      expect(json['punctuality'], isNull);
      expect(json['note'], isNull);
    });
  });

  group('entry.json round-trip through jsonEncode/jsonDecode', () {
    test('survives serialization with shape and order intact', () {
      final encoded = jsonEncode(entryJsonFromRecord(record()));
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(parsed.captureId, 'cap-1');
      expect(parsed.startedAt, startedAt);
      expect(parsed.frames, hasLength(2));

      // Back first, then front -- ordering is part of the frozen contract.
      expect(parsed.frames[0].lens, CameraLens.back);
      expect(parsed.frames[0].file, '2026-06-03_08-30-00_0000_back.jpg');
      expect(parsed.frames[1].lens, CameraLens.front);
      expect(parsed.frames[1].file, '2026-06-03_08-30-00_0000_front.jpg');

      expect(parsed.punctuality, isNull);
      expect(parsed.note, isNull);
    });
  });
}
