// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/onboarding/data/onboarding_store.dart';

import 'fake_onboarding_store.dart';

void main() {
  group('OnboardingStore contract (via FakeOnboardingStore)', () {
    test('readCompleted defaults to false on a fresh install', () async {
      final OnboardingStore store = FakeOnboardingStore();
      expect(await store.readCompleted(), isFalse);
    });

    test('a seeded store reports the seeded completed flag', () async {
      final OnboardingStore store = FakeOnboardingStore(completed: true);
      expect(await store.readCompleted(), isTrue);
    });

    test('markCompleted flips readCompleted to true', () async {
      final OnboardingStore store = FakeOnboardingStore();
      expect(await store.readCompleted(), isFalse);

      await store.markCompleted();

      expect(await store.readCompleted(), isTrue);
    });

    test('markCompleted increments markCount on each call', () async {
      final fake = FakeOnboardingStore();
      expect(fake.markCount, 0);

      await fake.markCompleted();
      expect(fake.markCount, 1);

      await fake.markCompleted();
      expect(fake.markCount, 2);
    });
  });
}
