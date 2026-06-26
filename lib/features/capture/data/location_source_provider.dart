// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/data/location_source.dart';
import 'package:zack/features/capture/data/real_location_source.dart';

part 'location_source_provider.g.dart';

/// The injection seam for the [LocationSource] the capture controller acquires
/// a capture-time fix through on the geo-tag ON path.
///
/// Mirrors `cameraPlatformProvider`/`geoTagPreferenceStoreProvider`
/// (D009/D037): production resolves to the `android.location.*`-backed
/// [RealLocationSource], while unit tests override it with an in-memory
/// `FakeLocationSource` via `locationSourceProvider.overrideWithValue(fake)`
/// so no plugin is touched under the VM.
@riverpod
LocationSource locationSource(Ref ref) => const RealLocationSource();
