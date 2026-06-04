// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:saf_util/saf_util.dart';
import 'package:zack/features/storage/data/saf_folder_picker.dart';

/// The production [SafFolderPicker] adapter over `package:saf_util`.
///
/// Together with `real_entry_repository.dart` this is one of the only files in
/// the app permitted to import a `saf_*` package (D009/D016; T05 asserts the
/// boundary): it is where the platform folder-pick is translated into the
/// project-owned seam, keeping the controller, UI, and domain plugin-free.
///
/// Not exercised by VM unit tests -- those override `safFolderPickerProvider`
/// with a fake. It is proven on-device at milestone UAT (D006/MEM006:
/// analyze-only in CI, no emulator).
class SafFolderPickerImpl implements SafFolderPicker {
  /// Creates the production picker. Stateless; one is constructed per app run.
  const SafFolderPickerImpl();

  @override
  Future<String?> pickTree() async {
    // persistablePermission:true is the load-bearing flag: it is what makes the
    // platform side call takePersistableUriPermission on the granted tree, so
    // the grant -- and thus the write target re-resolved from the persisted
    // URI -- survives process death and a cold relaunch. writePermission:true
    // grants the write access the adapter needs to land the capture files.
    final picked = await SafUtil().pickDirectory(
      writePermission: true,
      persistablePermission: true,
    );
    // Null when the user cancels the system dialog; otherwise the granted
    // content:// tree URI the caller persists via PickedTreeStore.writeTreeUri.
    return picked?.uri;
  }
}
