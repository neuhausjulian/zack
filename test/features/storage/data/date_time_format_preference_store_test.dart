// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store.dart';

import 'fake_date_time_format_preference_store.dart';

/// Proves the [DateTimeFormatPreferenceStore] contract against the in-memory
/// fake: both choices default to `system` when unwritten, and every token
/// round-trips write -> read. The production prefs adapter is proven on-device
/// at UAT (D006/MEM006); here we lock the seam's observable behavior.
void main() {
  group('DateTimeFormatPreferenceStore (fake)', () {
    test('defaults to system for both choices when unwritten', () async {
      final DateTimeFormatPreferenceStore store =
          FakeDateTimeFormatPreferenceStore();

      expect(await store.readTimeFormat(), TimeFormatChoice.system);
      expect(await store.readDateFormat(), DateFormatChoice.system);
    });

    test('round-trips every time-format choice', () async {
      final store = FakeDateTimeFormatPreferenceStore();

      for (final choice in TimeFormatChoice.values) {
        await store.writeTimeFormat(choice);
        expect(await store.readTimeFormat(), choice);
      }
      expect(store.timeWrites, TimeFormatChoice.values);
    });

    test('round-trips every date-format choice', () async {
      final store = FakeDateTimeFormatPreferenceStore();

      for (final choice in DateFormatChoice.values) {
        await store.writeDateFormat(choice);
        expect(await store.readDateFormat(), choice);
      }
      expect(store.dateWrites, DateFormatChoice.values);
    });

    test('writing one choice leaves the other untouched', () async {
      final store = FakeDateTimeFormatPreferenceStore();

      await store.writeTimeFormat(TimeFormatChoice.hour12);

      expect(await store.readTimeFormat(), TimeFormatChoice.hour12);
      expect(await store.readDateFormat(), DateFormatChoice.system);
    });
  });

  group('format-choice token parsing', () {
    test('time tokens round-trip enum -> token -> enum', () {
      for (final choice in TimeFormatChoice.values) {
        expect(timeFormatChoiceFromToken(choice.token), choice);
      }
    });

    test('date tokens round-trip enum -> token -> enum', () {
      for (final choice in DateFormatChoice.values) {
        expect(dateFormatChoiceFromToken(choice.token), choice);
      }
    });

    test('unknown/absent tokens resolve to system', () {
      expect(timeFormatChoiceFromToken(null), TimeFormatChoice.system);
      expect(timeFormatChoiceFromToken('bogus'), TimeFormatChoice.system);
      expect(dateFormatChoiceFromToken(null), DateFormatChoice.system);
      expect(dateFormatChoiceFromToken('bogus'), DateFormatChoice.system);
    });
  });
}
