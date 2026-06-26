// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/settings/presentation/language_override_controller.dart';
import 'package:zack/features/storage/data/language_override_store_provider.dart';

import '../../storage/data/fake_language_override_store.dart';

/// Builds a container whose store is the in-memory [fake], and keeps the
/// autoDispose [languageOverrideProvider] alive across the async writes so the
/// Notifier is not disposed mid-flight.
ProviderContainer _containerWith(FakeLanguageOverrideStore fake) {
  final container = ProviderContainer(
    overrides: [languageOverrideStoreProvider.overrideWithValue(fake)],
  );
  addTearDown(container.dispose);
  container.listen(languageOverrideProvider, (_, _) {});
  return container;
}

/// Lets `build`'s unawaited `_load()` microtask resolve. `build` returns the
/// system fallback synchronously, so a zero-duration pump is enough for the
/// store read to settle into `state`.
Future<void> _pump() => Future<void>.delayed(Duration.zero);

void main() {
  test('empty fake -> initial read stays null (follow-system)', () async {
    final fake = FakeLanguageOverrideStore();
    final container = _containerWith(fake);

    // System fallback is returned synchronously before the load resolves.
    expect(container.read(languageOverrideProvider), isNull);

    await _pump();

    // A null read leaves the Notifier on follow-system.
    expect(container.read(languageOverrideProvider), isNull);
  });

  test('fake seeded with de -> Notifier loads Locale(de)', () async {
    final fake = FakeLanguageOverrideStore(seededLocale: const Locale('de'));
    final container = _containerWith(fake);

    await _pump();

    expect(container.read(languageOverrideProvider), const Locale('de'));
  });

  test('set(en) writes through the store AND updates state', () async {
    final fake = FakeLanguageOverrideStore();
    final container = _containerWith(fake);
    await _pump();

    await container.read(languageOverrideProvider.notifier).set(
          const Locale('en'),
        );

    expect(fake.writes, contains(const Locale('en')));
    expect(container.read(languageOverrideProvider), const Locale('en'));
  });

  test('set(null) clears back to follow-system and records the null write',
      () async {
    final fake = FakeLanguageOverrideStore(seededLocale: const Locale('de'));
    final container = _containerWith(fake);
    await _pump();
    expect(container.read(languageOverrideProvider), const Locale('de'));

    await container.read(languageOverrideProvider.notifier).set(null);

    expect(fake.writes, contains(null));
    expect(container.read(languageOverrideProvider), isNull);
  });
}
