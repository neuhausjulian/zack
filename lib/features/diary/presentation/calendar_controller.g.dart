// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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
/// Returned as a `family` keyed by [month] so [CalendarScreen]'s PageView can
/// watch one provider per page and Riverpod caches each resolved month
/// independently. Only the year and month of [month] matter; the day/time
/// components are ignored by the YYYY-MM filter. Days with no folder are absent
/// from the map and render as the neutral empty cell.

@ProviderFor(calendarMonth)
final calendarMonthProvider = CalendarMonthFamily._();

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
/// Returned as a `family` keyed by [month] so [CalendarScreen]'s PageView can
/// watch one provider per page and Riverpod caches each resolved month
/// independently. Only the year and month of [month] matter; the day/time
/// components are ignored by the YYYY-MM filter. Days with no folder are absent
/// from the map and render as the neutral empty cell.

final class CalendarMonthProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<int, DayState>>,
          Map<int, DayState>,
          FutureOr<Map<int, DayState>>
        >
    with
        $FutureModifier<Map<int, DayState>>,
        $FutureProvider<Map<int, DayState>> {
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
  /// Returned as a `family` keyed by [month] so [CalendarScreen]'s PageView can
  /// watch one provider per page and Riverpod caches each resolved month
  /// independently. Only the year and month of [month] matter; the day/time
  /// components are ignored by the YYYY-MM filter. Days with no folder are absent
  /// from the map and render as the neutral empty cell.
  CalendarMonthProvider._({
    required CalendarMonthFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'calendarMonthProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$calendarMonthHash();

  @override
  String toString() {
    return r'calendarMonthProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Map<int, DayState>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<int, DayState>> create(Ref ref) {
    final argument = this.argument as DateTime;
    return calendarMonth(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CalendarMonthProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$calendarMonthHash() => r'ef939d3cb15920866292b319254e82a2fa4d2027';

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
/// Returned as a `family` keyed by [month] so [CalendarScreen]'s PageView can
/// watch one provider per page and Riverpod caches each resolved month
/// independently. Only the year and month of [month] matter; the day/time
/// components are ignored by the YYYY-MM filter. Days with no folder are absent
/// from the map and render as the neutral empty cell.

final class CalendarMonthFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Map<int, DayState>>, DateTime> {
  CalendarMonthFamily._()
    : super(
        retry: null,
        name: r'calendarMonthProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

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
  /// Returned as a `family` keyed by [month] so [CalendarScreen]'s PageView can
  /// watch one provider per page and Riverpod caches each resolved month
  /// independently. Only the year and month of [month] matter; the day/time
  /// components are ignored by the YYYY-MM filter. Days with no folder are absent
  /// from the map and render as the neutral empty cell.

  CalendarMonthProvider call(DateTime month) =>
      CalendarMonthProvider._(argument: month, from: this);

  @override
  String toString() => r'calendarMonthProvider';
}
