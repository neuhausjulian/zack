// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/scheduling/domain/punctuality.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../../storage/data/fake_picked_tree_store.dart';
import '../../storage/data/fake_saf_folder_picker.dart';
import '../data/fake_camera_platform.dart';

/// A configurable in-memory [EntryRepository] for driving the persist-failure
/// arms deterministically.
///
/// Each call to `persist` records the `geoEnabled` flag it was handed (so a
/// test can assert the off-by-default geo wiring) and then either throws
/// [throwError] when set, or delegates to [delegate] (a real
/// [FakeEntryRepository] that writes bytes) when [throwError] is `null`. Set
/// [throwError] to `null` after the first call to model "the user fixed the
/// problem (picked/reconnected a folder) and the retry now succeeds".
class StubEntryRepository implements EntryRepository {
  StubEntryRepository({this.throwError, this.delegate});

  /// When non-null, [persist] throws this instead of writing. Null delegates to
  /// [delegate] (which must then be non-null).
  Exception? throwError;

  /// The real repository used when [throwError] is null, so the success arm
  /// writes actual back.jpg/front.jpg/entry.json bytes.
  final FakeEntryRepository? delegate;

  /// The `geoEnabled` flags handed to `persist`, in call order. Lets a test
  /// assert the controller read the off-by-default preference.
  final List<bool> geoEnabledCalls = <bool>[];

  @override
  Future<PersistedEntry> persist(
    CaptureRecord record, {
    required bool geoEnabled,
    Punctuality? punctuality,
  }) async {
    geoEnabledCalls.add(geoEnabled);
    final error = throwError;
    if (error != null) {
      throw error;
    }
    return delegate!
        .persist(record, geoEnabled: geoEnabled, punctuality: punctuality);
  }

  @override
  Future<PersistedEntry> persistMissed(DateTime plannedAt) async {
    final error = throwError;
    if (error != null) {
      throw error;
    }
    return delegate!.persistMissed(plannedAt);
  }
}

/// Builds a [CaptureRecord] over two real, decodable JPEG frames (back then
/// front) written under [dir] via `writeGpsBearingJpeg`.
///
/// The camera fake writes a tiny non-JPEG stub, which the geo-off strip path
/// (`stripGpsExif`) correctly rejects as [GeoStripFailed]; persisting a real
/// record decouples the routed-persist proof from that stub so the success and
/// geo-off arms exercise actual bytes (mirroring the entry-repo suite).
CaptureRecord buildRealRecord(Directory dir) {
  final startedAt = DateTime.now();
  final backPath = '${dir.path}/src_back.jpg';
  final frontPath = '${dir.path}/src_front.jpg';
  writeGpsBearingJpeg(backPath);
  writeGpsBearingJpeg(frontPath);
  return CaptureRecord(
    captureId: startedAt.microsecondsSinceEpoch.toString(),
    startedAt: startedAt,
    frames: [
      CapturedFrame(
        lens: CameraLens.back,
        filePath: backPath,
        capturedAt: startedAt,
      ),
      CapturedFrame(
        lens: CameraLens.front,
        filePath: frontPath,
        capturedAt: startedAt,
      ),
    ],
  );
}

