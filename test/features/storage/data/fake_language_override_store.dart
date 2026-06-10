// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:zack/features/storage/data/language_override_store.dart';

/// A plugin-free [LanguageOverrideStore] for VM tests.
///
/// Holds the forced locale as an in-memory [Locale] that defaults to `null`,
/// mirroring the port's follow-system default. Records every write so a test
/// can assert the dropdown wrote the expected locale, and exposes the current
/// value as [seededLocale] so a test can seed it before pumping.
///
/// Note: the field is named [seededLocale], not `override`, because a field
/// literally named `override` is parsed as the `@override` annotation on the
/// following member and breaks the class.
class FakeLanguageOverrideStore implements LanguageOverrideStore {
  /// Creates a fake whose stored override starts at [seededLocale] (default
  /// `null`, matching the follow-system default).
  FakeLanguageOverrideStore({this.seededLocale});

  /// The current in-memory override. Defaults to `null` (follow-system).
  Locale? seededLocale;

  final List<Locale?> _writes = <Locale?>[];

  /// Every value passed to [writeOverride], in call order. Empty until the
  /// dropdown changes the choice.
  List<Locale?> get writes => List.unmodifiable(_writes);

  @override
  Future<Locale?> readOverride() async => seededLocale;

  @override
  Future<void> writeOverride(Locale? locale) async {
    seededLocale = locale;
    _writes.add(locale);
  }
}
