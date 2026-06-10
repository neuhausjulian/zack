// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/data/location_source_provider.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/domain/entry_json.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_reader.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../data/fake_camera_platform.dart';
import '../data/fake_location_source.dart';

/// A [FakeEntryReader] wrapper that records every [deleteEntry] call so a
/// review test can assert the controller deleted the just-persisted pair by day
/// folder + bare marker name (M005 UAT round 3).
class _RecordingDeleteReader implements EntryReader {
  _RecordingDeleteReader(this.inner);

  final FakeEntryReader inner;

  /// Every (dayFolder, entryFile) pair passed to [deleteEntry], in call order.
  final List<({String dayFolder, String entryFile})> deleteCalls =
      <({String dayFolder, String entryFile})>[];

  @override
  Future<void> deleteEntry(String dayFolder, String entryFile) async {
    deleteCalls.add((dayFolder: dayFolder, entryFile: entryFile));
  }

  @override
  Future<List<String>> listDays() => inner.listDays();

  @override
  Future<DayEntry> readEntryForDay(String dayFolder) =>
      inner.readEntryForDay(dayFolder);

  @override
  Future<List<DayEntry>> readEntriesForDay(String dayFolder) =>
      inner.readEntriesForDay(dayFolder);

  @override
  Future<void> writeNoteForDay(String dayFolder, String note) =>
      inner.writeNoteForDay(dayFolder, note);

  @override
  Future<void> writeNoteForCapture(
    String dayFolder,
    String entryFile,
    String note,
  ) =>
      inner.writeNoteForCapture(dayFolder, entryFile, note);

  @override
  Future<Uint8List?> readFrameBytes(String dayFolder, String fileName) =>
      inner.readFrameBytes(dayFolder, fileName);

  @override
  Future<Uint8List?> readThumbnailBytes(
    String dayFolder,
    String fileName, {
    int maxEdge = 256,
  }) =>
      inner.readThumbnailBytes(dayFolder, fileName, maxEdge: maxEdge);
}

