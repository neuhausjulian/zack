// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/picked_tree_store.dart';
import 'package:zack/features/storage/data/shared_prefs_picked_tree_store.dart';

part 'picked_tree_store_provider.g.dart';

/// The injection seam for the [PickedTreeStore] the SAF adapter persists the
/// picked tree URI through.
///
/// Mirrors `entryRepositoryProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsPickedTreeStore], while unit tests override it with an in-memory
/// fake via `pickedTreeStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.
@riverpod
PickedTreeStore pickedTreeStore(Ref ref) => const SharedPrefsPickedTreeStore();
