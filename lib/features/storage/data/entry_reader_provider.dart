// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/real_entry_reader.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';

part 'entry_reader_provider.g.dart';

/// The injection seam for the [EntryReader] the calendar (S03) and detail (S04)
/// views read persisted entries through.
///
/// Read-side sibling of `entryRepositoryProvider`: production resolves to the
/// real SAF adapter ([RealEntryReader] over saf_util/saf_stream), reading the
/// picked tree through `pickedTreeStoreProvider`, while unit tests override it
/// with a `FakeEntryReader` via
/// `entryReaderProvider.overrideWithValue(fake)` so no SAF/hardware is touched
/// under the VM. The contract is proven on the fake; this binding is proven
/// on-device at UAT (D006/MEM006).
@riverpod
EntryReader entryReader(Ref ref) =>
    RealEntryReader(ref.watch(pickedTreeStoreProvider));