void main() {
  group('CaptureController.captureSequential', () {
    test(
        'happy path captures a back→front record with two real files, then '
        'routes it through persist to CaptureReviewing', () async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));

      final container = ProviderContainer(
        overrides: [
          cameraPlatformProvider.overrideWithValue(fake),
          entryRepositoryProvider.overrideWithValue(repo),
          // Geo ON so the strip path is skipped: the camera fake writes a tiny
          // non-JPEG stub that the geo-off strip would (correctly) reject. The
          // back→front capture contract is asserted via the fake's recorded
          // lens order + the two real files below.
          geoTagPreferenceStoreProvider
              .overrideWithValue(FakeGeoTagPreferenceStore(enabled: true)),
          // Geo is ON, so the controller acquires a fix before persisting;
          // inject a plugin-free fake (null fix -> un-tagged soft-fallback)
          // so the real LocationSource MethodChannel never touches the VM.
          locationSourceProvider.overrideWithValue(FakeLocationSource()),
          // persistRecord now reads the schedule state store to decide
          // scheduled-vs-spontaneous; a no-plan fake keeps the real
          // shared_preferences store off the VM and the capture spontaneous.
          scheduleStateStoreProvider
              .overrideWithValue(FakeScheduleStateStore()),
        ],
      );
      addTearDown(container.dispose);

      // captureControllerProvider is autoDispose; keep a listener alive across
      // the persist awaits so the notifier is not disposed mid-flight (setting
      // state on a disposed Ref throws).
      container.listen(captureControllerProvider, (_, _) {});

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();

      // T03 routed captureSequential straight into persistRecord; M005 UAT
      // round 3 lands the persisted pair on the REVIEW surface (keep default).
      expect(
        container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
      );

      // The fake opened the cameras strictly back-then-front: the ordered
      // capture contract still holds even though the record is no longer the
      // terminal state.
      expect(fake.openedLenses, [CameraLens.back, CameraLens.front]);

      // Two distinct, non-empty source files were written by the camera fake.
      final written = fake.tempDir
          .listSync()
          .whereType<File>()
          .map((f) => f.path)
          .toList();
      expect(written, hasLength(2));
      expect(written[0], isNot(written[1]));
      for (final path in written) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: '$path should exist');
        expect(file.lengthSync(), greaterThan(0));
      }

      // The routed persist wrote the committed day folder with a per-capture
      // timestamped entry.json commit marker (no fixed entry.json literal).
      final dayDirs = repo.tree.listSync().whereType<Directory>().toList();
      expect(dayDirs, hasLength(1));
      final markers = dayDirs.single
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('_entry.json'))
          .toList();
      expect(
        markers,
        hasLength(1),
        reason: 'one per-capture entry.json commit marker',
      );
    });

    test('denied permission resolves to missed(permissionDenied), zero files',
        () async {
      final fake = FakeCameraPlatform(denyWith: FakeDenial.denied);
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      final container = ProviderContainer(
        overrides: [cameraPlatformProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();

      expect(
        container.read(captureControllerProvider),
        const CaptureState.missed(MissedReason.permissionDenied),
      );
      // No camera was opened and nothing was written to disk.
      expect(fake.openedLenses, isEmpty);
      expect(fake.tempDir.listSync(), isEmpty);
    });

    test(
        'permanently-denied resolves to missed(permissionPermanentlyDenied), '
        'zero files', () async {
      final fake = FakeCameraPlatform(denyWith: FakeDenial.permanentlyDenied);
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      final container = ProviderContainer(
        overrides: [cameraPlatformProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();

      expect(
        container.read(captureControllerProvider),
        const CaptureState.missed(MissedReason.permissionPermanentlyDenied),
      );
      expect(fake.openedLenses, isEmpty);
      expect(fake.tempDir.listSync(), isEmpty);
    });
  });

  group('CaptureController.reset', () {
    test('returns a terminal missed state to idle so a fresh capture can start',
        () async {
      // Drive to a terminal non-idle state (a denied capture is the simplest,
      // hardware-free way to land off idle) and prove reset() clears it.
      final fake = FakeCameraPlatform(denyWith: FakeDenial.denied);
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      final container = ProviderContainer(
        overrides: [cameraPlatformProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();
      expect(
        container.read(captureControllerProvider),
        isA<CaptureMissed>(),
        reason: 'precondition: stuck off idle',
      );

      container.read(captureControllerProvider.notifier).reset();

      expect(
        container.read(captureControllerProvider),
        const CaptureState.idle(),
        reason: 'reset returns to idle so the shutter is offered again',
      );
    });
  });

  // --- M005 UAT round 3: interactive two-step shutter + review actions ---

  group('CaptureController interactive two-step + review', () {
    /// Builds a container wired with the camera fake, a real fake repo, a
    /// geo-on store (skip the strip on stub bytes), a no-plan schedule store,
    /// and the recording delete reader, with a kept listener so the autoDispose
    /// notifier survives the persist awaits.
    ({
      ProviderContainer container,
      FakeCameraPlatform camera,
      FakeEntryRepository repo,
      _RecordingDeleteReader reader,
    }) build() {
      final camera = FakeCameraPlatform();
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final repo = FakeEntryRepository();
      addTearDown(() => repo.tree.deleteSync(recursive: true));
      final reader = _RecordingDeleteReader(
        FakeEntryReader(const <String, Map<String, dynamic>>{}),
      );

      final container = ProviderContainer(
        overrides: [
          cameraPlatformProvider.overrideWithValue(camera),
          entryRepositoryProvider.overrideWithValue(repo),
          entryReaderProvider.overrideWithValue(reader),
          geoTagPreferenceStoreProvider
              .overrideWithValue(FakeGeoTagPreferenceStore(enabled: true)),
          // Geo ON: inject the plugin-free fake (null fix -> un-tagged
          // soft-fallback) so the review tests never reach the real
          // LocationSource MethodChannel on the VM.
          locationSourceProvider.overrideWithValue(FakeLocationSource()),
          scheduleStateStoreProvider
              .overrideWithValue(FakeScheduleStateStore()),
        ],
      );
      addTearDown(container.dispose);
      container.listen(captureControllerProvider, (_, _) {});
      return (
        container: container,
        camera: camera,
        repo: repo,
        reader: reader,
      );
    }

    test(
        'captureFirst snaps BACK and parks in awaitingSecond holding the frame',
        () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      await notifier.captureFirst();

      final state = env.container.read(captureControllerProvider);
      expect(state, isA<CaptureAwaitingSecond>());
      // Only the back camera was opened so far (front waits for the 2nd tap).
      expect(env.camera.openedLenses, <CameraLens>[CameraLens.back]);
      final first = (state as CaptureAwaitingSecond).firstFrame;
      expect(first.lens, CameraLens.back);
      expect(File(first.filePath).existsSync(), isTrue);
    });

    test(
        'captureSecond snaps FRONT, persists the back→front pair, and lands on '
        'review', () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      await notifier.captureFirst();
      await notifier.captureSecond();

      final state = env.container.read(captureControllerProvider);
      expect(state, isA<CaptureReviewing>());
      // Strict back-then-front acquisition across the two taps.
      expect(
        env.camera.openedLenses,
        <CameraLens>[CameraLens.back, CameraLens.front],
      );
      final reviewing = state as CaptureReviewing;
      expect(reviewing.record.frames.map((f) => f.lens),
          <CameraLens>[CameraLens.back, CameraLens.front]);
      // The pair is durably on disk: one day folder with one entry.json marker.
      final dayDirs = env.repo.tree.listSync().whereType<Directory>().toList();
      expect(dayDirs, hasLength(1));
    });

    test('captureSecond is a no-op when not awaiting the second frame',
        () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      // From idle (never called captureFirst), captureSecond does nothing.
      await notifier.captureSecond();
      expect(
        env.container.read(captureControllerProvider),
        const CaptureState.idle(),
      );
      expect(env.camera.openedLenses, isEmpty);
    });

    test('keepReviewed returns to idle and does NOT delete the pair', () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      await notifier.captureFirst();
      await notifier.captureSecond();
      expect(
        env.container.read(captureControllerProvider),
        isA<CaptureReviewing>(),
        reason: 'precondition: under review',
      );

      notifier.keepReviewed();

      expect(
        env.container.read(captureControllerProvider),
        const CaptureState.idle(),
      );
      // Keep is the default: nothing was deleted.
      expect(env.reader.deleteCalls, isEmpty);
    });

    test(
        'deleteReviewed deletes the pair (day folder + bare marker name) and '
        'returns to idle', () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      await notifier.captureFirst();
      await notifier.captureSecond();
      final reviewing =
          env.container.read(captureControllerProvider) as CaptureReviewing;

      await notifier.deleteReviewed();

      expect(
        env.container.read(captureControllerProvider),
        const CaptureState.idle(),
      );
      // Exactly one delete, addressed by the pair's day folder and the bare
      // entry.json marker name (reconstructed from the record's startedAt).
      expect(env.reader.deleteCalls, hasLength(1));
      final call = env.reader.deleteCalls.single;
      expect(call.dayFolder, reviewing.entry.dayFolder);
      expect(call.entryFile, entryJsonFileName(reviewing.record.startedAt));
    });

    test('retakeReviewed deletes the pair then returns to idle', () async {
      final env = build();
      final notifier = env.container.read(captureControllerProvider.notifier);

      await notifier.captureFirst();
      await notifier.captureSecond();

      await notifier.retakeReviewed();

      expect(
        env.container.read(captureControllerProvider),
        const CaptureState.idle(),
      );
      // Retake also deletes the discarded pair so no orphan lingers on disk.
      expect(env.reader.deleteCalls, hasLength(1));
    });

    test('a denied BACK open on captureFirst resolves to missed, never review',
        () async {
      final camera = FakeCameraPlatform(denyWith: FakeDenial.denied);
      addTearDown(() => camera.tempDir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [cameraPlatformProvider.overrideWithValue(camera)],
      );
      addTearDown(container.dispose);

      await container.read(captureControllerProvider.notifier).captureFirst();

      expect(
        container.read(captureControllerProvider),
        const CaptureState.missed(MissedReason.permissionDenied),
      );
      expect(camera.openedLenses, isEmpty);
    });
  });
}
