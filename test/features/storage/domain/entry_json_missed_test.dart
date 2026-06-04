// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

void main() {
  final plannedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CaptureRecord record() => CaptureRecord(
        captureId: 'cap-1',
        startedAt: plannedAt,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/raw-back.jpg',
            capturedAt: plannedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/raw-front.jpg',
            capturedAt: plannedAt.add(const Duration(seconds: 1)),
          ),
        ],
      );

  group('entryJsonMissed (neutral missed-entry shape)', () {
    test('has empty frames, missed true, schemaVersion 1, punctuality null',
        () {
      final json = entryJsonMissed(plannedAt);
      expect(json['schemaVersion'], 1);
      expect(json['frames'], isEmpty);
      expect(json['missed'], isTrue);
      expect(json['punctuality'], isNull);
      expect(json['note'], isNull);
      // captureId/startedAt derive deterministically from plannedAt.
      expect(json['captureId'], plannedAt.microsecondsSinceEpoch.toString());
      expect(json['startedAt'], plannedAt.toUtc().toIso8601String());
    });

    test('round-trips to EntryJsonData with missed==true and empty frames', () {
      final decoded = jsonDecode(jsonEncode(entryJsonMissed(plannedAt)))
          as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(parsed.missed, isTrue);
      expect(parsed.frames, isEmpty);
      expect(parsed.punctuality, isNull);
      expect(entryJsonPunctuality(parsed), isNull);
    });
  });

  group('real captures parse missed==false', () {
    test('a normal record round-trips to missed==false', () {
      final decoded = jsonDecode(jsonEncode(entryJsonFromRecord(record())))
          as Map<String, dynamic>;
      // A real capture omits the missed key entirely.
      expect(decoded.containsKey('missed'), isFalse);

      final parsed = entryJsonParse(decoded);
      expect(parsed.missed, isFalse);
      expect(parsed.frames, isNotEmpty);
    });

    test('a real record with filled punctuality round-trips missed==false', () {
      final filled = entryJsonWithPunctuality(
        entryJsonFromRecord(record()),
        const Punctuality.late(Duration(minutes: 7)),
      );
      final decoded = jsonDecode(jsonEncode(filled)) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(parsed.missed, isFalse);
      expect(parsed.frames, isNotEmpty);

      final punctuality = entryJsonPunctuality(parsed);
      expect(punctuality, isNotNull);
      expect(punctuality!.status, PunctualityStatus.late);
      expect(punctuality.lateBy, const Duration(minutes: 7));
    });
  });
}
