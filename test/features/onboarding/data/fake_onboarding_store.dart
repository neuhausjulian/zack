// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:zack/features/onboarding/data/onboarding_store.dart';

/// A hardware-free [OnboardingStore] for VM tests.
///
/// Holds the onboarding-completed flag as an in-memory boolean that defaults to
/// false (fresh install), mirroring the port's false-on-empty contract. A test
/// can seed [completed] via the constructor to simulate a returning install,
/// and [markCount] records how many times [markCompleted] was called so a test
/// can assert the flow marked completion exactly once.
class FakeOnboardingStore implements OnboardingStore {
  /// Creates a fake whose stored flag starts at [completed] (default false,
  /// matching the false-on-empty contract).
  FakeOnboardingStore({this.completed = false});

  /// The current in-memory completed flag.
  bool completed;

  /// The number of times [markCompleted] was called. Starts at zero.
  int markCount = 0;

  @override
  Future<bool> readCompleted() async => completed;

  @override
  Future<void> markCompleted() async {
    completed = true;
    markCount++;
  }
}
