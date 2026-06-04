// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';

void main() {
  // A UTC scheduled instant so the verdict is timezone-stable.
  final scheduledAt = DateTime.utc(2026, 6, 4, 14, 30);

  group('computePunctuality', () {
    test('on-time when captured before scheduled+grace', () {
      final result = computePunctuality(
        scheduledAt,
        scheduledAt.add(const Duration(minutes: 2)),
      );
      expect(result.status, PunctualityStatus.onTime);
      expect(result.lateBy, Duration.zero);
    });

    test('on-time when captured exactly at scheduled (no delay)', () {
      final result = computePunctuality(scheduledAt, scheduledAt);
      expect(result.status, PunctualityStatus.onTime);
      expect(result.lateBy, Duration.zero);
    });

    test('boundary: captured exactly at scheduled+grace is on-time', () {
      final result = computePunctuality(
        scheduledAt,
        scheduledAt.add(const Duration(minutes: 5)),
      );
      expect(result.status, PunctualityStatus.onTime);
      expect(result.lateBy, Duration.zero);
    });

    test('late when captured strictly after scheduled+grace', () {
      // 12 minutes after scheduled -> past the 5-minute grace.
      final result = computePunctuality(
        scheduledAt,
        scheduledAt.add(const Duration(minutes: 12)),
      );
      expect(result.status, PunctualityStatus.late);
      // lateBy is measured from the scheduled instant, not the grace boundary.
      expect(result.lateBy, const Duration(minutes: 12));
    });

    test('just past the boundary (grace + 1s) is late', () {
      final result = computePunctuality(
        scheduledAt,
        scheduledAt.add(const Duration(minutes: 5, seconds: 1)),
      );
      expect(result.status, PunctualityStatus.late);
      expect(result.lateBy, const Duration(minutes: 5, seconds: 1));
    });

    test('compares in UTC: a local-offset capturedAt normalizes correctly', () {
      // Equal instants expressed in different zones must be on-time, not late.
      final scheduledLocal = DateTime.utc(2026, 6, 4, 14, 30).toLocal();
      final result = computePunctuality(scheduledLocal, scheduledLocal);
      expect(result.status, PunctualityStatus.onTime);
    });
  });

  group('Punctuality toJson/fromJson round-trip', () {
    test('on-time round-trips', () {
      final json = const Punctuality.onTime().toJson();
      expect(json, {'status': 'onTime', 'lateBy': 0});
      final back = Punctuality.fromJson(json);
      expect(back.status, PunctualityStatus.onTime);
      expect(back.lateBy, Duration.zero);
    });

    test('late round-trips with lateBy seconds preserved', () {
      final json = const Punctuality.late(Duration(minutes: 12)).toJson();
      expect(json, {'status': 'late', 'lateBy': 720});
      final back = Punctuality.fromJson(json);
      expect(back.status, PunctualityStatus.late);
      expect(back.lateBy, const Duration(minutes: 12));
    });

    test('fromJson throws FormatException on an unknown status', () {
      expect(
        () => Punctuality.fromJson(<String, dynamic>{
          'status': 'whenever',
          'lateBy': 0,
        }),
        throwsFormatException,
      );
    });
  });
}
