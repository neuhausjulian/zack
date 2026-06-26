// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/data/location_source_provider.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_reader.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../data/fake_camera_platform.dart';
import '../data/fake_location_source.dart';

/// Pumps [CaptureScreen] over a [FakeCameraPlatform] override so the camera
/// preview/capture seam resolves to deterministic, hardware-free fakes (the
/// real adapter is never invoked under the VM). Mirrors the placeholder
/// screen's pump helper: a [ProviderScope], a [MaterialApp] carrying the
/// gen-l10n delegates + a fixed [locale], and the real [AppTheme].
///
/// Pass [entryRepository] and [geoStore] to also override the persist seams —
/// needed by any test that taps the shutter, since T03 routes
/// `captureSequential()` straight into persist (an un-overridden
/// `entryRepositoryProvider` resolves to the SAF-backed adapter, unusable under
/// the VM). When [entryRepository] is supplied, the schedule-state seam is also
/// overridden (a no-plan [FakeScheduleStateStore] by default, or the provided
/// [scheduleStore]) so persistRecord's scheduled-vs-spontaneous read never
/// touches the shared_preferences-backed real store under the VM. The
/// `LocationSource` seam is overridden alongside it (a null-fix
/// [FakeLocationSource]) so the geo-ON persist path never reaches the real
/// LocationManager MethodChannel under the VM. Tests that only exercise
/// idle/missed states (no persist) can omit them.
Future<void> pumpCaptureScreen(
  WidgetTester tester, {
  required Locale locale,
  required FakeCameraPlatform fake,
  FakeEntryRepository? entryRepository,
  FakeGeoTagPreferenceStore? geoStore,
  FakeScheduleStateStore? scheduleStore,
  EntryReader? entryReader,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(fake),
        if (entryRepository != null)
          entryRepositoryProvider.overrideWithValue(entryRepository),
        if (geoStore != null)
          geoTagPreferenceStoreProvider.overrideWithValue(geoStore),
        if (entryReader != null)
          entryReaderProvider.overrideWithValue(entryReader),
        if (entryRepository != null)
          scheduleStateStoreProvider
              .overrideWithValue(scheduleStore ?? FakeScheduleStateStore()),
        if (entryRepository != null)
          locationSourceProvider.overrideWithValue(FakeLocationSource()),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CaptureScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CaptureScreen', () {
    testWidgets('idle shows the round shutter + single live preview (en)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final context = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(context);

      // The shutter is now a round camera-icon FAB, not the old "Spontan" text
      // button.
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
      expect(find.text(l10n.captureSpontan), findsNothing);

      // The single live preview slot resolved the fake's keyed placeholder.
      expect(
        find.byKey(const ValueKey('fake-camera-preview')),
        findsWidgets,
      );

      // One (back) preview Semantics label; the front split slot is gone.
      expect(
        find.bySemanticsLabel(l10n.capturePreviewBackLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.capturePreviewFrontLabel),
        findsNothing,
      );

      // A leading close (X) returns to the calendar home.
      expect(find.byIcon(Icons.close), findsOneWidget);
    });

    testWidgets(
        'the first shutter tap captures back and parks awaiting the second, '
        'showing the captured back frame in a PiP corner (en)', (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);
      final container = ProviderScope.containerOf(element);

      // Tap the round shutter once: captureFirst snaps the back frame and parks
      // in awaitingSecond. Bounded real-time settle (the open/capture awaits).
      await tester.tap(find.byIcon(Icons.photo_camera));
      await _settleUntilSteady(tester, container);

      expect(
        container.read(captureControllerProvider),
        isA<CaptureAwaitingSecond>(),
      );
      // The captured back frame is shown minimized in the PiP corner, and the
      // round shutter is still offered for the second (front) snap.
      expect(
        find.bySemanticsLabel(l10n.captureFirstFramePipLabel),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    });

    testWidgets(
        'the second shutter tap captures front, persists the pair, and lands '
        'on review with keep / delete / retake (no alarm-red) (en)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));

      // Geo ON so the strip path is skipped on the fake's stub bytes.
      await pumpCaptureScreen(
        tester,
        locale: const Locale('en'),
        fake: fake,
        entryRepository: repo,
        geoStore: FakeGeoTagPreferenceStore(enabled: true),
      );

      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);
      final container = ProviderScope.containerOf(element);

      // Two-step: tap to capture back, then tap again to capture front+persist.
      await tester.tap(find.byIcon(Icons.photo_camera));
      await _settleUntilSteady(tester, container);
      expect(
        container.read(captureControllerProvider),
        isA<CaptureAwaitingSecond>(),
        reason: 'precondition: back captured, awaiting second',
      );

      await tester.tap(find.byIcon(Icons.photo_camera));
      await _settleUntilSteady(tester, container);

      // The pair persisted and landed on the REVIEW surface.
      expect(
        container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
      );
      // Both captured frames are shown, raw and unfiltered (FR-11).
      expect(find.byType(Image), findsNWidgets(2));
      expect(find.byType(ColorFiltered), findsNothing);
      // The three review actions are present.
      expect(find.text(l10n.captureReviewKeepLabel), findsOneWidget);
      expect(find.text(l10n.captureReviewDeleteLabel), findsOneWidget);
      expect(find.text(l10n.captureReviewRetakeLabel), findsOneWidget);

      // No alarm-red anywhere on the review.
      final error = Theme.of(element).colorScheme.error;
      for (final i in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(i.color, isNot(error));
      }
    });

    testWidgets(
        'keep on the review returns to the idle shutter (pair stays saved)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));
      // A reader fake so the (un-tapped) delete path has a seam; keep must NOT
      // touch it.
      final reader = FakeEntryReader(const <String, Map<String, dynamic>>{});

      await pumpCaptureScreen(
        tester,
        locale: const Locale('en'),
        fake: fake,
        entryRepository: repo,
        geoStore: FakeGeoTagPreferenceStore(enabled: true),
        entryReader: reader,
      );

      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);
      final container = ProviderScope.containerOf(element);

      // Drive a full two-step capture to the review.
      await tester.tap(find.byIcon(Icons.photo_camera));
      await _settleUntilSteady(tester, container);
      await tester.tap(find.byIcon(Icons.photo_camera));
      await _settleUntilSteady(tester, container);
      expect(
        container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
        reason: 'precondition: under review',
      );

      // Keep -> back to idle with the round shutter offered again.
      await tester.tap(find.text(l10n.captureReviewKeepLabel));
      await _settleUntilSteady(tester, container);

      expect(
        container.read(captureControllerProvider),
        isA<CaptureIdle>(),
      );
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    });

    testWidgets('the leading close (X) navigates back to the calendar home (/)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      // A two-route GoRouter starting on /capture: tapping the X must land on
      // the home route. The home route renders a keyed sentinel so the test can
      // assert arrival without depending on the real CalendarScreen's seams.
      final router = GoRouter(
        initialLocation: '/capture',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const Scaffold(body: Text('home', key: ValueKey('home'))),
          ),
          GoRoute(
            path: '/capture',
            builder: (_, _) => const CaptureScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [cameraPlatformProvider.overrideWithValue(fake)],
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

      // On the capture screen with its close affordance.
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Landed on the home route; the capture screen is gone.
      expect(find.byKey(const ValueKey('home')), findsOneWidget);
      expect(find.byType(CaptureScreen), findsNothing);
    });
  });
}

/// Pumps bounded real-time frames until the controller settles out of the
/// in-flight phases (capturing / persisting), draining the fire-and-forget
/// capture + persist + preview-open awaits. A `pumpAndSettle()` would deadlock
/// against the persist spinner, so this polls the controller state instead.
Future<void> _settleUntilSteady(
  WidgetTester tester,
  ProviderContainer container,
) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
    final s = container.read(captureControllerProvider);
    if (s is! CaptureCapturing && s is! CapturePersisting) {
      break;
    }
  }
}
