// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/storage/data/saf_folder_picker.dart';

/// A hardware-free [SafFolderPicker] for VM tests.
///
/// There is no VM stand-in for the OS document-tree dialog, so this fake stands
/// in for it: [pickTree] returns the configurable [pickResult] (a granted
/// `content://` URI string, or `null` to simulate a cancelled pick) and records
/// each call in [pickCount] so a test can assert the picker was actually
/// launched.
class FakeSafFolderPicker implements SafFolderPicker {
  /// Creates a fake that returns [pickResult] from every [pickTree] call.
  /// Defaults to a non-null granted URI so the common "user picks a folder"
  /// path needs no configuration.
  FakeSafFolderPicker({this.pickResult = 'content://fake/tree'});

  /// The URI [pickTree] returns, or `null` to simulate the user cancelling.
  String? pickResult;

  int _pickCount = 0;

  /// How many times [pickTree] has been called.
  int get pickCount => _pickCount;

  @override
  Future<String?> pickTree() async {
    _pickCount++;
    return pickResult;
  }
}
