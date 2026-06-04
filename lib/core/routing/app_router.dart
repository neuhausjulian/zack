// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';

/// Provides the application's [GoRouter].
///
/// The home route (`/`) renders [CaptureScreen] so a cold launch opens directly
/// on the capture screen and its Spontan shutter — M002's "a user can trigger a
/// capture" success criterion is reachable from boot, not only by forced
/// navigation. `/capture` is retained as the explicit FR-16 deep-link target
/// (M004's notification tap) pointing at the same screen, so the deep-link
/// wiring needs no navigation refactor later.
///
/// go_router is pinned from M001 (D003).
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const CaptureScreen(),
      ),
      GoRoute(
        path: '/capture',
        builder: (context, state) => const CaptureScreen(),
      ),
    ],
  );
});