/// Pumps [CaptureScreen] with all five seams overridden by VM fakes, carrying
/// the gen-l10n delegates + a fixed [locale] and the real [AppTheme] (mirrors
/// `pumpCaptureScreen`). Returns the wired [ProviderContainer] so a test can
/// drive `captureSequential()`/`persistRecord()` to completion via `await`
/// before pumping — the persist phase paints an indefinite
/// [CircularProgressIndicator], so a fire-and-forget tap + `pumpAndSettle()`
/// would deadlock against the animating spinner. Awaiting the controller then
/// `pump()`ing renders the terminal arm deterministically while still proving
/// the real screen widgets.
Future<ProviderContainer> pumpPersistScreen(
  WidgetTester tester, {
  required Locale locale,
  required FakeCameraPlatform camera,
  required EntryRepository repo,
  required FakeGeoTagPreferenceStore geoStore,
  required FakeSafFolderPicker picker,
  required FakePickedTreeStore treeStore,
  FakeScheduleStateStore? scheduleStore,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        cameraPlatformProvider.overrideWithValue(camera),
        entryRepositoryProvider.overrideWithValue(repo),
        geoTagPreferenceStoreProvider.overrideWithValue(geoStore),
        safFolderPickerProvider.overrideWithValue(picker),
        pickedTreeStoreProvider.overrideWithValue(treeStore),
        // No-plan fake by default so persistRecord's scheduled-vs-spontaneous
        // read never touches the shared_preferences-backed real store under the
        // VM; punctuality stays null and the plan is never cleared.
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
  // Settle initState's best-effort back-preview open (the fake resolves fast);
  // no persist spinner is on screen yet, so this settles cleanly.
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(CaptureScreen)));
}

