// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/scheduling/data/schedule_config_store.dart';
import 'package:zack/features/scheduling/data/shared_prefs_schedule_config_store.dart';

part 'schedule_config_store_provider.g.dart';

/// The injection seam for the [ScheduleConfigStore] that S02/S03 read the
/// scheduling window config through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsScheduleConfigStore], while unit
/// tests override it with an in-memory fake via
/// `scheduleConfigStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.
@riverpod
ScheduleConfigStore scheduleConfigStore(Ref ref) =>
    const SharedPrefsScheduleConfigStore();
