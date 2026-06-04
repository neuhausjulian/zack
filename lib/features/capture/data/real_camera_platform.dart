// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';

/// The production [CameraPlatform] adapter over the official `camera` plugin.
///
/// This is the ONLY file in the app permitted to import `package:camera` and
/// `package:path_provider` (D009/MEM020): it is the boundary where plugin types
/// and `CameraException` codes are translated into the project-owned seam and
/// its typed permission errors, so the controller and domain stay plugin-free.
///
/// Not exercised by VM unit tests — those override `cameraPlatformProvider`
/// with a `FakeCameraPlatform`. It is wired into production via that provider
/// and proven on-device at milestone UAT (D006/MEM006: analyze-only in CI, no
/// emulator).
class RealCameraPlatform implements CameraPlatform {
  /// Creates the production adapter. Stateless; one is constructed per app run.
  const RealCameraPlatform();

  @override
  Future<CameraSession> open(CameraLens lens) async {
    final cameras = await availableCameras();
    final direction = switch (lens) {
      CameraLens.back => CameraLensDirection.back,
      CameraLens.front => CameraLensDirection.front,
    };
    final description = cameras.firstWhere(
      (camera) => camera.lensDirection == direction,
    );

    final controller = CameraController(description, ResolutionPreset.high);
    try {
      await controller.initialize();
    } on CameraException catch (error) {
      // Translate plugin permission codes into the seam's typed errors at this
      // adapter boundary, then release the half-initialized controller.
      await controller.dispose();
      switch (error.code) {
        case 'CameraAccessDenied':
          throw CameraPermissionDenied(error.description);
        case 'CameraAccessDeniedWithoutPrompt':
          throw CameraPermissionPermanentlyDenied(error.description);
        // Any other plugin failure is not a permission denial; let it surface
        // unchanged. The plugin-free controller never sees raw CameraException
        // codes — only the typed errors above — so non-permission faults
        // propagate as ordinary exceptions per the S01 contract (D009).
      }
      rethrow;
    }

    return _RealCameraSession(controller);
  }
}

/// A single opened real camera, wrapping a live `CameraController`.
class _RealCameraSession implements CameraSession {
  _RealCameraSession(this._controller);

  final CameraController _controller;

  @override
  Widget buildPreview() => _controller.buildPreview();

  @override
  Future<String> capture() async {
    final shot = await _controller.takePicture();
    // The plugin's XFile may live in a cache the OS can reclaim; copy it into a
    // stable app-temp path so the returned path stays valid for the record.
    final tempDir = await getTemporaryDirectory();
    final destination =
        '${tempDir.path}/${DateTime.now().microsecondsSinceEpoch}_${shot.name}';
    await shot.saveTo(destination);
    return destination;
  }

  @override
  Future<void> dispose() => _controller.dispose();
}
