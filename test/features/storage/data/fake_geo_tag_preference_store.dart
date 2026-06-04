// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/storage/data/geo_tag_preference_store.dart';

/// A hardware-free [GeoTagPreferenceStore] for VM tests.
///
/// Holds the geo-tag preference as an in-memory bool that defaults to `false`,
/// mirroring the port's off-by-default contract (R009/FR-36/FR-37). Records
/// every write so a test can assert the toggle wrote `true`, and exposes the
/// current value as [enabled] so a test can seed it before pumping.
class FakeGeoTagPreferenceStore implements GeoTagPreferenceStore {
  /// Creates a fake whose stored preference starts at [enabled] (default
  /// `false`, matching the off-by-default contract).
  FakeGeoTagPreferenceStore({this.enabled = false});

  /// The current in-memory preference. Defaults to `false`.
  bool enabled;

  final List<bool> _writes = <bool>[];

  /// Every value passed to [writeGeoEnabled], in call order. Empty until the
  /// toggle is flipped.
  List<bool> get writes => List.unmodifiable(_writes);

  @override
  Future<bool> readGeoEnabled() async => enabled;

  @override
  Future<void> writeGeoEnabled({required bool enabled}) async {
    this.enabled = enabled;
    _writes.add(enabled);
  }
}
