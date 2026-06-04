// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/scheduling/data/schedule_state_store.dart';
import 'package:zack/features/scheduling/data/shared_prefs_schedule_state_store.dart';

part 'schedule_state_store_provider.g.dart';

/// The injection seam for the [ScheduleStateStore] that S02/S03 read and persist
/// the currently-planned prompt through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleStateStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleStateStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.
@riverpod
ScheduleStateStore scheduleStateStore(Ref ref) =>
    const SharedPrefsScheduleStateStore();
