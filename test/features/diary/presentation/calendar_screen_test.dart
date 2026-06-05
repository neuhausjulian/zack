// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/diary/presentation/day_cell.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../storage/data/fake_entry_reader.dart';

/// A YYYY-MM-DD folder name for [day] within [month].
String _folder(DateTime month, int day) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${month.year.toString().padLeft(4, '0')}-${two(month.month)}-'
      '${two(day)}';
}

/// A has-photo record (non-empty frames) stamped within [month] on [day].
CaptureRecord _record(DateTime month, int day) {
  final at = DateTime.utc(month.year, month.month, day, 9);
  return CaptureRecord(
    captureId: 'cap-$day',
    startedAt: at,
    frames: [
      CapturedFrame(lens: CameraLens.back, filePath: 'b.jpg', capturedAt: at),
      CapturedFrame(lens: CameraLens.front, filePath: 'f.jpg', capturedAt: at),
    ],
  );
}

/// Pumps [CalendarScreen] over an [entryReaderProvider] override seeded with
/// [days], inside a [ProviderScope] + [MaterialApp] carrying the gen-l10n
/// delegates at a fixed [locale] and the real [AppTheme]. Mirrors the capture
/// screen's pump helper.
Future<void> pumpCalendarScreen(
  WidgetTester tester, {
  required Locale locale,
  required Map<String, Map<String, dynamic>> days,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        entryReaderProvider.overrideWithValue(FakeEntryReader(days)),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CalendarScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CalendarScreen', () {
    // The screen anchors page 0 to the current month, so seed relative to now.
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month);
    final lastMonth = DateTime(now.year, now.month - 1);

    /// One current-month seeding carrying the three neutral day-states.
    Map<String, Map<String, dynamic>> seedThreeStates() => {
          _folder(thisMonth, 5): fakeHasPhotoDay(_record(thisMonth, 5)),
          _folder(thisMonth, 10):
              fakeNoPhotoDay(DateTime.utc(thisMonth.year, thisMonth.month, 10)),
          _folder(thisMonth, 15): fakeUnansweredDay(
            DateTime.utc(thisMonth.year, thisMonth.month, 15, 12),
          ),
        };

    testWidgets('renders ~28-31 day cells for the current month (en)',
        (tester) async {
      await pumpCalendarScreen(
        tester,
        locale: const Locale('en'),
        days: seedThreeStates(),
      );

      // The visible page is the current month: one DayCell per day-of-month.
      final daysInMonth =
          DateTime(thisMonth.year, thisMonth.month + 1, 0).day;
      expect(daysInMonth, inInclusiveRange(28, 31));
      expect(find.byType(DayCell), findsNWidgets(daysInMonth));
    });

    testWidgets('the three neutral day-states are each present via labels (en)',
        (tester) async {
      await pumpCalendarScreen(
        tester,
        locale: const Locale('en'),
        days: seedThreeStates(),
      );

      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);

      // Each seeded state appears exactly once, found by its distinct neutral
      // Semantics label — proving has-photo / no-photo / unanswered render apart.
      expect(
        find.bySemanticsLabel(l10n.calendarDayHasPhotoLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.calendarDayNoPhotoLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.calendarDayUnansweredLabel),
        findsOneWidget,
      );
    });

    testWidgets('a corrupt day renders neutrally as unknown, not an error (en)',
        (tester) async {
      await pumpCalendarScreen(
        tester,
        locale: const Locale('en'),
        days: {
          ...seedThreeStates(),
          _folder(thisMonth, 20): corruptEntryJson,
        },
      );

      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);

      // The corrupt day is isolated to a neutral unknown cell; the grid still
      // renders every day rather than blanking.
      expect(
        find.bySemanticsLabel(l10n.calendarDayUnknownLabel),
        findsOneWidget,
      );
      final daysInMonth =
          DateTime(thisMonth.year, thisMonth.month + 1, 0).day;
      expect(find.byType(DayCell), findsNWidgets(daysInMonth));
    });

    testWidgets('horizontal swipe pages to the adjacent (previous) month (en)',
        (tester) async {
      await pumpCalendarScreen(
        tester,
        locale: const Locale('en'),
        days: seedThreeStates(),
      );

      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);

      String monthLabel(DateTime m) {
        // Mirrors the screen's intl.DateFormat.yMMMM('en') label.
        const names = [
          'January', 'February', 'March', 'April', 'May', 'June',
          'July', 'August', 'September', 'October', 'November', 'December',
        ];
        return '${names[m.month - 1]} ${m.year}';
      }

      // The current month label is in the AppBar title.
      expect(
        find.text('${l10n.calendarScreenTitle} · ${monthLabel(thisMonth)}'),
        findsOneWidget,
      );

      // Swipe left (drag toward negative x) advances the PageView one page,
      // which steps one month into the past.
      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(
        find.text('${l10n.calendarScreenTitle} · ${monthLabel(lastMonth)}'),
        findsOneWidget,
      );
      expect(
        find.text('${l10n.calendarScreenTitle} · ${monthLabel(thisMonth)}'),
        findsNothing,
      );
    });

    testWidgets('renders the three states under de locale too', (tester) async {
      await pumpCalendarScreen(
        tester,
        locale: const Locale('de'),
        days: seedThreeStates(),
      );

      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);

      expect(
        find.bySemanticsLabel(l10n.calendarDayHasPhotoLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.calendarDayUnansweredLabel),
        findsOneWidget,
      );
    });
  });
}
