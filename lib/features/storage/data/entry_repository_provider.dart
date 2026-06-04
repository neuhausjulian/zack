// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/real_entry_repository.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

part 'entry_repository_provider.g.dart';

/// The injection seam for the [EntryRepository] the capture flow persists
/// through.
///
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production resolves to the
/// real SAF adapter ([RealEntryRepository] over saf_util/saf_stream), reading
/// the picked tree through `pickedTreeStoreProvider`, while unit tests override
/// it with a `FakeEntryRepository` via
/// `entryRepositoryProvider.overrideWithValue(fake)` so no SAF/hardware is
/// touched under the VM. The contract is proven on the fake; this binding is
/// proven on-device at UAT (D006/MEM006).
@riverpod
EntryRepository entryRepository(Ref ref) =>
    RealEntryRepository(ref.watch(pickedTreeStoreProvider));
