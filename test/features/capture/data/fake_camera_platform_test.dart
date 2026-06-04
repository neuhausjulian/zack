// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';

import 'fake_camera_platform.dart';

void main() {
  group('FakeCameraPlatform (normal capture)', () {
    late FakeCameraPlatform platform;

    setUp(() => platform = FakeCameraPlatform());
    tearDown(() {
      if (platform.tempDir.existsSync()) {
        platform.tempDir.deleteSync(recursive: true);
      }
    });

    test('session.capture() returns a path to a non-empty file', () async {
      final session = await platform.open(CameraLens.back);
      final path = await session.capture();
      await session.dispose();

      final file = File(path);
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync(), greaterThan(0));
    });

    test('records lens open order back then front', () async {
      final back = await platform.open(CameraLens.back);
      await back.capture();
      await back.dispose();

      final front = await platform.open(CameraLens.front);
      await front.capture();
      await front.dispose();

      expect(platform.openedLenses, [CameraLens.back, CameraLens.front]);
    });

    test('distinct captures produce distinct file paths', () async {
      final back = await platform.open(CameraLens.back);
      final backPath = await back.capture();
      await back.dispose();

      final front = await platform.open(CameraLens.front);
      final frontPath = await front.capture();
      await front.dispose();

      expect(backPath, isNot(frontPath));
    });

    test('buildPreview() returns the deterministic placeholder widget',
        () async {
      final session = await platform.open(CameraLens.back);
      addTearDown(session.dispose);

      final preview = session.buildPreview();
      expect(preview, isA<SizedBox>());
      expect((preview as SizedBox).key, const ValueKey('fake-camera-preview'));
    });
  });

  group('FakeCameraPlatform (denying)', () {
    test('denied: open() throws CameraPermissionDenied and writes no files',
        () async {
      final platform = FakeCameraPlatform(denyWith: FakeDenial.denied);
      addTearDown(() {
        if (platform.tempDir.existsSync()) {
          platform.tempDir.deleteSync(recursive: true);
        }
      });

      await expectLater(
        platform.open(CameraLens.back),
        throwsA(isA<CameraPermissionDenied>()),
      );
      expect(platform.openedLenses, isEmpty);
      expect(platform.tempDir.listSync(), isEmpty);
    });

    test(
        'permanentlyDenied: open() throws CameraPermissionPermanentlyDenied '
        'and writes no files', () async {
      final platform =
          FakeCameraPlatform(denyWith: FakeDenial.permanentlyDenied);
      addTearDown(() {
        if (platform.tempDir.existsSync()) {
          platform.tempDir.deleteSync(recursive: true);
        }
      });

      await expectLater(
        platform.open(CameraLens.front),
        throwsA(isA<CameraPermissionPermanentlyDenied>()),
      );
      expect(platform.openedLenses, isEmpty);
      expect(platform.tempDir.listSync(), isEmpty);
    });
  });
}
