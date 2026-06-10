// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';

/// The seam for the in-app language override (S03/M006).
///
/// Holds the single durable [Locale] the user forces in Settings, independent
/// of the system locale; `null` means *follow-system*, the default when nothing
/// has ever been written. The override Notifier reads this to seed itself and
/// writes through it when the dropdown changes, so the app's strings can flip
/// live and the choice survives relaunch.
///
/// Mirrors the `GeoTagPreferenceStore` seam discipline (D009/D016): the
/// interface is pure Dart with only the `flutter/widgets` [Locale] import and no
/// plugin, so everything above it is VM-fakeable -- unit tests supply an
/// in-memory fake while production resolves to the `shared_preferences`-backed
/// implementation via `languageOverrideStoreProvider`.
abstract interface class LanguageOverrideStore {
  /// Returns the forced [Locale], or `null` to follow the system locale -- the
  /// default when nothing has been written yet.
  Future<Locale?> readOverride();

  /// Durably persists the forced [locale], overwriting any prior value. Passing
  /// `null` clears the override back to follow-system.
  Future<void> writeOverride(Locale? locale);
}
