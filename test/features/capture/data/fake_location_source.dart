// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/capture/data/location_source.dart';
import 'package:zack/features/storage/domain/gps_fix.dart';

/// A plugin-free [LocationSource] for controller VM tests.
///
/// Seed [fix] to make [currentFix] return that fix (or `null` for the no-fix
/// soft-fallback path), or seed [throwError] to make it throw a typed
/// permission error. Records each call in [callCount] so a test can assert the
/// controller only fetches a fix on the geo-ON path.
class FakeLocationSource implements LocationSource {
  /// Creates a fake. With both fields null, [currentFix] returns `null`.
  FakeLocationSource({this.fix, this.throwError});

  /// The fix [currentFix] returns when [throwError] is null. `null` exercises
  /// the controller's no-fix soft-fallback (un-tagged write).
  GpsFix? fix;

  /// When non-null, [currentFix] throws this instead of returning [fix].
  Exception? throwError;

  /// How many times [currentFix] was invoked.
  int callCount = 0;

  @override
  Future<GpsFix?> currentFix() async {
    callCount++;
    final error = throwError;
    if (error != null) {
      throw error;
    }
    return fix;
  }
}
