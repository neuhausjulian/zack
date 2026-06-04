// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store.dart';
import 'package:zack/features/storage/data/shared_prefs_geo_tag_preference_store.dart';

part 'geo_tag_preference_store_provider.g.dart';

/// The injection seam for the [GeoTagPreferenceStore] the capture controller
/// reads the off-by-default geo-tag preference through.
///
/// Mirrors `pickedTreeStoreProvider`/`entryRepositoryProvider` (D009/D016):
/// production resolves to the `shared_preferences`-backed
/// [SharedPrefsGeoTagPreferenceStore], while unit tests override it with an
/// in-memory fake via `geoTagPreferenceStoreProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.
@riverpod
GeoTagPreferenceStore geoTagPreferenceStore(Ref ref) =>
    const SharedPrefsGeoTagPreferenceStore();
