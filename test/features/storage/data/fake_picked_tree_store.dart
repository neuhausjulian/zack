// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/storage/data/picked_tree_store.dart';

/// A hardware-free [PickedTreeStore] for VM tests.
///
/// Holds the picked SAF tree URI in memory (mirroring the
/// `shared_preferences`-backed production store), defaulting to `null` for the
/// "no folder picked yet" state. [uri] is public so a test can both seed a
/// pre-picked folder and assert that the folder-pick flow wrote the granted
/// URI through this store.
class FakePickedTreeStore implements PickedTreeStore {
  /// Creates a fake whose stored tree starts at [uri] (default `null`, i.e. no
  /// folder picked yet).
  FakePickedTreeStore({this.uri});

  /// The current in-memory tree URI, or `null` when none has been picked.
  String? uri;

  @override
  Future<String?> readTreeUri() async => uri;

  @override
  Future<void> writeTreeUri(String uri) async => this.uri = uri;

  @override
  Future<void> clear() async => uri = null;
}
