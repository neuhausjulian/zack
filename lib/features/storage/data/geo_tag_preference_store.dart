// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The seam for the off-by-default "save location in photos" preference.
///
/// `EntryRepository.persist(record, {geoEnabled})` already accepts the flag
/// that drives the GPS-strip path, but nothing supplies it; this port owns the
/// single durable boolean the capture controller reads to decide whether the
/// photo keeps or strips its embedded location (R009/FR-36/FR-37). The default
/// is *off*: when no value has ever been written, [readGeoEnabled] resolves to
/// `false`, so a fresh install never leaks location into a saved photo.
///
/// Mirrors the `PickedTreeStore` seam discipline (D009/D016): the interface is
/// pure Dart with no plugin import, so the controller that depends on it is
/// VM-fakeable — unit tests supply an in-memory fake while production resolves
/// to the `shared_preferences`-backed implementation via
/// `geoTagPreferenceStoreProvider`.
abstract interface class GeoTagPreferenceStore {
  /// Returns whether saving location in photos is enabled, defaulting to
  /// `false` when no value has been written yet (off by default —
  /// R009/FR-36/FR-37).
  Future<bool> readGeoEnabled();

  /// Durably persists the geo-tag preference [enabled], overwriting any prior
  /// value.
  Future<void> writeGeoEnabled({required bool enabled});
}
