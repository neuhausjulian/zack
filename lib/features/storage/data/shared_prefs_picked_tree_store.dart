// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/storage/data/picked_tree_store.dart';

/// The production [PickedTreeStore] backed by `shared_preferences`.
///
/// This is the ONLY file in the app permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `RealCameraPlatform` for `package:camera`): it is the boundary
/// where the plugin's key/value API is translated into the project-owned seam,
/// so the SAF adapter and everything above it stay plugin-free and VM-fakeable.
///
/// Not exercised by VM unit tests — those override `pickedTreeStoreProvider`
/// with an in-memory fake. It is wired into production via that provider and
/// proven on-device at milestone UAT (D006/MEM006: analyze-only in CI).
class SharedPrefsPickedTreeStore implements PickedTreeStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsPickedTreeStore();

  /// The single namespaced key under which the picked SAF tree URI is stored.
  static const String _treeUriKey = 'zack.storage.picked_tree_uri';

  @override
  Future<String?> readTreeUri() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_treeUriKey);
  }

  @override
  Future<void> writeTreeUri(String uri) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_treeUriKey, uri);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_treeUriKey);
  }
}
