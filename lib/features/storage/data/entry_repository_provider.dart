// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/domain/entry_repository.dart';

part 'entry_repository_provider.g.dart';

/// The injection seam for the [EntryRepository] the capture flow persists
/// through.
///
/// Mirrors `cameraPlatformProvider` (D009/MEM020): production will resolve to
/// the real SAF adapter (landing in S02), while unit tests override it with a
/// `FakeEntryRepository` via `entryRepositoryProvider.overrideWithValue(fake)`
/// so no SAF/hardware is touched under the VM. Until S02 ships the adapter this
/// throws [UnimplementedError]; the contract is proven on the fake, not this
/// production binding.
@riverpod
EntryRepository entryRepository(Ref ref) =>
    throw UnimplementedError('Real SAF EntryRepository adapter lands in S02');
