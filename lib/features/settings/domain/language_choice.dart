// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';

/// The user-selectable UI language override (S03/M006).
///
/// [system] follows the device locale; [german] and [english] force a fixed
/// language regardless of the platform setting. Pure Dart over [Locale] -- no
/// plugin import -- so the override Notifier and the settings dropdown above it
/// stay VM-fakeable. A non-null enum value set lets the Settings dropdown avoid
/// `DropdownButton<Locale?>`'s null-as-no-selection footgun (D036).
enum LanguageChoice {
  /// Follow the device's locale (the default when nothing is overridden).
  system,

  /// Force German strings (Locale('de')).
  german,

  /// Force English strings (Locale('en')).
  english,
}

/// Pure mappings between [LanguageChoice] and the forced [Locale].
extension LanguageChoiceLocale on LanguageChoice {
  /// The forced locale for this choice, or `null` for [LanguageChoice.system]
  /// (follow-system, no override).
  Locale? get locale => switch (this) {
        LanguageChoice.system => null,
        LanguageChoice.german => const Locale('de'),
        LanguageChoice.english => const Locale('en'),
      };

  /// Resolves a forced [locale] back into a [LanguageChoice].
  ///
  /// `null` maps to [LanguageChoice.system]; a 'de'/'en' language code maps to
  /// the matching choice; any other locale falls back to
  /// [LanguageChoice.system] -- the safe default for an unsupported value.
  static LanguageChoice fromLocale(Locale? locale) =>
      switch (locale?.languageCode) {
        'de' => LanguageChoice.german,
        'en' => LanguageChoice.english,
        _ => LanguageChoice.system,
      };
}
