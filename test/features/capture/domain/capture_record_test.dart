// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';

void main() {
  final capturedAt = DateTime.utc(2026, 6, 3, 8, 30);

  CapturedFrame backFrame() => CapturedFrame(
        lens: CameraLens.back,
        filePath: '/tmp/back.jpg',
        capturedAt: capturedAt,
      );

  CapturedFrame frontFrame() => CapturedFrame(
        lens: CameraLens.front,
        filePath: '/tmp/front.jpg',
        capturedAt: capturedAt.add(const Duration(seconds: 1)),
      );

  group('CapturedFrame (freezed model)', () {
    test('constructs and exposes its values', () {
      final frame = backFrame();
      expect(frame.lens, CameraLens.back);
      expect(frame.filePath, '/tmp/back.jpg');
      expect(frame.capturedAt, capturedAt);
    });

    test('supports value equality for structurally-equal frames', () {
      expect(backFrame(), backFrame());
    });

    test('copyWith changing lens yields inequality', () {
      final frame = backFrame();
      expect(frame.copyWith(lens: CameraLens.front), isNot(frame));
      expect(frame.copyWith(lens: CameraLens.front).lens, CameraLens.front);
    });
  });

  group('CaptureRecord (freezed model)', () {
    CaptureRecord record() => CaptureRecord(
          captureId: 'cap-1',
          startedAt: capturedAt,
          frames: [backFrame(), frontFrame()],
        );

    test('constructs and exposes its values', () {
      final r = record();
      expect(r.captureId, 'cap-1');
      expect(r.startedAt, capturedAt);
      expect(r.frames, hasLength(2));
    });

    test('exposes frames in back-then-front order', () {
      final r = record();
      expect(r.frames[0].lens, CameraLens.back);
      expect(r.frames[1].lens, CameraLens.front);
    });

    test('supports value equality for structurally-equal records', () {
      expect(record(), record());
    });

    test('copyWith changing captureId yields inequality', () {
      final r = record();
      expect(r.copyWith(captureId: 'cap-2'), isNot(r));
      expect(r.copyWith(captureId: 'cap-2').captureId, 'cap-2');
    });
  });
}
