// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/language_override_store.dart';
import 'package:zack/features/storage/data/shared_prefs_language_override_store.dart';

part 'language_override_store_provider.g.dart';

/// The injection seam for the [LanguageOverrideStore] the language-override
/// Notifier reads and writes the forced locale through.
///
/// Mirrors `geoTagPreferenceStoreProvider` (D009/D016): production resolves to
/// the `shared_preferences`-backed [SharedPrefsLanguageOverrideStore], while
/// unit tests override it with an in-memory fake via
/// `languageOverrideStoreProvider.overrideWithValue(fake)` so no plugin is
/// touched under the VM.
@riverpod
LanguageOverrideStore languageOverrideStore(Ref ref) =>
    const SharedPrefsLanguageOverrideStore();
