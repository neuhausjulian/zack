// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:zack/features/diary/presentation/calendar_controller.dart';
import 'package:zack/features/diary/presentation/month_grid.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The diary's home surface (`/` route): a paged month-grid calendar whose day
/// cells render the three neutral day-states resolved from
/// `entryReaderProvider` under the VM, with horizontal swipe paging between
/// months (the slice goal).
///
/// Owns a bounded reversed [PageView]: page 0 is the current month and each
/// page back is one earlier month. The view is `reverse:true`, so the user
/// swipes RIGHT to reach an earlier month (the natural calendar gesture) and
/// LEFT to return toward the current month; future paging stops at the current
/// month so the diary never pages into the empty future. The [AppBar] shows the
/// boot-proof
/// [AppLocalizations.calendarScreenTitle] plus the currently-paged month label
/// (`intl` [DateFormat.yMMMM]) and a capture affordance
/// ([AppLocalizations.calendarOpenCaptureLabel]) that `go()`s to `/capture`,
/// keeping capture reachable from the home surface in both locales (the
/// boot-reachability proof).
///
/// Each page watches `calendarMonth(thatMonth)` and paints a [MonthGrid] from
/// the resolved map. The provider is an AsyncValue: while loading it renders a
/// neutral month grid (an empty map — no spinner-blanked page), and an error
/// resolves to the same neutral empty grid rather than an alarm surface, since
/// a corrupt day is already isolated to a neutral cell by the reader (S01/S02)
/// and never reaches here as an error.
class CalendarScreen extends ConsumerStatefulWidget {
  /// Creates the calendar home screen.
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  /// The number of months the user can page back through (page 0 = current
  /// month, the last page = [_monthSpan] - 1 months ago). Bounded so the
  /// PageView is finite and never pages into the open-ended past or future.
  static const int _monthSpan = 24;

  late final PageController _controller;

  /// The month anchoring page 0 (the first of the current month at build time),
  /// so a page index maps deterministically to `anchor - index months`.
  late final DateTime _anchorMonth;

  /// The currently-visible page's month, mirrored into state so the AppBar
  /// month label tracks swipes.
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _anchorMonth = DateTime(now.year, now.month);
    _visibleMonth = _anchorMonth;
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The month shown on page [index]: page 0 is the anchor (current) month and
  /// each later page steps one month into the past.
  DateTime _monthForPage(int index) =>
      DateTime(_anchorMonth.year, _anchorMonth.month - index);

  /// The YYYY-MM-DD day-folder name for [day] within [month] — the zero-padded
  /// shape the EntryReader seam keys days by, reconstructed from the calendar's
  /// (month, day) so a tapped cell routes to the right `/day/<folder>`.
  static String _dayFolder(DateTime month, int day) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${month.year.toString().padLeft(4, '0')}-${two(month.month)}-'
        '${two(day)}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final monthLabel = DateFormat.yMMMM(locale).format(_visibleMonth);

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.calendarScreenTitle} · $monthLabel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.photo_camera_outlined),
            tooltip: l10n.calendarCaptureTooltip,
            onPressed: () => context.go('/capture'),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.calendarSettingsTooltip,
            onPressed: () => context.go('/settings'),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: _monthSpan,
        // reverse:true flips the swipe gesture to the natural calendar
        // direction — swipe RIGHT (drag toward +x) steps to the previous
        // (older) month, swipe LEFT toward the current month — while page 0
        // stays the current month and higher pages stay older months, so the
        // "never page into the empty future" bound is untouched (only the
        // gesture is reversed, not the month math).
        reverse: true,
        onPageChanged: (index) =>
            setState(() => _visibleMonth = _monthForPage(index)),
        itemBuilder: (context, index) {
          final month = _monthForPage(index);
          final monthState = ref.watch(calendarMonthProvider(month));
          // Neutral loading/error: paint an empty grid rather than blanking the
          // page. A corrupt day is already a neutral cell upstream, so an error
          // here (unexpected) still renders quietly, never an alarm surface.
          final days = monthState.value ?? const <int, DayState>{};
          return Padding(
            padding: const EdgeInsets.all(8),
            child: MonthGrid(
              month: month,
              days: days,
              // Tapping a populated day routes to its detail view, keyed by the
              // reconstructed YYYY-MM-DD folder (the same zero-padded shape the
              // reader/seam uses).
              onDaySelected: (day) =>
                  context.go('/day/${_dayFolder(month, day)}'),
            ),
          );
        },
      ),
    );
  }
}
