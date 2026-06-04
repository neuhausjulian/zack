// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/scheduling/domain/pick_prompt_time.dart';
import 'package:zack/features/scheduling/domain/scheduling_window.dart';

void main() {
  // A fixed target day the picks must land on, with non-zero time-of-day to
  // prove the picker rebuilds the instant from date.year/month/day only.
  final date = DateTime(2026, 6, 4, 13, 47, 30, 500);

  group('pickPromptTime', () {
    test(
      'default window: every pick over 200 seeds lands inside [540,1320) on '
      'the target day',
      () {
        const window = SchedulingWindow.defaults();
        for (var seed = 0; seed < 200; seed++) {
          final picked = pickPromptTime(window, Random(seed), date);
          expect(picked, isNotNull, reason: 'seed $seed returned null');
          final minuteOfDay = picked!.hour * 60 + picked.minute;
          expect(
            minuteOfDay,
            inInclusiveRange(540, 1319),
            reason: 'seed $seed drew $minuteOfDay outside [540,1320)',
          );
          expect(picked.year, date.year);
          expect(picked.month, date.month);
          expect(picked.day, date.day);
          expect(picked.second, 0);
          expect(picked.millisecond, 0);
        }
      },
    );

    test('generatorEnabled:false returns null (spontaneous-only)', () {
      const window = SchedulingWindow(generatorEnabled: false);
      final picked = pickPromptTime(window, Random(1), date);
      expect(picked, isNull);
    });

    test(
      'generatorEnabled:false returns null even with an empty window',
      () {
        // Invalid bounds are tolerated when the generator is off — no draw is
        // taken, so they never throw.
        const window = SchedulingWindow(
          startMinuteOfDay: 1320,
          endMinuteOfDay: 540,
          generatorEnabled: false,
        );
        expect(pickPromptTime(window, Random(1), date), isNull);
      },
    );

    test('custom fixed-end window keeps every draw in [600,720)', () {
      const window = SchedulingWindow(
        startMinuteOfDay: 600, // 10:00
        endMinuteOfDay: 720, // 12:00
      );
      for (var seed = 0; seed < 200; seed++) {
        final picked = pickPromptTime(window, Random(seed), date);
        final minuteOfDay = picked!.hour * 60 + picked.minute;
        expect(
          minuteOfDay,
          inInclusiveRange(600, 719),
          reason: 'seed $seed drew $minuteOfDay outside [600,720)',
        );
      }
    });

    test('single-minute window always returns that exact minute', () {
      const window = SchedulingWindow(
        startMinuteOfDay: 615, // 10:15
        endMinuteOfDay: 616, // exclusive end -> only 615 is drawable
      );
      for (var seed = 0; seed < 50; seed++) {
        final picked = pickPromptTime(window, Random(seed), date);
        expect(picked!.hour, 10);
        expect(picked.minute, 15);
      }
    });

    test('fixed seed locks a deterministic exact instant', () {
      const window = SchedulingWindow.defaults();
      // Random(42).nextInt(780) is deterministic across the Dart VM; assert the
      // concrete instant so a change in draw logic fails loudly.
      final picked = pickPromptTime(window, Random(42), date);
      final expectedMinuteOfDay = Random(42).nextInt(1320 - 540) + 540;
      expect(picked!.hour * 60 + picked.minute, expectedMinuteOfDay);
      expect(
        picked,
        DateTime(
          date.year,
          date.month,
          date.day,
          expectedMinuteOfDay ~/ 60,
          expectedMinuteOfDay % 60,
        ),
      );
    });

    test('invalid window (start >= end, generator on) throws ArgumentError',
        () {
      const equal = SchedulingWindow(
        startMinuteOfDay: 600,
        endMinuteOfDay: 600,
      );
      const inverted = SchedulingWindow(
        startMinuteOfDay: 720,
        endMinuteOfDay: 600,
      );
      expect(
        () => pickPromptTime(equal, Random(1), date),
        throwsArgumentError,
      );
      expect(
        () => pickPromptTime(inverted, Random(1), date),
        throwsArgumentError,
      );
    });
  });
}