void main() {
  group('CaptureScreen persist flow (routed end-to-end under fakes)', () {
    testWidgets(
        '(a) folder already set: capture writes back/front/entry.json through '
        'the repo and reaches CapturePersisted', (tester) async {
      final camera = FakeCameraPlatform();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final delegate = FakeEntryRepository();
      addTearDown(() => delegate.tree.deleteSync(recursive: true));
      final repo = StubEntryRepository(delegate: delegate);

      final container = await pumpPersistScreen(
        tester,
        locale: const Locale('en'),
        camera: camera,
        repo: repo,
        geoStore: FakeGeoTagPreferenceStore(),
        picker: FakeSafFolderPicker(),
        treeStore: FakePickedTreeStore(uri: 'content://already/picked'),
      );

      // Drive the routed persist over a real JPEG record (geo-off strip needs
      // decodable bytes). The fake repo performs async dart:io reads, which
      // only resolve inside runAsync(); then pump once to render the terminal
      // arm.
      final record = buildRealRecord(camera.tempDir);
      await tester.runAsync(
        () => container
            .read(captureControllerProvider.notifier)
            .persistRecord(record),
      );
      await tester.pump();

      // The state machine landed on the durably-persisted terminal arm.
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
      );

      // The repo wrote the three-file day folder on real bytes: a timestamped
      // back photo, front photo, then the entry.json commit marker (also
      // timestamped) — and the marker is non-empty.
      final dayDirs =
          delegate.tree.listSync().whereType<Directory>().toList();
      expect(dayDirs, hasLength(1), reason: 'one YYYY-MM-DD folder');
      final dayName = dayDirs.single.path.split(Platform.pathSeparator).last;
      expect(dayName, matches(RegExp(r'^\d{4}-\d{2}-\d{2}$')));

      final files = dayDirs.single.listSync().whereType<File>().toList();
      final backs =
          files.where((f) => f.path.endsWith('_back.jpg')).toList();
      final fronts =
          files.where((f) => f.path.endsWith('_front.jpg')).toList();
      final entries =
          files.where((f) => f.path.endsWith('_entry.json')).toList();
      expect(backs, hasLength(1), reason: 'one back photo written');
      expect(fronts, hasLength(1), reason: 'one front photo written');
      expect(entries, hasLength(1), reason: 'one entry.json commit marker');
      expect(
        entries.single.lengthSync(),
        greaterThan(0),
        reason: 'entry.json non-empty',
      );

      // The screen rebuilt into the saved-confirmation terminal arm (the calm
      // check glyph), proving the persisted state drives the UI.
      expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    });

    testWidgets(
        '(b) no folder picked: shows the pick prompt + button without '
        'throwing; pressing it writes the granted URI and re-persists',
        (tester) async {
      final camera = FakeCameraPlatform();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final delegate = FakeEntryRepository();
      addTearDown(() => delegate.tree.deleteSync(recursive: true));
      // First persist throws no-folder-picked; the retry (after the pick)
      // delegates to the real fake and succeeds.
      final repo = StubEntryRepository(
        throwError: const StorageNoFolderPicked('fake: no tree yet'),
        delegate: delegate,
      );
      final picker = FakeSafFolderPicker(pickResult: 'content://granted/tree');
      final treeStore = FakePickedTreeStore();

      final container = await pumpPersistScreen(
        tester,
        locale: const Locale('en'),
        camera: camera,
        repo: repo,
        geoStore: FakeGeoTagPreferenceStore(),
        picker: picker,
        treeStore: treeStore,
      );
      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);

      // Persist a real JPEG record so the retry (after the pick) succeeds on
      // decodable bytes rather than failing the geo-off strip.
      final record = buildRealRecord(camera.tempDir);
      await tester.runAsync(
        () => container
            .read(captureControllerProvider.notifier)
            .persistRecord(record),
      );
      await tester.pump();

      // No crash: the guided prompt + pick button are on screen, controller is
      // in the recoverable needs-folder-pick state.
      expect(
        container.read(captureControllerProvider),
        isA<CaptureNeedsFolderPick>(),
      );
      expect(find.text(l10n.captureFolderPickPrompt), findsOneWidget);
      expect(find.text(l10n.captureFolderPickButton), findsOneWidget);

      // Now the user fixes the problem so the retry persist succeeds, and taps
      // the pick button. The button's onPressed is fire-and-forget
      // (pickTree() → writeTreeUri() → persistRecord(pendingRecord)) and
      // persist does async dart:io. tap() does not await that detached chain,
      // so settle it by pumping real-time frames inside runAsync() until the
      // controller leaves the in-flight persisting state (bounded so a genuine
      // stall still fails rather than hangs).
      repo.throwError = null;
      await tester.tap(find.text(l10n.captureFolderPickButton));
      for (var i = 0; i < 50; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
        await tester.pump();
        if (container.read(captureControllerProvider) is! CapturePersisting &&
            container.read(captureControllerProvider)
                is! CaptureNeedsFolderPick) {
          break;
        }
      }

      // The picker was launched, the granted URI was persisted, and the held
      // record re-persisted to the durable terminal state.
      expect(picker.pickCount, 1);
      expect(treeStore.uri, 'content://granted/tree');
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
      );
    });

    testWidgets(
        '(c) folder unreachable: shows the reconnect message in the neutral '
        'missed token, never the alarm-red ColorScheme.error', (tester) async {
      final camera = FakeCameraPlatform();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final repo = StubEntryRepository(
        throwError: const StorageFolderUnreachable('fake: tree gone'),
      );

      final container = await pumpPersistScreen(
        tester,
        locale: const Locale('en'),
        camera: camera,
        repo: repo,
        geoStore: FakeGeoTagPreferenceStore(),
        picker: FakeSafFolderPicker(),
        treeStore: FakePickedTreeStore(uri: 'content://stale/tree'),
      );
      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);

      await tester.runAsync(
        () => container
            .read(captureControllerProvider.notifier)
            .captureSequential(),
      );
      await tester.pump();

      expect(
        container.read(captureControllerProvider),
        isA<CaptureFolderUnreachable>(),
      );

      // The neutral reconnect copy is shown, painted in ZackColors.missed.
      final zack = Theme.of(element).extension<ZackColors>()!;
      final error = Theme.of(element).colorScheme.error;
      final messageFinder = find.text(l10n.captureStorageUnreachable);
      expect(messageFinder, findsOneWidget);
      final text = tester.widget<Text>(messageFinder);
      expect(text.style?.color, zack.missed);
      expect(text.style?.color, isNot(error), reason: 'R010: never alarm red');

      // No Text/Icon in the failure surface uses the alarm-red error token.
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        expect(t.style?.color, isNot(error));
      }
      for (final i in tester.widgetList<Icon>(find.byType(Icon))) {
        expect(i.color, isNot(error));
      }
    });

    testWidgets(
        '(d) geo default off: the geoEnabled handed to the repo is false; '
        'toggling the Switch writes true', (tester) async {
      final camera = FakeCameraPlatform();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final delegate = FakeEntryRepository();
      addTearDown(() => delegate.tree.deleteSync(recursive: true));
      final repo = StubEntryRepository(delegate: delegate);
      final geoStore = FakeGeoTagPreferenceStore(); // default false

      final container = await pumpPersistScreen(
        tester,
        locale: const Locale('en'),
        camera: camera,
        repo: repo,
        geoStore: geoStore,
        picker: FakeSafFolderPicker(),
        treeStore: FakePickedTreeStore(uri: 'content://already/picked'),
      );
      final element = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(element);

      // The idle toggle shows OFF by default until the stored preference
      // (false) resolves, and flipping it writes true through the store.
      final switchFinder = find.byType(Switch);
      expect(switchFinder, findsOneWidget);
      expect(tester.widget<Switch>(switchFinder).value, isFalse,
          reason: 'off by default');
      await tester.tap(find.text(l10n.captureGeoToggleLabel));
      await tester.pump();
      expect(geoStore.writes, contains(true), reason: 'toggle wrote true');

      // Reset to off so the persist below proves the off-by-default flag wiring
      // independent of the toggle above.
      geoStore.enabled = false;

      // Persist a real JPEG record: the flag the controller handed the repo is
      // false, because the store defaults off (R009/FR-36/FR-37), and the
      // geo-off strip succeeds on decodable bytes.
      final record = buildRealRecord(camera.tempDir);
      await tester.runAsync(
        () => container
            .read(captureControllerProvider.notifier)
            .persistRecord(record),
      );
      await tester.pump();
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
      );
      expect(repo.geoEnabledCalls, isNotEmpty);
      expect(repo.geoEnabledCalls.last, isFalse,
          reason: 'off-by-default geo flag routed into persist');
    });

    testWidgets(
        '(e) DE+EN divergence: the pick prompt + unreachable messages render '
        'their distinct localized strings', (tester) async {
      // The pick prompt and the unreachable message genuinely diverge between
      // EN and DE, so asserting both proves the l10n wiring (not a vacuous
      // shared literal).
      Future<String> renderAndRead(
        Locale locale,
        Exception error,
        String Function(AppLocalizations) pick,
      ) async {
        final camera = FakeCameraPlatform();
        addTearDown(() => camera.tempDir.deleteSync(recursive: true));
        final container = await pumpPersistScreen(
          tester,
          locale: locale,
          camera: camera,
          repo: StubEntryRepository(throwError: error),
          geoStore: FakeGeoTagPreferenceStore(),
          picker: FakeSafFolderPicker(),
          treeStore: FakePickedTreeStore(uri: 'content://x'),
        );
        await tester.runAsync(
          () => container
              .read(captureControllerProvider.notifier)
              .captureSequential(),
        );
        await tester.pump();
        final element = tester.element(find.byType(CaptureScreen));
        final value = pick(AppLocalizations.of(element));
        expect(find.text(value), findsOneWidget);
        return value;
      }

      // No-folder prompt: EN vs DE must be genuinely different strings.
      final enPrompt = await renderAndRead(
        const Locale('en'),
        const StorageNoFolderPicked(),
        (l) => l.captureFolderPickPrompt,
      );
      final dePrompt = await renderAndRead(
        const Locale('de'),
        const StorageNoFolderPicked(),
        (l) => l.captureFolderPickPrompt,
      );
      expect(dePrompt, isNot(enPrompt), reason: 'EN/DE prompts diverge');

      // Unreachable message: EN vs DE must be genuinely different strings.
      final enUnreachable = await renderAndRead(
        const Locale('en'),
        const StorageFolderUnreachable(),
        (l) => l.captureStorageUnreachable,
      );
      final deUnreachable = await renderAndRead(
        const Locale('de'),
        const StorageFolderUnreachable(),
        (l) => l.captureStorageUnreachable,
      );
      expect(deUnreachable, isNot(enUnreachable),
          reason: 'EN/DE unreachable messages diverge');
    });
  });
}
