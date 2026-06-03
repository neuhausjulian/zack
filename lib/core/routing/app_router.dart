// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/features/placeholder/presentation/placeholder_screen.dart';

/// Provides the application's [GoRouter].
///
/// M001 registers exactly one route (`/`) pointing at [PlaceholderScreen].
/// go_router is pinned from M001 (D003) so that M004's notification deep-link
/// (FR-16: notification tap opens the capture screen) has a home and no
/// navigation refactor is needed later. The configuration is intentionally
/// deep-link-ready but carries no deep-link routes yet.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const PlaceholderScreen(),
      ),
    ],
  );
});
