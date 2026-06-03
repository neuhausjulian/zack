// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:freezed_annotation/freezed_annotation.dart';

part 'placeholder_state.freezed.dart';

/// Trivial immutable model that exercises the `freezed` codegen surface.
///
/// This is a bootstrap proof for S01/T02 — it confirms `build_runner` generates
/// `*.freezed.dart`. Real domain models arrive in later feature milestones.
@freezed
abstract class PlaceholderState with _$PlaceholderState {
  /// Creates a placeholder state holding a single [label].
  const factory PlaceholderState({required String label}) = _PlaceholderState;
}
