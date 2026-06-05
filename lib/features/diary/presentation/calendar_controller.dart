// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

part 'calendar_controller.g.dart';

/// Resolves one calendar month into a `day-of-month -> DayState` map by fanning
/// the read seam across just that month's day folders (D029 fan-out).
///
/// Reads [entryReaderProvider], calls [EntryReader.listDays] once, keeps only
/// the YYYY-MM-DD folders whose `YYYY-MM` matches [month], and fans
/// [EntryReader.readEntryForDay] across them in parallel, collapsing each
/// resolved [DayEntry] to its day number and neutral [DayState]. A corrupt day
/// is already isolated to [DayState.unknown] by the reader (S01/S02), so it
/// lands in the map as a neutral cell rather than aborting the month — one bad
/// day never blanks the grid.
///
/// Returned as a `family` keyed by [month] so `CalendarScreen`'s PageView can
/// watch one provider per page and Riverpod caches each resolved month
/// independently. Only the year and month of [month] matter; the day/time
/// components are ignored by the YYYY-MM filter. Days with no folder are absent
/// from the map and render as the neutral empty cell.
@riverpod
Future<Map<int, DayState>> calendarMonth(Ref ref, DateTime month) async {
  final reader = ref.watch(entryReaderProvider);
  final prefix = _monthPrefix(month);

  final allDays = await reader.listDays();
  final monthFolders =
      allDays.where((folder) => folder.startsWith(prefix)).toList();

  // Fan readEntryForDay across the month's folders in parallel; each resolves
  // to a neutral DayState (a corrupt day is already DayState.unknown, not a
  // throw).
  final entries = await Future.wait(monthFolders.map(reader.readEntryForDay));

  final result = <int, DayState>{};
  for (final entry in entries) {
    final day = _dayOfMonth(entry.dayFolder);
    if (day != null) {
      result[day] = entry.state;
    }
  }
  return result;
}

/// The `YYYY-MM-` folder prefix for [month] (zero-padded), used to keep only
/// that month's day folders out of the full listing.
String _monthPrefix(DateTime month) {
  final year = month.year.toString().padLeft(4, '0');
  final mon = month.month.toString().padLeft(2, '0');
  return '$year-$mon-';
}

/// Parses the day-of-month out of a `YYYY-MM-DD` [folder] name, or null if the
/// trailing day token is not a 1..31 integer (a malformed folder is skipped
/// rather than crashing the month).
int? _dayOfMonth(String folder) {
  final parts = folder.split('-');
  if (parts.length != 3) {
    return null;
  }
  final day = int.tryParse(parts[2]);
  if (day == null || day < 1 || day > 31) {
    return null;
  }
  return day;
}
