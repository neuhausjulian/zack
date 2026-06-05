// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:zack/core/theme/app_primitives.dart';
import 'package:zack/features/diary/presentation/day_cell.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

/// A pure, plugin-free month grid: a localized weekday header row above the
/// month's day cells, each painted from [days] by [DayCell].
///
/// Lays out a fixed 7-column grid (one column per weekday). The first row is
/// the localized weekday short names (`intl` [DateFormat.E]) for the ambient
/// locale; below it the day cells run 1..N for [month], offset by the month's
/// first weekday so the 1st lands under its real weekday column. [days] maps
/// day-of-month to its resolved neutral [DayState]; a day absent from the map
/// renders as the neutral empty cell ([DayCell] with a null state). The
/// inter-cell gap is the existing `space.1` primitive.
///
/// Stateless and reader-free: it takes the already-resolved [days] map so the
/// AsyncValue resolution lives in `CalendarScreen`, keeping this widget a pure
/// function of (month, map) that the widget test can pump directly.
class MonthGrid extends StatelessWidget {
  /// Creates the grid for [month] painting each day from [days].
  const MonthGrid({required this.month, required this.days, super.key});

  /// Any instant within the month to render; only year and month are used.
  final DateTime month;

  /// Resolved `day-of-month -> DayState` for the populated days of [month].
  final Map<int, DayState> days;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final weekdayFormat = DateFormat.E(locale);

    // DateTime.weekday is 1=Mon..7=Sun; the grid columns run Mon..Sun to match.
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final firstWeekday = DateTime(month.year, month.month).weekday; // 1..7
    final leadingBlanks = firstWeekday - 1; // empty slots before day 1

    // Localized weekday short names for the header, Mon..Sun. Built from a
    // known Monday (2024-01-01) so the labels follow the locale regardless of
    // today's weekday.
    final monday = DateTime(2024);
    final headerCells = <Widget>[
      for (var i = 0; i < 7; i++)
        Center(
          child: Text(
            weekdayFormat.format(monday.add(Duration(days: i))),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
    ];

    // Leading blanks to offset the 1st, then one DayCell per day-of-month,
    // padded to a whole number of 7-column weeks so the final row is complete.
    final slots = <Widget>[
      for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
      for (var day = 1; day <= daysInMonth; day++)
        DayCell(day: day, state: days[day]),
    ];
    while (slots.length % 7 != 0) {
      slots.add(const SizedBox.shrink());
    }

    // Eager Column-of-Rows rather than a lazy GridView: every DayCell is laid
    // out unconditionally (a GridView lazily builds only the rows that fit the
    // viewport, which would drop the month's final rows when the page is
    // short). The header takes its natural height; the week rows share the
    // remaining page height equally via Expanded, so the grid always fits the
    // bounded page with no overflow and no inner scroll view (which would eat
    // the PageView swipe), keeping every cell's Semantics on-screen.
    final weekChunks = <List<Widget>>[
      for (var start = 0; start < slots.length; start += 7)
        slots.sublist(start, start + 7),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GridRow(children: headerCells),
        for (final week in weekChunks)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: AppPrimitives.space1),
              child: _GridRow(children: week),
            ),
          ),
      ],
    );
  }
}

/// One equal-width 7-column row of the grid: each child wrapped in [Expanded]
/// with the `space.1` inter-cell gap, so columns stay aligned across rows.
class _GridRow extends StatelessWidget {
  const _GridRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: AppPrimitives.space1),
          Expanded(child: children[i]),
        ],
      ],
    );
  }
}
