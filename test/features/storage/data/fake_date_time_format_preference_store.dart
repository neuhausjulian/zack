// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store.dart';

/// A hardware-free [DateTimeFormatPreferenceStore] for VM tests.
///
/// Holds both format choices in memory, each defaulting to `system` to mirror
/// the port's default-when-unwritten contract. Records every write so a test
/// can assert which choice a Settings row persisted, and exposes the current
/// values so a test can seed them before pumping. Mirrors
/// `FakeGeoTagPreferenceStore`.
class FakeDateTimeFormatPreferenceStore
    implements DateTimeFormatPreferenceStore {
  /// Creates a fake whose stored choices start at [timeFormat]/[dateFormat]
  /// (both default to `system`, matching the unwritten-default contract).
  FakeDateTimeFormatPreferenceStore({
    this.timeFormat = TimeFormatChoice.system,
    this.dateFormat = DateFormatChoice.system,
  });

  /// The current in-memory clock-format choice. Defaults to `system`.
  TimeFormatChoice timeFormat;

  /// The current in-memory date-format choice. Defaults to `system`.
  DateFormatChoice dateFormat;

  final List<TimeFormatChoice> _timeWrites = <TimeFormatChoice>[];
  final List<DateFormatChoice> _dateWrites = <DateFormatChoice>[];

  /// Every value passed to [writeTimeFormat], in call order.
  List<TimeFormatChoice> get timeWrites => List.unmodifiable(_timeWrites);

  /// Every value passed to [writeDateFormat], in call order.
  List<DateFormatChoice> get dateWrites => List.unmodifiable(_dateWrites);

  @override
  Future<TimeFormatChoice> readTimeFormat() async => timeFormat;

  @override
  Future<void> writeTimeFormat(TimeFormatChoice choice) async {
    timeFormat = choice;
    _timeWrites.add(choice);
  }

  @override
  Future<DateFormatChoice> readDateFormat() async => dateFormat;

  @override
  Future<void> writeDateFormat(DateFormatChoice choice) async {
    dateFormat = choice;
    _dateWrites.add(choice);
  }
}
