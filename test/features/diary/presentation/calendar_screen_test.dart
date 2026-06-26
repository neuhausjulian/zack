// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/diary/presentation/day_cell.dart';
import 'package:zack/features/diary/presentation/day_detail_screen.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/date_time_formatter.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../storage/data/fake_date_time_format_preference_store.dart';
import '../../storage/data/fake_entry_reader.dart';

/// A YYYY-MM-DD folder name for [day] within [month].
String _folder(DateTime month, int day) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${month.year.toString().padLeft(4, '0')}-${two(month.month)}-'
      '${two(day)}';
}

/// The default-`system` formatted date-header string the [DayDetailScreen]
/// renders for a YYYY-MM-DD [folder] at [locale], via the same pure
/// [formatDate] the screen uses (so the assertion never hardcodes a pattern).
String _systemHeader(String folder, String locale) => formatDate(
      DateTime.parse('${folder}T00:00:00'),
      choice: DateFormatChoice.system,
      locale: locale,
    );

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

/// A decodable 1x1 PNG standing in for a day's real back-lens thumbnail bytes.
/// Must be valid image data (not arbitrary bytes) so the has-photo cell's
/// [Image.memory] codec does not throw during the pump. Mirrors the fixture the
/// detail-screen test uses.
final Uint8List _thumbBytes = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 12, 73, 68, 65, //
  84, 120, 156, 99, 56, 161, 161, 1, 0, 2, 212, 1, 25, 5, 80, 143, 164, //
  0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

/// The on-disk back-frame filename the entry.json serializer derives for a
/// has-photo [record], so a test can seed the fake's `frameBytes` under the
/// exact name the thumbnail seam reads through.
String _backFrameName(CaptureRecord record) =>
    entryFileName(record.startedAt, CameraLens.back);

/// Pumps [CalendarScreen] over an [entryReaderProvider] override seeded with
/// [days], inside a [ProviderScope] + [MaterialApp] carrying the gen-l10n
/// delegates at a fixed [locale] and the real [AppTheme]. Mirrors the capture
/// screen's pump helper. [frameBytes] optionally backs the fake's thumbnail
/// seam so a has-photo cell can resolve real bytes; left null, every has-photo
/// cell resolves to the neutral placeholder (data(null)).
Future<void> pumpCalendarScreen(
  WidgetTester tester, {
  required Locale locale,
  required Map<String, Map<String, dynamic>> days,
  Map<String, Map<String, Uint8List>>? frameBytes,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        entryReaderProvider
            .overrideWithValue(FakeEntryReader(days, frameBytes: frameBytes)),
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

    testWidgets(
        'a seeded has-photo day renders its real thumbnail as an Image (en)',
        (tester) async {
      // Seed exactly one has-photo day, backing its back-lens frame with real
      // decodable thumbnail bytes through the fake's thumbnail seam, plus a
      // no-photo day that must stay imageless.
      final photoRecord = _record(thisMonth, 5);
      final photoFolder = _folder(thisMonth, 5);
      final noPhotoFolder = _folder(thisMonth, 10);
      await pumpCalendarScreen(
        tester,
        locale: const Locale('en'),
        days: {
          photoFolder: fakeHasPhotoDay(photoRecord),
          noPhotoFolder: fakeNoPhotoDay(
            DateTime.utc(thisMonth.year, thisMonth.month, 10),
          ),
        },
        frameBytes: {
          photoFolder: {_backFrameName(photoRecord): _thumbBytes},
        },
      );
      // pumpAndSettle in the helper already drained the dayThumbnail future, so
      // the has-photo cell has resolved from placeholder to Image.memory.

      // Exactly one Image is on screen: the has-photo cell's resolved
      // thumbnail. The no-photo day (and every empty/neutral cell) draws no
      // Image, so the single Image proves the has-photo cell swapped its
      // placeholder for real bytes rather than every cell sprouting one.
      expect(find.byType(Image), findsOneWidget);
      // The cell's cacheWidth wraps the MemoryImage in a ResizeImage, so unwrap
      // one layer before asserting the underlying bytes match the seed.
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image;
      final memory = provider is ResizeImage
          ? provider.imageProvider as MemoryImage
          : provider as MemoryImage;
      expect(memory.bytes, equals(_thumbBytes));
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

    testWidgets('swiping right pages to the adjacent (previous) month (en)',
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

      // Swipe right (fling toward positive x). With the PageView reversed, a
      // rightward fling advances to the next page, which steps one month into
      // the past — the natural calendar gesture.
      await tester.fling(find.byType(PageView), const Offset(400, 0), 1000);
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

  group('routing — every day cell opens the detail screen', () {
    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month);

    /// Pumps the calendar at `/` over [reader] with a `/day/:dayFolder` route,
    /// so a cell tap can be asserted to land on [DayDetailScreen].
    Future<void> pumpRouted(
      WidgetTester tester, {
      required FakeEntryReader reader,
    }) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (_, _) => const CalendarScreen()),
          GoRoute(
            path: '/day/:dayFolder',
            builder: (context, state) =>
                DayDetailScreen(dayFolder: state.pathParameters['dayFolder']!),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            entryReaderProvider.overrideWithValue(reader),
            // The detail screen reached by a cell tap reads the format seam
            // (T03); override it so the load does not touch shared_preferences
            // under the VM and the header renders the locale-default date.
            dateTimeFormatPreferenceStoreProvider.overrideWithValue(
              FakeDateTimeFormatPreferenceStore(),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('tapping a no-photo day routes to its detail screen (en)',
        (tester) async {
      // A no-photo day IS listed (has a folder), so it lands in the month map
      // as DayState.noPhoto. It must be openable so the user can add a note.
      final folder = _folder(thisMonth, 10);
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(
          DateTime.utc(thisMonth.year, thisMonth.month, 10),
        ),
      });

      await pumpRouted(tester, reader: reader);

      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);
      await tester.tap(find.bySemanticsLabel(l10n.calendarDayNoPhotoLabel));
      await tester.pumpAndSettle();

      expect(find.byType(DayDetailScreen), findsOneWidget);
      // The detail header is the formatted date (default `system` choice ->
      // the en locale's medium date), not the raw folder string.
      expect(find.text(_systemHeader(folder, 'en')), findsOneWidget);
    });

    testWidgets('tapping an empty (no-folder) day routes to its detail (en)',
        (tester) async {
      // An empty day has no folder at all — absent from the month map, rendered
      // as the bare empty cell. It must still be openable so the user can write
      // a note on a day that has no capture yet.
      final reader = FakeEntryReader(const {});

      await pumpRouted(tester, reader: reader);

      // Tap day 14 by its bare number text (an empty cell has no Semantics
      // label, only the day number).
      await tester.tap(find.text('14'));
      await tester.pumpAndSettle();

      expect(find.byType(DayDetailScreen), findsOneWidget);
      // Same formatted-header assertion for the empty-day route.
      expect(
        find.text(_systemHeader(_folder(thisMonth, 14), 'en')),
        findsOneWidget,
      );
    });
  });
}
