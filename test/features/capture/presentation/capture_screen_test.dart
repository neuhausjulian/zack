// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../data/fake_camera_platform.dart';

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
/// touches the shared_preferences-backed real store under the VM. Tests that
/// only exercise idle/missed states (no persist) can omit them.
Future<void> pumpCaptureScreen(
  WidgetTester tester, {
  required Locale locale,
  required FakeCameraPlatform fake,
  FakeEntryRepository? entryRepository,
  FakeGeoTagPreferenceStore? geoStore,
  FakeScheduleStateStore? scheduleStore,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(fake),
        if (entryRepository != null)
          entryRepositoryProvider.overrideWithValue(entryRepository),
        if (geoStore != null)
          geoTagPreferenceStoreProvider.overrideWithValue(geoStore),
        if (entryRepository != null)
          scheduleStateStoreProvider
              .overrideWithValue(scheduleStore ?? FakeScheduleStateStore()),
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
        'tapping Spontan routes the capture through persist to the saved '
        'confirmation (no alarm-red), unfiltered (FR-11)', (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));

      // Geo ON so the strip path is skipped: the camera fake writes a tiny
      // non-JPEG stub that the geo-off strip would (correctly) reject. T03
      // routes captureSequential straight into persist, so the screen now ends
      // on the saved confirmation rather than the (now-unreachable via this
      // flow) result view.
      await pumpCaptureScreen(
        tester,
        locale: const Locale('en'),
        fake: fake,
        entryRepository: repo,
        geoStore: FakeGeoTagPreferenceStore(enabled: true),
      );

      final element = tester.element(find.byType(CaptureScreen));
      final container = ProviderScope.containerOf(element);

      // Tap the round camera shutter. onPressed is fire-and-forget and the
      // persist phase paints an indefinite spinner, so settle by pumping
      // real-time frames (bounded) until the controller leaves the in-flight
      // phases — a pumpAndSettle() here would deadlock against the spinner.
      await tester.tap(find.byIcon(Icons.photo_camera));
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
        final s = container.read(captureControllerProvider);
        if (s is! CaptureCapturing &&
            s is! CapturePersisting &&
            s is! CaptureIdle) {
          break;
        }
      }

      // The routed flow reached the durable terminal state and rendered the
      // calm saved-confirmation glyph.
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
      );
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);

      // No filtering anywhere in the result subtree (FR-11) and no alarm-red.
      expect(find.byType(ColorFiltered), findsNothing);
      final error = Theme.of(element).colorScheme.error;
      for (final i in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(i.color, isNot(error));
      }
    });

    testWidgets(
        'saved confirmation offers a "take another" affordance that returns '
        'to the idle shutter (no stuck confirm screen)', (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));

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

      // Drive a capture all the way to the durable saved-confirmation terminal.
      await tester.tap(find.byIcon(Icons.photo_camera));
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
        final s = container.read(captureControllerProvider);
        if (s is! CaptureCapturing &&
            s is! CapturePersisting &&
            s is! CaptureIdle) {
          break;
        }
      }
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
        reason: 'precondition: on the saved confirmation',
      );
      // Settle the FAB cross-fade so the old shutter is fully gone before
      // asserting (the spinner is gone once persisted, so this settles
      // cleanly).
      await tester.pumpAndSettle();

      // The "take another" affordance is present and the round shutter is NOT
      // (the bug was a stuck confirm screen with no way forward).
      expect(find.text(l10n.captureTakeAnother), findsOneWidget);
      expect(find.byIcon(Icons.photo_camera), findsNothing);

      // Tapping it returns the screen to idle: the round shutter is back.
      await tester.tap(find.text(l10n.captureTakeAnother));
      await tester.pumpAndSettle();

      expect(
        container.read(captureControllerProvider),
        isA<CaptureIdle>(),
      );
      expect(find.byIcon(Icons.photo_camera), findsOneWidget);
      expect(find.text(l10n.captureTakeAnother), findsNothing);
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
