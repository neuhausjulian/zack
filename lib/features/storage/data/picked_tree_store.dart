// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The seam for persisting the user's picked SAF tree URI across process death.
///
/// `takePersistableUriPermission` keeps the OS-side GRANT alive across a
/// restart, but the app must still durably remember *which* `content://` tree
/// it was granted so it can re-resolve the write target on a cold relaunch
/// without re-prompting the folder picker (D016). This port isolates the
/// single-key
/// durable state behind a project-owned interface.
///
/// Mirrors the `EntryRepository` and `CameraPlatform` seam discipline
/// (D009/D016): the interface is pure Dart with no plugin import, so the SAF
/// adapter that depends on it is VM-fakeable — unit tests supply an in-memory
/// fake while production resolves to the `shared_preferences`-backed
/// implementation via `pickedTreeStoreProvider`.
abstract interface class PickedTreeStore {
  /// Returns the persisted SAF tree URI string, or `null` if no folder has been
  /// picked yet (or it was cleared).
  Future<String?> readTreeUri();

  /// Durably persists [uri] as the picked SAF tree, overwriting any prior
  /// value.
  Future<void> writeTreeUri(String uri);

  /// Forgets the persisted tree URI, returning the store to the "no folder
  /// picked" state.
  Future<void> clear();
}
