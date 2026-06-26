// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/settings/domain/language_choice.dart';
import 'package:zack/features/storage/data/language_override_store.dart';

import 'fake_language_override_store.dart';

/// Proves the [LanguageOverrideStore] contract against the in-memory fake: it
/// defaults to follow-system (`null`) when unwritten, a forced locale
/// round-trips write -> read, and `null` clears the override back. The
/// production prefs adapter is proven on-device at UAT (D006/MEM006); here we
/// lock the seam's observable behavior, plus the pure [LanguageChoice] <->
/// [Locale] mappings the Settings dropdown depends on.
void main() {
  group('LanguageOverrideStore (fake)', () {
    test('defaults to null (follow-system) when unwritten', () async {
      final LanguageOverrideStore store = FakeLanguageOverrideStore();

      expect(await store.readOverride(), isNull);
    });

    test('round-trips a forced locale write -> read', () async {
      final store = FakeLanguageOverrideStore();

      await store.writeOverride(const Locale('de'));

      expect(await store.readOverride(), const Locale('de'));
    });

    test('writing null clears the override back to follow-system', () async {
      final store =
          FakeLanguageOverrideStore(seededLocale: const Locale('en'));

      await store.writeOverride(null);

      expect(await store.readOverride(), isNull);
    });

    test('records every write in call order', () async {
      final store = FakeLanguageOverrideStore();

      await store.writeOverride(const Locale('de'));
      await store.writeOverride(null);
      await store.writeOverride(const Locale('en'));

      expect(store.writes, const <Locale?>[Locale('de'), null, Locale('en')]);
    });
  });

  group('LanguageChoice <-> Locale mapping', () {
    test('locale getter maps each value', () {
      expect(LanguageChoice.system.locale, isNull);
      expect(LanguageChoice.german.locale, const Locale('de'));
      expect(LanguageChoice.english.locale, const Locale('en'));
    });

    test('fromLocale round-trips supported locales', () {
      expect(LanguageChoiceLocale.fromLocale(null), LanguageChoice.system);
      expect(
        LanguageChoiceLocale.fromLocale(const Locale('de')),
        LanguageChoice.german,
      );
      expect(
        LanguageChoiceLocale.fromLocale(const Locale('en')),
        LanguageChoice.english,
      );
    });

    test('fromLocale falls back to system for unsupported locales', () {
      expect(
        LanguageChoiceLocale.fromLocale(const Locale('fr')),
        LanguageChoice.system,
      );
    });
  });
}
