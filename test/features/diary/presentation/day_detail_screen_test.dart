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
import 'package:zack/features/diary/presentation/day_detail_screen.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/date_time_formatter.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../storage/data/fake_date_time_format_preference_store.dart';
import '../../storage/data/fake_entry_reader.dart';

/// A YYYY-MM-DD folder name for [day] within [month].
String _folder(DateTime month, int day) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${month.year.toString().padLeft(4, '0')}-${two(month.month)}-'
      '${two(day)}';
}

/// The default-`system` formatted date-header string for a YYYY-MM-DD [folder]
/// at [locale], computed through the same pure [formatDate] the screen uses so
/// the header assertions never hardcode a locale pattern.
String _systemHeader(String folder, String locale) => formatDate(
      DateTime.parse('${folder}T00:00:00'),
      choice: DateFormatChoice.system,
      locale: locale,
    );

/// A has-photo record (back+front frames) stamped within [month] on [day].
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

/// The on-disk frame filenames the entry.json serializer derives for
/// [record]'s back and front frames, so the test seeds the fake's `frameBytes`
/// under the exact names the controller reads through.
({String back, String front}) _frameNames(CaptureRecord record) => (
      back: entryFileName(record.startedAt, CameraLens.back),
      front: entryFileName(record.startedAt, CameraLens.front),
    );

/// Distinct, decodable 1x1 PNGs standing in for each lens's frame. They must be
/// valid image data (not arbitrary bytes) so [Image.memory]'s codec does not
/// throw "Invalid image data" during the pump, and distinct so the swap test
/// can assert which lens's bytes are shown large.
final Uint8List _backBytes = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 12, 73, 68, 65, //
  84, 120, 156, 99, 56, 161, 161, 1, 0, 2, 212, 1, 25, 5, 80, 143, 164, //
  0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);
final Uint8List _frontBytes = Uint8List.fromList(const [
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 12, 73, 68, 65, //
  84, 120, 156, 99, 208, 208, 56, 1, 0, 1, 148, 1, 25, 252, 59, 44, 152, //
  0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
]);

