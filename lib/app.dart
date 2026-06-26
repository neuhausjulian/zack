// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/notifications/data/notification_scheduler_provider.dart';
import 'package:zack/features/notifications/domain/notification_scheduler.dart';
import 'package:zack/features/settings/presentation/language_override_controller.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// Root widget of the Zack application.
///
/// This is the real composition root: a Riverpod [ConsumerStatefulWidget]
/// building a [MaterialApp.router] driven by the go_router configuration
/// ([appRouterProvider]), and the single place that bridges a notification tap
/// into navigation.
///
/// At mount it subscribes to the [NotificationScheduler] port's
/// [NotificationScheduler.taps] stream (resolved via
/// [notificationSchedulerProvider]) and, on each [NotificationTapPayload],
/// drives the assembled go_router router to the payload's deep-link route — a
/// tapped daily prompt opens `/capture` (FR-16). It consumes ONLY the
/// project-owned port here (no plugin import), so the composition root stays
/// plugin-free and the tap path is VM-provable by fake-overriding the provider.
/// The [StreamSubscription] is disposed with the widget so the bridge has no
/// lifetime beyond the app.
class ZackApp extends ConsumerStatefulWidget {
  /// Creates the root application widget.
  const ZackApp({super.key});

  @override
  ConsumerState<ZackApp> createState() => _ZackAppState();
}

class _ZackAppState extends ConsumerState<ZackApp> {
  StreamSubscription<NotificationTapPayload>? _tapSubscription;

  @override
  void initState() {
    super.initState();
    // Bridge notification taps -> deep-link navigation. Read the port (not the
    // plugin) and the router from the same container the app renders against,
    // so a synthetic tap injected by the fake routes through the real router.
    final scheduler = ref.read(notificationSchedulerProvider);
    _tapSubscription = scheduler.taps.listen((payload) {
      // go() returns void on GoRouter; navigation is fire-and-forget here.
      ref.read(appRouterProvider).go(payload.route);
    });
  }

  @override
  void dispose() {
    unawaited(_tapSubscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    // The in-app language override (S03/M006): null preserves the EXACT
    // system-following behavior, non-null forces DE or EN live (no restart).
    final overrideLocale = ref.watch(languageOverrideProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: router,
      locale: overrideLocale,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // gen-l10n wiring (DE/EN). S03 fills the real strings; the machinery
      // (delegates + supported locales) lives here from S01.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
