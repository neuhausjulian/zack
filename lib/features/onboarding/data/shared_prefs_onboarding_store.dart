// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:shared_preferences/shared_preferences.dart';
import 'package:zack/features/onboarding/data/onboarding_store.dart';

/// The production [OnboardingStore] backed by `shared_preferences`.
///
/// This is the ONLY file in the onboarding feature permitted to import
/// `package:shared_preferences` (D009/MEM020 single-plugin-import discipline,
/// mirroring `SharedPrefsPickedTreeStore`): it is the boundary where the
/// plugin's key/value API is translated into the project-owned seam, so the
/// onboarding controller and everything above it stay plugin-free and
/// VM-fakeable.
///
/// Not exercised by VM unit tests — those override `onboardingStoreProvider`
/// with an in-memory fake. It is wired into production via that provider and
/// proven on-device at milestone UAT (D006/MEM006: analyze-only in CI).
class SharedPrefsOnboardingStore implements OnboardingStore {
  /// Creates the production store. Stateless; the plugin owns durable state.
  const SharedPrefsOnboardingStore();

  /// The single namespaced key under which the onboarding-completed flag is
  /// stored.
  static const String _completedKey = 'zack.onboarding.completed';

  @override
  Future<bool> readCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_completedKey) ?? false;
  }

  @override
  Future<void> markCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_completedKey, true);
  }
}
