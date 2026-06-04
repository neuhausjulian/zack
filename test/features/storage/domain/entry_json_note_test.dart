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

  group('entryJsonWithNote (additive fill)', () {
    test('fills the reserved slot without mutating the input', () {
      final base = entryJsonFromRecord(record());
      expect(base['note'], isNull);

      final filled = entryJsonWithNote(base, 'a quiet morning');

      // Reserved slot is now populated...
      expect(filled['note'], 'a quiet morning');
      // ...but the source map is untouched (no mutation).
      expect(base['note'], isNull);
    });

    test(
        'leaves schemaVersion, captureId, startedAt, frames, punctuality '
        'untouched', () {
      final base = entryJsonFromRecord(record());
      final filled = entryJsonWithNote(base, 'a quiet morning');
      expect(filled['schemaVersion'], 1);
      expect(filled['captureId'], base['captureId']);
      expect(filled['startedAt'], base['startedAt']);
      expect(filled['frames'], base['frames']);
      expect(filled['punctuality'], isNull);
    });
  });

  group('round-trip through jsonEncode/jsonDecode at schemaVersion 1', () {
    test('filled note survives encode/decode/parse', () {
      final filled = entryJsonWithNote(
        entryJsonFromRecord(record()),
        'a quiet morning',
      );
      final decoded = jsonDecode(jsonEncode(filled)) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(entryJsonNote(parsed), 'a quiet morning');
    });

    test('a record without the fill parses with note null', () {
      final decoded = jsonDecode(jsonEncode(entryJsonFromRecord(record())))
          as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);
      expect(parsed.schemaVersion, 1);
      expect(parsed.note, isNull);
      expect(entryJsonNote(parsed), isNull);
    });

    test('note and punctuality are independent additive slots', () {
      // Apply both fills, then prove both read back correctly — neither slot
      // clobbers the other.
      final withPunctuality = entryJsonWithPunctuality(
        entryJsonFromRecord(record()),
        const Punctuality.late(Duration(minutes: 12)),
      );
      final filled = entryJsonWithNote(withPunctuality, 'a quiet morning');

      final decoded = jsonDecode(jsonEncode(filled)) as Map<String, dynamic>;
      final parsed = entryJsonParse(decoded);

      expect(parsed.schemaVersion, 1);
      expect(entryJsonNote(parsed), 'a quiet morning');

      final punctuality = entryJsonPunctuality(parsed);
      expect(punctuality, isNotNull);
      expect(punctuality!.status, PunctualityStatus.late);
      expect(punctuality.lateBy, const Duration(minutes: 12));
    });
  });
}
