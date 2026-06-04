// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/onboarding/data/onboarding_store.dart';
import 'package:zack/features/onboarding/data/shared_prefs_onboarding_store.dart';

part 'onboarding_store_provider.g.dart';

/// The injection seam for the [OnboardingStore] the composition root reads to
/// decide whether a fresh install runs onboarding.
///
/// Mirrors `pickedTreeStoreProvider` (D009/D016): production resolves to the
/// `shared_preferences`-backed [SharedPrefsOnboardingStore], while unit tests
/// override it with an in-memory fake via
/// `onboardingStoreProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.
@riverpod
OnboardingStore onboardingStore(Ref ref) => const SharedPrefsOnboardingStore();