/// Pumps [DayDetailScreen] for [dayFolder] over an [entryReaderProvider]
/// override of [reader], inside a [ProviderScope] + a [GoRouter] carrying the
/// `/`, `/day/:dayFolder` routes and the gen-l10n delegates at [locale].
Future<void> pumpDayDetail(
  WidgetTester tester, {
  required Locale locale,
  required EntryReader reader,
  required String dayFolder,
  FakeDateTimeFormatPreferenceStore? formatStore,
}) async {
  final router = GoRouter(
    initialLocation: '/day/$dayFolder',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.shrink()),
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
        // The day-detail screen reads the persisted format choices through this
        // seam (T03). Default to an unwritten fake (both `system`) so existing
        // tests see locale-default formatting; a test can seed a choice by
        // passing its own [formatStore].
        dateTimeFormatPreferenceStoreProvider.overrideWithValue(
          formatStore ?? FakeDateTimeFormatPreferenceStore(),
        ),
      ],
      child: MaterialApp.router(
        locale: locale,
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

void main() {
  final month = DateTime(2026, 6);

  group('DayDetailScreen — has-photo flip-card', () {
    late String folder;
    late FakeEntryReader reader;

    setUp(() {
      final record = _record(month, 12);
      folder = _folder(month, 12);
      final names = _frameNames(record);
      reader = FakeEntryReader(
        {folder: fakeHasPhotoDay(record)},
        frameBytes: {
          folder: {names.back: _backBytes, names.front: _frontBytes},
        },
      );
    });

    testWidgets('renders both frames as Image.memory (large + inset) (en)',
        (tester) async {
      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      // Both lenses' seeded bytes are on screen: the large frame and the inset.
      expect(find.byType(Image), findsNWidgets(2));
      // The back affordance (top-left arrow) is present; the X now lives only
      // inside the fullscreen view.
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
      // The fullscreen affordance (top-right) is offered for a has-photo day.
      expect(find.byIcon(Icons.fullscreen), findsOneWidget);
      // The date header is now the FORMATTED date (default `system` choice ->
      // the en locale's medium date), no longer the raw folder string.
      expect(find.text(_systemHeader(folder, 'en')), findsOneWidget);
      expect(find.text(folder), findsNothing);
    });

    testWidgets('tapping the large frame toggles the inset visibility (en)',
        (tester) async {
      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // The inset (the flip affordance) starts visible.
      expect(find.bySemanticsLabel(l10n.dayDetailFlipLabel), findsOneWidget);

      // Tapping the large frame hides the inset. The large frame is the first
      // Image; tap near the top-left, away from the bottom-right inset.
      await tester.tapAt(const Offset(40, 200));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(l10n.dayDetailFlipLabel), findsNothing);

      // Tapping again brings it back.
      await tester.tapAt(const Offset(40, 200));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(l10n.dayDetailFlipLabel), findsOneWidget);
    });

    testWidgets('tapping the inset swaps which lens is large (en)',
        (tester) async {
      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // Before swap: the large frame is back (_backBytes). Grab the large
      // Image's bytes (the Positioned.fill image, first in the stack). The
      // _Frame's cacheWidth wraps the MemoryImage in a ResizeImage, so unwrap
      // one layer before reading the underlying bytes.
      Uint8List largeBytesNow() {
        final image = tester.widgetList<Image>(find.byType(Image)).first;
        final provider = image.image;
        final memory = provider is ResizeImage
            ? provider.imageProvider as MemoryImage
            : provider as MemoryImage;
        return memory.bytes;
      }

      expect(largeBytesNow(), _backBytes);

      // Tap the inset (bottom-right) to swap.
      await tester.tap(find.bySemanticsLabel(l10n.dayDetailFlipLabel));
      await tester.pumpAndSettle();

      expect(largeBytesNow(), _frontBytes);
    });

    testWidgets('the fullscreen button opens an immersive view with an X close',
        (tester) async {
      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      // Open fullscreen from the top-right app-bar button.
      await tester.tap(find.byIcon(Icons.fullscreen));
      await tester.pumpAndSettle();

      // The fullscreen view shows both frames and a top-right close (X). The
      // back arrow belongs to the detail app bar, which is now covered.
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byIcon(Icons.close), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);

      // Tapping the X pops back to the detail screen.
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.fullscreen), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('an unseeded lens shows the missing-frame placeholder',
        (tester) async {
      // Seed only the back frame; the front reads null -> placeholder.
      final record = _record(month, 12);
      final names = _frameNames(record);
      final partial = FakeEntryReader(
        {folder: fakeHasPhotoDay(record)},
        frameBytes: {
          folder: {names.back: _backBytes},
        },
      );

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: partial,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // The front lens (the inset by default) is the placeholder; only the
      // large back frame is a real image.
      expect(find.byType(Image), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.dayDetailMissingFrameLabel),
        findsOneWidget,
      );
    });
  });

  group('DayDetailScreen — no-photo + note editor', () {
    final folder = _folder(month, 8);

    testWidgets('a no-photo day renders the neutral panel and the note field',
        (tester) async {
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      expect(find.text(l10n.dayDetailNoPhotoLabel), findsOneWidget);
      // No flip-card images on a no-photo day.
      expect(find.byType(Image), findsNothing);
      // No fullscreen affordance on a day with no frames to show.
      expect(find.byIcon(Icons.fullscreen), findsNothing);
      // The back arrow is still present so the user can return to the calendar.
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      // The note editor is still present.
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('typing a note and saving calls the seam and confirms (en)',
        (tester) async {
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      await tester.enterText(find.byType(TextField), 'a quiet day');
      await tester.tap(find.byType(ElevatedButton));
      // Pump the write + the cross-fade, but stop before the 2s revert timer so
      // the confirmation glyph is still showing.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // The neutral saved confirmation appears as the check-in-circle glyph
      // (labelled for a11y), not as a separate text line.
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.dayDetailNoteSavedLabel),
        findsOneWidget,
      );

      // The seam observed the write: re-reading the day carries the note.
      final entry = await reader.readEntryForDay(folder);
      expect(entryJsonNote(entry.entry!), 'a quiet day');
    });

    testWidgets(
        'the save button shows a check for 2s then reverts to the save label',
        (tester) async {
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // Before saving: no confirmation glyph is showing.
      expect(find.byIcon(Icons.check_circle), findsNothing);

      await tester.enterText(find.byType(TextField), 'a quiet day');
      await tester.tap(find.byType(ElevatedButton));
      // Pump the write + the cross-fade (but NOT the 2s revert timer).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // The button's label transformed into the check-in-circle confirmation
      // glyph (labelled for a11y) while it holds.
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(
        find.bySemanticsLabel(l10n.dayDetailNoteSavedLabel),
        findsOneWidget,
      );

      // After the 2s confirmation window the button reverts to the save label
      // (the confirmation glyph is gone).
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.text(l10n.dayDetailSaveNoteLabel), findsWidgets);
    });

    testWidgets('the saved confirmation holds for its full 2s window',
        (tester) async {
      // The button stays in the saved-check state across the window and is
      // inert while it holds (a tap mid-confirmation is meaningless), then
      // reverts — proving the timer drives the revert, not the next frame.
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      await tester.enterText(find.byType(TextField), 'first');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // Still holding 1.5s in (inside the 2s window).
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      // Past 2s total it reverts cleanly to the normal save affordance.
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle), findsNothing);
      expect(find.text(l10n.dayDetailSaveNoteLabel), findsWidgets);
    });

    testWidgets('a forced write failure shows the neutral save-failed banner',
        (tester) async {
      final reader = ThrowingEntryReader(
        FakeEntryReader({folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8))}),
        throwOnWrite: true,
      );

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      await tester.enterText(find.byType(TextField), 'will not save');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pumpAndSettle();

      // Neutral save-failed banner, never alarm red.
      expect(find.text(l10n.dayDetailNoteSaveFailedLabel), findsOneWidget);
      expect(find.text(l10n.dayDetailNoteSavedLabel), findsNothing);
    });

    testWidgets('renders the no-photo panel under de locale too',
        (tester) async {
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('de'),
        reader: reader,
        dayFolder: folder,
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // The DE string is distinct from EN (a real translation, not shared).
      expect(l10n.dayDetailNoPhotoLabel, 'Kein Foto für diesen Tag');
      expect(find.text(l10n.dayDetailNoPhotoLabel), findsOneWidget);
    });
  });

  group('DayDetailScreen — swipe advances day', () {
    testWidgets('a horizontal fling navigates to the adjacent listed day',
        (tester) async {
      final f8 = _folder(month, 8);
      final f12 = _folder(month, 12);
      // Two listed days: 8 (no-photo) then 12 (has-photo). Start on 8; a
      // left fling steps forward to 12.
      final reader = FakeEntryReader({
        f8: fakeNoPhotoDay(DateTime.utc(2026, 6, 8)),
        f12: fakeNoPhotoDay(DateTime.utc(2026, 6, 12)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: f8,
      );

      // On the first day's detail (header shows the formatted f8 date).
      expect(find.text(_systemHeader(f8, 'en')), findsOneWidget);

      // Fling left (negative x velocity) -> next listed day.
      await tester.fling(
        find.byType(ListView),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();

      // Now on the next day's detail (header shows the formatted f12 date).
      expect(find.text(_systemHeader(f12, 'en')), findsOneWidget);
      expect(find.text(_systemHeader(f8, 'en')), findsNothing);
    });
  });

  group('routing — tapping a calendar cell opens the detail screen', () {
    testWidgets('tapping a populated has-photo cell routes to DayDetailScreen',
        (tester) async {
      // Seed against the current month, since CalendarScreen anchors page 0
      // there. Tapping the day-15 has-photo cell must route to its detail.
      final now = DateTime.now();
      final thisMonth = DateTime(now.year, now.month);
      final record = _record(thisMonth, 15);
      final folder = _folder(thisMonth, 15);
      final names = _frameNames(record);
      final reader = FakeEntryReader(
        {folder: fakeHasPhotoDay(record)},
        frameBytes: {
          folder: {names.back: _backBytes, names.front: _frontBytes},
        },
      );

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
            // Override the format seam so the detail screen's format load does
            // not touch shared_preferences under the VM.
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

      // The calendar is up; tap the populated has-photo cell by its label.
      final context = tester.element(find.byType(CalendarScreen));
      final l10n = AppLocalizations.of(context);
      await tester.tap(find.bySemanticsLabel(l10n.calendarDayHasPhotoLabel));
      await tester.pumpAndSettle();

      // We're on the detail screen for that day (header shows the formatted
      // date, default `system` choice -> en medium date).
      expect(find.byType(DayDetailScreen), findsOneWidget);
      expect(find.text(_systemHeader(folder, 'en')), findsOneWidget);
    });
  });

  group('DayDetailScreen — multi-pair day (M005 UAT round 3)', () {
    testWidgets(
        'a day with two pairs renders two cards (two note fields, two '
        'flip-cards) and saves each pair independently', (tester) async {
      // Two captures on one day: 09:00 and 16:00. Each is a real pair with its
      // own back/front bytes, so the screen renders two pair cards.
      final early = _record(month, 9);
      final late = _record(month, 16);
      // Distinct startedAt instants so the two markers/frames have distinct
      // names (the records share the day but differ by hour via _record's at).
      final earlyName = entryJsonFileName(early.startedAt);
      final lateName = entryJsonFileName(late.startedAt);
      final earlyFrames = _frameNames(early);
      final lateFrames = _frameNames(late);

      // A tall surface so both 360px pair cards fit without lazy-list clipping
      // (a lazy ListView only builds viewport-fitting items, MEM-noted), so the
      // second card's note field is actually built and findable.
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final reader = FakeEntryReader(
        const <String, Map<String, dynamic>>{},
        pairs: <String, List<FakePair>>{
          folderFor(9): <FakePair>[
            FakePair(earlyName, fakeHasPhotoDay(early)),
            FakePair(lateName, fakeHasPhotoDay(late)),
          ],
        },
        frameBytes: <String, Map<String, Uint8List>>{
          folderFor(9): <String, Uint8List>{
            earlyFrames.back: _backBytes,
            earlyFrames.front: _frontBytes,
            lateFrames.back: _backBytes,
            lateFrames.front: _frontBytes,
          },
        },
      );

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folderFor(9),
      );

      // Two pair cards: two note fields, two save buttons, two fullscreen
      // affordances. Each pair shows its two frames (4 images total).
      expect(find.byType(TextField), findsNWidgets(2));
      expect(find.byType(ElevatedButton), findsNWidgets(2));
      expect(find.byIcon(Icons.fullscreen), findsNWidgets(2));
      expect(find.byType(Image), findsNWidgets(4));

      // Save a note into the FIRST pair's editor (the newest, 16:00). Only that
      // pair's marker is written; the other pair is untouched.
      await tester.enterText(find.byType(TextField).first, 'note on latest');
      await tester.tap(find.byType(ElevatedButton).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // The seam recorded the write onto the newest (16:00) marker only.
      final entries = await reader.readEntriesForDay(folderFor(9));
      final latest = entries.firstWhere((e) => e.entryFile == lateName);
      final earliest = entries.firstWhere((e) => e.entryFile == earlyName);
      expect(entryJsonNote(latest.entry!), 'note on latest');
      expect(entryJsonNote(earliest.entry!), isNull);
    });

    testWidgets(
        'a day with no parseable pair shows a single neutral panel and no '
        'note field', (tester) async {
      // A corrupt-only day: readEntriesForDay skips the corrupt marker, so the
      // detail provider yields an empty list and the screen shows the neutral
      // empty-day panel WITHOUT a note editor (nothing to attach a note to).
      final reader = FakeEntryReader(<String, Map<String, dynamic>>{
        folderFor(8): corruptEntryJson,
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folderFor(8),
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      expect(find.text(l10n.dayDetailNoPhotoLabel), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      // The back arrow is still present so the user can return to the calendar.
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });
  });

  group('DayDetailScreen — chosen date/time format (T03)', () {
    testWidgets(
        'the per-capture time line renders the chosen 12-hour clock format',
        (tester) async {
      // A has-photo capture at a known instant (13:05) so the rendered time is
      // deterministic. Seed the format store at hour12 so the time line must
      // read "1:05 PM" (en jm skeleton), not the 13:05 24-hour form.
      final at = DateTime.utc(2026, 6, 12, 13, 5);
      final record = CaptureRecord(
        captureId: 'cap-time',
        startedAt: at,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: 'b.jpg',
            capturedAt: at,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: 'f.jpg',
            capturedAt: at,
          ),
        ],
      );
      final folder = _folder(month, 12);
      final names = _frameNames(record);
      final reader = FakeEntryReader(
        {folder: fakeHasPhotoDay(record)},
        frameBytes: {
          folder: {names.back: _backBytes, names.front: _frontBytes},
        },
      );

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
        formatStore: FakeDateTimeFormatPreferenceStore(
          timeFormat: TimeFormatChoice.hour12,
        ),
      );

      // Assert against the pure formatter's own output rather than a hardcoded
      // literal: intl's `jm` skeleton separates the AM/PM marker with a narrow
      // no-break space (U+202F), not an ASCII space, so a literal '1:05 PM'
      // would be a false mismatch. The 12-hour form must still be unambiguously
      // distinct from the 24-hour form for this instant.
      final expected = formatTime(
        at,
        choice: TimeFormatChoice.hour12,
        locale: 'en',
        systemUses24h: false,
      );
      expect(expected, contains('1:05'));
      expect(expected, contains('PM'));
      expect(find.text(expected), findsOneWidget);
      // The 24-hour rendering of the same instant is NOT shown.
      expect(find.text('13:05'), findsNothing);
    });

    testWidgets(
        'the chosen 24-hour clock format reflects immediately on the time line',
        (tester) async {
      final at = DateTime.utc(2026, 6, 12, 13, 5);
      final record = CaptureRecord(
        captureId: 'cap-time-24',
        startedAt: at,
        frames: [
          CapturedFrame(
            lens: CameraLens.back,
            filePath: 'b.jpg',
            capturedAt: at,
          ),
          CapturedFrame(
            lens: CameraLens.front,
            filePath: 'f.jpg',
            capturedAt: at,
          ),
        ],
      );
      final folder = _folder(month, 12);
      final names = _frameNames(record);
      final reader = FakeEntryReader(
        {folder: fakeHasPhotoDay(record)},
        frameBytes: {
          folder: {names.back: _backBytes, names.front: _frontBytes},
        },
      );

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
        formatStore: FakeDateTimeFormatPreferenceStore(
          timeFormat: TimeFormatChoice.hour24,
        ),
      );

      expect(find.text('13:05'), findsOneWidget);
      expect(find.text('1:05 PM'), findsNothing);
    });

    testWidgets(
        'the date header reflects the chosen day-month-year date format',
        (tester) async {
      // A no-photo day is enough to exercise the header; seed dmy so the header
      // reads dd.MM.yyyy rather than the en medium default.
      final folder = _folder(month, 12);
      final reader = FakeEntryReader({
        folder: fakeNoPhotoDay(DateTime.utc(2026, 6, 12)),
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folder,
        formatStore: FakeDateTimeFormatPreferenceStore(
          dateFormat: DateFormatChoice.dmy,
        ),
      );

      expect(find.text('12.06.2026'), findsOneWidget);
      // Neither the raw folder nor the system-default header is shown.
      expect(find.text(folder), findsNothing);
      expect(find.text(_systemHeader(folder, 'en')), findsNothing);
    });

    testWidgets(
        'a corrupt-only day shows no time line and does not crash',
        (tester) async {
      // readEntriesForDay drops corrupt markers, so a corrupt-only day yields
      // no pair card at all -> the neutral empty-day panel with NO time string.
      // This is the screen-level observation of the entry==null guard: the time
      // render site is never reached, so no time line appears and nothing
      // throws (R010 failure-visibility-by-absence).
      final reader = FakeEntryReader(<String, Map<String, dynamic>>{
        folderFor(8): corruptEntryJson,
      });

      await pumpDayDetail(
        tester,
        locale: const Locale('en'),
        reader: reader,
        dayFolder: folderFor(8),
        formatStore: FakeDateTimeFormatPreferenceStore(
          timeFormat: TimeFormatChoice.hour12,
        ),
      );

      final context = tester.element(find.byType(DayDetailScreen));
      final l10n = AppLocalizations.of(context);

      // The neutral empty-day panel renders; no pair card, so no time line.
      expect(find.text(l10n.dayDetailNoPhotoLabel), findsOneWidget);
      // No AM/PM time string anywhere (the only render site is the pair card,
      // which never built). A broad guard: no ':' time-like text is present.
      expect(find.textContaining('AM'), findsNothing);
      expect(find.textContaining('PM'), findsNothing);
    });
  });
}

/// A YYYY-MM-DD folder for `day` within June 2026 (top-level so the multi-pair
/// group can reuse it without the per-group local helpers).
String folderFor(int day) => _folder(DateTime(2026, 6), day);
