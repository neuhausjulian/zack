// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';

import '../data/fake_camera_platform.dart';

void main() {
  group('CaptureController.captureSequential', () {
    test('happy path produces a back→front CaptureRecord with two real files',
        () async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      final container = ProviderContainer(
        overrides: [cameraPlatformProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();

      final state = container.read(captureControllerProvider);
      expect(state, isA<CaptureCaptured>());

      final record = (state as CaptureCaptured).record;
      expect(record.frames, hasLength(2));
      expect(record.frames[0].lens, CameraLens.back);
      expect(record.frames[1].lens, CameraLens.front);
      expect(record.startedAt, isNotNull);

      // The fake opened the cameras strictly back-then-front.
      expect(fake.openedLenses, [CameraLens.back, CameraLens.front]);

      // Two distinct, non-empty files on disk.
      final backPath = record.frames[0].filePath;
      final frontPath = record.frames[1].filePath;
      expect(backPath, isNot(frontPath));
      for (final path in [backPath, frontPath]) {
        final file = File(path);
        expect(file.existsSync(), isTrue, reason: '$path should exist');
        expect(file.lengthSync(), greaterThan(0));
      }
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
}
