// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/scheduling/data/schedule_state_store_provider.dart';
import 'package:zack/features/storage/data/entry_repository_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';

import '../../scheduling/data/fake_schedule_state_store.dart';
import '../../storage/data/fake_entry_repository.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../data/fake_camera_platform.dart';

void main() {
  group('CaptureController.captureSequential', () {
    test(
        'happy path captures a back→front record with two real files, then '
        'routes it through persist to CapturePersisted', () async {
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

      // T03 routed captureSequential straight into persistRecord, so the
      // sequence now ends durably persisted rather than at CaptureCaptured.
      expect(
        container.read(captureControllerProvider),
        isA<CapturePersisted>(),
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
}
