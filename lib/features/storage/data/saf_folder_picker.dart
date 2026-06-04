// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

/// The seam for the one-time ACTION_OPEN_DOCUMENT_TREE folder pick.
///
/// Launching the system folder picker and taking a *persistable* URI
/// permission is the un-simulatable core of M003 -- there is no VM stand-in
/// for the OS document-tree dialog. This port isolates that single capability
/// behind a project-owned interface so `package:saf_util` stays confined to the
/// storage/data adapters (D009/D016 seam discipline): unit tests supply an
/// in-memory fake while production resolves to `SafFolderPickerImpl` via
/// `safFolderPickerProvider`.
///
/// On a successful (non-null) pick the caller persists the returned URI via
/// `PickedTreeStore.writeTreeUri` so the granted tree survives process death
/// and a cold relaunch never re-prompts the picker.
// ignore: one_member_abstracts
abstract interface class SafFolderPicker {
  /// Launches the system folder picker and returns the granted `content://`
  /// tree URI string, or `null` when the user cancels.
  ///
  /// The implementation requests both write and *persistable* permission, so a
  /// non-null result is a durably re-resolvable write target, not just a
  /// one-shot grant.
  Future<String?> pickTree();
}
