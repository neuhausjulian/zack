// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/storage/data/language_override_store.dart';

/// The production [LanguageOverrideStore] backed by `shared_preferences`.
///
/// This is the only file in the feature permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsGeoTagPreferenceStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// override Notifier and everything above it stay plugin-free and VM-fakeable.
///
/// Only the language *code* ('de'|'en') is stored -- the override carries no
/// country or script. Not exercised by VM unit tests -- those override
/// `languageOverrideStoreProvider` with an in-memory fake. It is wired into
/// production via that provider and proven on-device at milestone UAT
/// (D006/MEM006: analyze-only in CI).
class SharedPrefsLanguageOverrideStore implements LanguageOverrideStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsLanguageOverrideStore();

  /// The single namespaced key under which the language override is stored.
  static const String _overrideKey = 'zack.storage.language_override';

  @override
  Future<Locale?> readOverride() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_overrideKey);
    return switch (code) {
      'de' || 'en' => Locale(code!),
      _ => null,
    };
  }

  @override
  Future<void> writeOverride(Locale? locale) async {
    final prefs = await SharedPreferences.getInstance();
    if (locale == null) {
      await prefs.remove(_overrideKey);
      return;
    }
    await prefs.setString(_overrideKey, locale.languageCode);
  }
}
