// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/language_override_store_provider.dart';

part 'language_override_controller.g.dart';

/// The live-flip engine for the in-app language override (S03/M006).
///
/// Holds the current forced [Locale] (or `null` for *follow-system*) that
/// `MaterialApp.router` watches via `locale:`. At construction it returns
/// `null` synchronously and kicks off an unawaited load of the persisted
/// override through [languageOverrideStoreProvider]; the one-frame
/// system-locale render
/// before the load resolves is the correct fallback anyway (D036). [set] writes
/// through the store AND updates state, so the strings flip live (no restart)
/// and the choice survives relaunch.
///
/// Plain [Locale]? (not AsyncValue) is sufficient here: there is no error or
/// loading state worth surfacing to the UI -- the absence of an override simply
/// means follow-system. Each [set] `debugPrint`s the resolved language code
/// (`en`|`de`|`system`, no PII) so a future agent can read the flip off logcat,
/// mirroring `OnboardingController`'s debugPrint discipline.
@riverpod
class LanguageOverride extends _$LanguageOverride {
  @override
  Locale? build() {
    unawaited(_load());
    return null;
  }

  /// Seeds [state] from the persisted override. Runs unawaited from [build]; a
  /// `null` read leaves the Notifier on follow-system.
  Future<void> _load() async {
    state = await ref.read(languageOverrideStoreProvider).readOverride();
  }

  /// Forces [locale] (or clears to follow-system when `null`): writes through
  /// the store first so the choice survives relaunch, then updates [state] so
  /// `MaterialApp.router` rebuilds and the strings flip live.
  Future<void> set(Locale? locale) async {
    await ref.read(languageOverrideStoreProvider).writeOverride(locale);
    state = locale;
    debugPrint('language-override: set ${locale?.languageCode ?? 'system'}');
  }
}
