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
    // A real, decodable 1x1 PNG (not raw stub bytes): the capture screen's
    // review + the two-step PiP render these through Image.file, whose codec
    // throws "Invalid image data" on non-image bytes. Valid image data keeps
    // both the file-length proof (lengthSync() > 0) and the widget render path
    // green. (The geo-strip path is exercised separately with geo ON in the
    // persist tests, so a PNG here is fine.)
    File(path).writeAsBytesSync(_onePixelPng);
    return path;
  }
}

/// A minimal valid 1x1 PNG, used by the fake camera so written frames decode
/// through Image.file in widget tests.
final List<int> _onePixelPng = <int>[
  137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 13, 73, 72, 68, 82, 0, 0, 0, 1, //
  0, 0, 0, 1, 8, 2, 0, 0, 0, 144, 119, 83, 222, 0, 0, 0, 12, 73, 68, 65, //
  84, 120, 156, 99, 56, 161, 161, 1, 0, 2, 212, 1, 25, 5, 80, 143, 164, //
  0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130,
];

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
