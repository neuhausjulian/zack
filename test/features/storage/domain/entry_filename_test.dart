// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/storage/domain/entry_json.dart';

void main() {
  group('entryFileName (collision-free per-capture name)', () {
    // A UTC instant: offset is +00:00 so the suffix is a deterministic _0000,
    // independent of the test machine's timezone.
    final utcInstant = DateTime.utc(2026, 6, 4, 14, 30, 12);

    test('encodes date, time, zero-offset and lens for a UTC instant', () {
      expect(
        entryFileName(utcInstant, CameraLens.back),
        '2026-06-04_14-30-12_0000_back.jpg',
      );
      expect(
        entryFileName(utcInstant, CameraLens.front),
        '2026-06-04_14-30-12_0000_front.jpg',
      );
    });

    test('uses _ not + as the offset separator (no + in any name)', () {
      final name = entryFileName(utcInstant, CameraLens.back);
      expect(name.contains('+'), isFalse, reason: 'user wants _ not +');
      // Sortable, SAF-safe charset only: digits, dash, underscore, dot.
      expect(name, matches(RegExp(r'^[0-9_\-.a-z]+$')));
    });

    test('two captures the same UTC day get different names', () {
      final a =
          entryFileName(DateTime.utc(2026, 6, 4, 9, 0, 1), CameraLens.back);
      final b =
          entryFileName(DateTime.utc(2026, 6, 4, 9, 0, 2), CameraLens.back);
      expect(a, isNot(b), reason: 'different capture second => no collision');
    });

    test('back and front of one capture differ only by the lens token', () {
      final back = entryFileName(utcInstant, CameraLens.back);
      final front = entryFileName(utcInstant, CameraLens.front);
      expect(back, isNot(front));
      expect(back.replaceFirst('_back.jpg', ''),
          front.replaceFirst('_front.jpg', ''),
          reason: 'shared timestamp prefix, only the lens token differs');
    });

    test('pads single-digit date/time fields (UTC instant => zero offset)', () {
      // 2026-01-02 03:04:05 UTC: every field is single-digit and must be
      // zero-padded; the UTC offset renders as _0000.
      final padded = DateTime.utc(2026, 1, 2, 3, 4, 5);
      expect(
        entryFileName(padded, CameraLens.front),
        '2026-01-02_03-04-05_0000_front.jpg',
      );
    });

    test('a local instant renders the device offset, not a hardcoded zone', () {
      // Dart DateTime has only two zones (UTC or local); a local capture's name
      // must carry the device offset. We cannot assert a fixed offset portably,
      // so we assert the name embeds THIS machine's offset, proving the helper
      // reads the instant's real offset rather than assuming UTC.
      final local = DateTime(2026, 6, 4, 14, 30, 12);
      final offset = local.timeZoneOffset;
      final sign = offset.isNegative ? '-' : '';
      final absMinutes = offset.inMinutes.abs();
      String two(int v) => v.toString().padLeft(2, '0');
      final expectedOffset =
          '$sign${two(absMinutes ~/ 60)}${two(absMinutes % 60)}';
      final name = entryFileName(local, CameraLens.back);
      expect(name, contains('_${expectedOffset}_back.jpg'));
      expect(name, startsWith('2026-06-04_14-30-12_'));
    });
  });
}
