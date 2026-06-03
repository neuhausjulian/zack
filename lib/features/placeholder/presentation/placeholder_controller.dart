// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/placeholder/domain/placeholder_state.dart';

part 'placeholder_controller.g.dart';

/// Trivial provider that exercises the `riverpod_generator` codegen surface.
///
/// This is a bootstrap proof for S01/T02 — it confirms `build_runner` generates
/// `*.g.dart` for `@riverpod`. Real controllers arrive in later milestones.
@riverpod
PlaceholderState placeholderController(Ref ref) {
  return const PlaceholderState(label: 'Zack');
}
