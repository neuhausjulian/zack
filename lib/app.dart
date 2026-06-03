// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/routing/app_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// Root widget of the Zack application.
///
/// This is the real composition root for M001: a Riverpod [ConsumerWidget]
/// building a [MaterialApp.router] driven by the go_router configuration
/// ([appRouterProvider]). It deliberately leaves clear attach points for the
/// later slices:
///   * S02 supplies `theme` / `darkThemeData` built from the design tokens.
///   * S03 supplies `localizationsDelegates` / `supportedLocales` via gen-l10n.
/// Until then the app renders on Material defaults with no localization.
class ZackApp extends ConsumerWidget {
  /// Creates the root application widget.
  const ZackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      routerConfig: router,
      // S02 fills these with ThemeData built from the typed design tokens.
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      // gen-l10n wiring (DE/EN). S03 fills the real strings; the machinery
      // (delegates + supported locales) lives here from S01.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
