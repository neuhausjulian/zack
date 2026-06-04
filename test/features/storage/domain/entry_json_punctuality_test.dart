// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

void main() {
  final startedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CaptureRecord record() => CaptureRecord(
        captureId: 'cap-1',
        startedAt: startedAt,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: '/tmp/raw-back.jpg',
            capturedAt: startedAt,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: '/tmp/raw-front.jpg',
            capturedAt: startedAt.add(const Duration(seconds: 1)),
          ),
        ],
      );

  group('entryJsonWithPunctuality (additive fill)', () {
    test('fills the reserved slot without mutating the input', () {
      final base = entryJsonFromRecord(record());
      expect(base['punctuality'], isNull);

      final filled = entryJsonWithPunctuality(
        base,
        const Punctuality.late(Duration(minutes: 12)),
      );

      // Reserved slot is now populated...
      expect(filled['punctuality'], isNotNull);
      // ...but the source map is untouched (no mutation).
      expect(base['punctuality'], isNull);
    });

    test('leaves schemaVersion, captureId, startedAt, frames, note untouched',
        () {
      final base = entryJsonFromRecord(record());
      final filled = entryJsonWithPunctuality(
        base,
        const Punctuality.onTime(),
      );
      expect(filled['schemaVersion'], 1);
      expect(filled['captureId'], base['captureId']);
      expect(filled['startedAt'], base['startedAt']);
      expect(filled['frames'], base['frames']);
      expect(filled['note'], isNull);
    });
  });

  group('round-trip through jsonEncode/jsonDecode at schemaVersion 1', () {
    test('filled punctuality survives encode/decode/parse for late', () {
      final filled = entryJsonWithPunctuality(
        entryJsonFromRecord(record()),
        const Punctuality.late(Duration(minutes: 12)),
      );
      final decoded = jsonDecode(jsonEncode(filled)) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(parsed.note, isNull);

      final punctuality = entryJsonPunctuality(parsed);
      expect(punctuality, isNotNull);
      expect(punctuality!.status, PunctualityStatus.late);
      expect(punctuality.lateBy, const Duration(minutes: 12));
    });

    test('filled punctuality survives round-trip for onTime', () {
      final filled = entryJsonWithPunctuality(
        entryJsonFromRecord(record()),
        const Punctuality.onTime(),
      );
      final decoded = jsonDecode(jsonEncode(filled)) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      final punctuality = entryJsonPunctuality(parsed);
      expect(punctuality!.status, PunctualityStatus.onTime);
      expect(punctuality.lateBy, Duration.zero);
    });

    test('a record without the fill still parses with punctuality null', () {
      final decoded = jsonDecode(jsonEncode(entryJsonFromRecord(record())))
          as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);
      expect(parsed.schemaVersion, 1);
      expect(parsed.punctuality, isNull);
      expect(entryJsonPunctuality(parsed), isNull);
    });
  });
}
