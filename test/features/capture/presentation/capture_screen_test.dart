// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
    testWidgets('idle shows Spontan shutter + dual preview slots (en)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final context = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(context);

      // The Spontan shutter resolves the ARB string.
      expect(find.text(l10n.captureSpontan), findsOneWidget);

      // The back preview slot resolved the fake's keyed placeholder widget.
      expect(
        find.byKey(const ValueKey('fake-camera-preview')),
        findsWidgets,
      );

      // Both preview Semantics labels are present.
      expect(
        find.bySemanticsLabel(l10n.capturePreviewBackLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.capturePreviewFrontLabel),
        findsOneWidget,
      );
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

      // Tap the Spontan shutter. onPressed is fire-and-forget and the persist
      // phase paints an indefinite spinner, so settle by pumping real-time
      // frames (bounded) until the controller leaves the in-flight phases — a
      // pumpAndSettle() here would deadlock against the spinner.
      await tester.tap(find.text(AppLocalizations.of(element).captureSpontan));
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
      await tester.tap(find.text(l10n.captureSpontan));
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
      // Settle the extended-FAB label cross-fade so the old "Capture now" label
      // is fully gone before asserting (the spinner is gone once persisted, so
      // this settles cleanly).
      await tester.pumpAndSettle();

      // The "take another" affordance is present and the shutter is NOT (the
      // bug was a stuck confirm screen with no way forward).
      expect(find.text(l10n.captureTakeAnother), findsOneWidget);
      expect(find.text(l10n.captureSpontan), findsNothing);

      // Tapping it returns the screen to idle: the Spontan shutter is back.
      await tester.tap(find.text(l10n.captureTakeAnother));
      await tester.pumpAndSettle();

      expect(
        container.read(captureControllerProvider),
        isA<CaptureIdle>(),
      );
      expect(find.text(l10n.captureSpontan), findsOneWidget);
      expect(find.text(l10n.captureTakeAnother), findsNothing);
    });
  });
}
