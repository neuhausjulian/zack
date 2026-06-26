// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store.dart';
import 'package:zack/features/storage/data/shared_prefs_date_time_format_preference_store.dart';

part 'date_time_format_preference_store_provider.g.dart';

/// The injection seam for the [DateTimeFormatPreferenceStore] the settings
/// controller and render sites read the persisted format choices through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsDateTimeFormatPreferenceStore],
/// while unit tests override it with an in-memory fake via
/// `dateTimeFormatPreferenceStoreProvider.overrideWithValue(fake)` so no plugin
/// is touched under the VM.
@riverpod
DateTimeFormatPreferenceStore dateTimeFormatPreferenceStore(Ref ref) =>
    const SharedPrefsDateTimeFormatPreferenceStore();
