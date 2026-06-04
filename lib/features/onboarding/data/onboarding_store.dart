// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The seam for durably remembering whether first-run onboarding has completed.
///
/// First-run detection needs a single durable boolean: a fresh install must run
/// the onboarding flow, while a returning install boots straight to `/capture`.
/// This port isolates that one-key durable state behind a project-owned
/// interface so the onboarding controller and UI stay plugin-free and
/// VM-fakeable.
///
/// Mirrors `PickedTreeStore` (D016/MEM020): the interface is pure Dart with no
/// plugin import, so the `shared_preferences`-backed adapter that depends on it
/// is the only sanctioned plugin importer — unit tests supply an in-memory fake
/// while production resolves via `onboardingStoreProvider`.
///
/// [readCompleted] returns `false` when nothing has ever been written, so a
/// fresh install (empty prefs) runs onboarding. Two members keep this a
/// genuine seam, so no `one_member_abstracts` ignore is needed.
abstract interface class OnboardingStore {
  /// Returns whether onboarding has been marked complete. `false` when never
  /// written, so a fresh install runs the onboarding flow.
  Future<bool> readCompleted();

  /// Durably records that onboarding has completed, so subsequent boots skip
  /// the flow.
  Future<void> markCompleted();
}
