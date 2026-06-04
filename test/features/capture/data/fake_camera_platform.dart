// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';

/// Which typed permission error a [FakeCameraPlatform] should throw from
/// [FakeCameraPlatform.open], or `null` to allow capture to succeed.
enum FakeDenial {
  /// `open()` throws [CameraPermissionDenied].
  denied,

  /// `open()` throws [CameraPermissionPermanentlyDenied].
  permanentlyDenied,
}

/// A hardware-free [CameraPlatform] for unit tests.
///
/// A non-denying instance writes a small, deterministic, non-empty file per
/// capture into a fresh [Directory.systemTemp] subdirectory and records the
/// order in which lenses were opened, so a controller test can assert the
/// back→front sequence and read real file paths. A denying instance ([denyWith]
/// non-null) throws the configured typed error from [open] and writes nothing.
class FakeCameraPlatform implements CameraPlatform {
  /// Creates a fake. Pass [denyWith] to make every [open] throw the matching
  /// typed permission error instead of producing a session.
  FakeCameraPlatform({this.denyWith})
      : tempDir = Directory.systemTemp.createTempSync('fake_camera_platform_');

  /// When non-null, [open] throws the corresponding typed permission error.
  final FakeDenial? denyWith;

  /// The temp directory holding all files written by this fake. Tests should
  /// delete it when done.
  final Directory tempDir;

  final List<CameraLens> _openedLenses = <CameraLens>[];
  int _fileCounter = 0;

  /// The lenses passed to [open], in call order. A denying fake leaves this
  /// empty because it throws before recording.
  List<CameraLens> get openedLenses => List.unmodifiable(_openedLenses);

  @override
  Future<CameraSession> open(CameraLens lens) async {
    switch (denyWith) {
      case FakeDenial.denied:
        throw const CameraPermissionDenied('fake denial');
      case FakeDenial.permanentlyDenied:
        throw const CameraPermissionPermanentlyDenied('fake permanent denial');
      case null:
        _openedLenses.add(lens);
        return _FakeCameraSession(this, lens);
    }
  }

  String _writeFrame(CameraLens lens) {
    final path = '${tempDir.path}/${lens.name}_${_fileCounter++}.jpg';
    // A few deterministic, non-empty bytes — enough that lengthSync() > 0.
    File(path).writeAsBytesSync(const <int>[0xFF, 0xD8, 0xFF, 0xD9]);
    return path;
  }
}

/// The session a non-denying [FakeCameraPlatform] hands back from `open`.
class _FakeCameraSession implements CameraSession {
  _FakeCameraSession(this._platform, this._lens);

  final FakeCameraPlatform _platform;
  final CameraLens _lens;

  @override
  Widget buildPreview() => const SizedBox(
        key: ValueKey('fake-camera-preview'),
        width: 100,
        height: 100,
      );

  @override
  Future<String> capture() async => _platform._writeFrame(_lens);

  @override
  Future<void> dispose() async {}
}
