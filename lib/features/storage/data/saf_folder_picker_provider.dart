// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/storage/data/saf_folder_picker.dart';
import 'package:zack/features/storage/data/saf_folder_picker_impl.dart';

part 'saf_folder_picker_provider.g.dart';

/// The injection seam for the [SafFolderPicker] the storage flow picks the SAF
/// tree through.
///
/// Mirrors `pickedTreeStoreProvider`/`cameraPlatformProvider` (D009/D016):
/// production resolves to the `saf_util`-backed [SafFolderPickerImpl], while
/// unit tests override it with an in-memory fake via
/// `safFolderPickerProvider.overrideWithValue(fake)` so no plugin is touched
/// under the VM.
@riverpod
SafFolderPicker safFolderPicker(Ref ref) => const SafFolderPickerImpl();
