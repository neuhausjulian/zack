// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/features/diary/presentation/calendar_screen.dart';
import 'package:zack/features/diary/presentation/day_detail_screen.dart';
import 'package:zack/features/onboarding/data/onboarding_store_provider.dart';
import 'package:zack/features/onboarding/presentation/onboarding_screen.dart';
import 'package:zack/features/settings/presentation/settings_screen.dart';

part 'app_router.g.dart';

/// Resolves the durable first-run flag once, asynchronously, so the router can
/// decide whether a fresh install runs onboarding (D024, R013).
///
/// Reads [onboardingStoreProvider]'s `readCompleted()`. The store returns
/// `false` when nothing has ever been written, so a fresh install resolves
/// `false` and is redirected into the flow; a returning install resolves
/// `true` and boots straight to `/capture`. Kept as a [FutureProvider] (not
/// resolved inline in the redirect) so the redirect stays synchronous and the
/// router can render a neutral splash while the future is still pending, with
/// no flicker between capture and onboarding.
@riverpod
Future<bool> onboardingCompleted(Ref ref) =>
    ref.watch(onboardingStoreProvider).readCompleted();

/// Provides the application's [GoRouter], gated on first-run onboarding (D024).
///
/// The home route (`/`) leads with the calendar: a returning install opens
/// directly on [CalendarScreen], the diary's month-grid home surface (M005).
/// Capture stays reachable from there (and elsewhere) via the explicit
/// `/capture` route — retained as the FR-16 deep-link target (M004's
/// notification tap) pointing at [CaptureScreen], so the deep-link wiring needs
/// no navigation refactor and "a user can trigger a capture" remains reachable
/// from boot via the calendar's capture affordance.
///
/// `/onboarding` renders [OnboardingScreen] (R013). A top-level `redirect`
/// reads the resolved [onboardingCompletedProvider] flag:
///   * while the flag future is still pending, `/` renders a neutral centered
///     spinner ([_SplashScreen]) — no redirect, so there is no flicker between
///     capture and onboarding before the flag is known;
///   * once resolved `false` (fresh install), every non-`/onboarding` path is
///     redirected to `/onboarding`;
///   * once resolved `true` (completed install), `/onboarding` is redirected to
///     `/capture` so a finished user can never get stuck on onboarding, and `/`
///     stays on [CalendarScreen].
///
/// This provider `watch`es [onboardingCompletedProvider] so the router rebuilds
/// the instant the flag resolves and the redirect re-runs against the now-known
/// value. go_router is the only routing dep, pinned from M001 (D003).
@riverpod
GoRouter appRouter(Ref ref) {
  final completed = ref.watch(onboardingCompletedProvider);

  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => completed.isLoading
            ? const _SplashScreen()
            : const CalendarScreen(),
      ),
      GoRoute(
        path: '/capture',
        builder: (context, state) => const CaptureScreen(),
      ),
      GoRoute(
        path: '/day/:dayFolder',
        builder: (context, state) =>
            DayDetailScreen(dayFolder: state.pathParameters['dayFolder']!),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
    ],
    redirect: (context, state) {
      // The flag is not known yet: stay put and let `/` show the splash. Any
      // other path is left alone too — the future resolves within a frame.
      if (completed.isLoading || completed.hasError) {
        return null;
      }
      final isCompleted = completed.value ?? false;
      final path = state.uri.path;
      if (!isCompleted) {
        // Fresh install: force every non-onboarding path into the flow.
        return path == '/onboarding' ? null : '/onboarding';
      }
      // Completed install: never strand the user on onboarding.
      return path == '/onboarding' ? '/capture' : null;
    },
  );
}

/// The neutral splash shown on `/` only while the first-run flag is still
/// resolving — a centered spinner on the app surface, so the boot never
/// flickers between capture and onboarding before the durable flag is known.
class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
