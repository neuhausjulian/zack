// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(onboardingCompleted)
final onboardingCompletedProvider = OnboardingCompletedProvider._();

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

final class OnboardingCompletedProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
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
  OnboardingCompletedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingCompletedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingCompletedHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return onboardingCompleted(ref);
  }
}

String _$onboardingCompletedHash() =>
    r'6e9338b3aaf7b6bcde222227cc4bdc1e1b4bb053';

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

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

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

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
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
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'7b60d3c1734ea8c2c21f02138a146e91f532d966';
