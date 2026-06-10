// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/date_time_formatter.dart';

/// Pure VM proof of the format mapping: each (choice x locale x systemUses24h)
/// produces the exact intl-skeleton string. This is where format correctness
/// lives (S02/M006) -- no plugin, no widget pump.
///
/// Note on the forced 12h case: intl's `jm` skeleton is locale-respecting, so
/// `de` renders a 24h clock even when the user forces 12h. We encode that
/// reality (assert against the skeleton) rather than a brittle AM/PM literal.
void main() {
  // 13:05 local -- distinguishes 24h (13:05) from 12h (1:05 PM) unambiguously.
  final afternoon = DateTime(2026, 6, 10, 13, 5);

  setUpAll(initializeDateFormatting);

  group('formatTime', () {
    test('hour24 renders a 24-hour clock regardless of system setting', () {
      for (final systemUses24h in [true, false]) {
        expect(
          formatTime(
            afternoon,
            choice: TimeFormatChoice.hour24,
            locale: 'en',
            systemUses24h: systemUses24h,
          ),
          '13:05',
        );
      }
    });

    test('hour12 renders the en AM/PM skeleton', () {
      // intl's jm skeleton separates time and meridiem with a narrow no-break
      // space (U+202F), so we assert against the skeleton, not a literal.
      expect(
        formatTime(
          afternoon,
          choice: TimeFormatChoice.hour12,
          locale: 'en',
          systemUses24h: true,
        ),
        DateFormat.jm('en').format(afternoon),
      );
      // Sanity-check the human-readable shape independent of the separator.
      expect(
        formatTime(
          afternoon,
          choice: TimeFormatChoice.hour12,
          locale: 'en',
          systemUses24h: true,
        ),
        matches(RegExp(r'^1:05\sPM$', unicode: true)),
      );
    });

    test('hour12 follows the locale skeleton (de renders 24h)', () {
      expect(
        formatTime(
          afternoon,
          choice: TimeFormatChoice.hour12,
          locale: 'de',
          systemUses24h: false,
        ),
        DateFormat.jm('de').format(afternoon),
      );
    });

    test('system resolves to 24h when the device uses a 24-hour clock', () {
      expect(
        formatTime(
          afternoon,
          choice: TimeFormatChoice.system,
          locale: 'en',
          systemUses24h: true,
        ),
        '13:05',
      );
    });

    test('system resolves to 12h when the device uses an AM/PM clock', () {
      expect(
        formatTime(
          afternoon,
          choice: TimeFormatChoice.system,
          locale: 'en',
          systemUses24h: false,
        ),
        DateFormat.jm('en').format(afternoon),
      );
    });
  });

  group('formatDate', () {
    final date = DateTime(2026, 6, 10, 13, 5);

    test('explicit skeletons are locale-independent', () {
      for (final locale in ['en', 'de']) {
        expect(
          formatDate(date, choice: DateFormatChoice.ymd, locale: locale),
          '2026-06-10',
        );
        expect(
          formatDate(date, choice: DateFormatChoice.dmy, locale: locale),
          '10.06.2026',
        );
        expect(
          formatDate(date, choice: DateFormatChoice.mdy, locale: locale),
          '06/10/2026',
        );
      }
    });

    test('system uses the en locale-default medium date', () {
      expect(
        formatDate(date, choice: DateFormatChoice.system, locale: 'en'),
        'Jun 10, 2026',
      );
    });

    test('system uses the de locale-default medium date', () {
      expect(
        formatDate(date, choice: DateFormatChoice.system, locale: 'de'),
        DateFormat.yMMMd('de').format(date),
      );
    });
  });
}
