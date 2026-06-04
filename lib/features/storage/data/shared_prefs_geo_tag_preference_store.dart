// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store.dart';

/// The production [GeoTagPreferenceStore] backed by `shared_preferences`.
///
/// This is one of the only files in the app permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsPickedTreeStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// capture controller and everything above it stay plugin-free and VM-fakeable.
///
/// Not exercised by VM unit tests — those override
/// `geoTagPreferenceStoreProvider` with an in-memory fake. It is wired into
/// production via that provider and proven on-device at milestone UAT
/// (D006/MEM006: analyze-only in CI).
class SharedPrefsGeoTagPreferenceStore implements GeoTagPreferenceStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsGeoTagPreferenceStore();

  /// The single namespaced key under which the geo-tag preference is stored.
  static const String _geoEnabledKey = 'zack.storage.geo_tag_enabled';

  @override
  Future<bool> readGeoEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_geoEnabledKey) ?? false;
  }

  @override
  Future<void> writeGeoEnabled({required bool enabled}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_geoEnabledKey, enabled);
  }
}
