// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:zack/core/theme/app_primitives.dart';

/// Semantic ("Bloom") color tokens: role-bearing values per brightness.
///
/// Each field names a *role* (DESIGN_SYSTEM.md §2.3) and resolves to a
/// brightness-correct [AppPrimitives] value. The app consumes these semantic
/// roles — never the raw primitives — so that light/dark and future visual
/// adjustments are steered in one place (MEM004, D008). The two static
/// instances [light] and [dark] are the per-brightness materializations of the
/// §2.3 table.
@immutable
class ZackSemanticColors {
  /// Creates a semantic color set with every role bound to a concrete color.
  const ZackSemanticColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceAlt,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accentPrimary,
    required this.accentAction,
    required this.accentCelebrate,
    required this.onAccent,
    required this.borderSubtle,
    required this.borderStrong,
    required this.stateSuccess,
    required this.stateWarning,
    required this.stateError,
    required this.stateMissed,
  });

  /// App background, the base surface of every screen (`color.bg.canvas`).
  final Color bgCanvas;

  /// Elevated surface for cards, sheets (`color.bg.surface`).
  final Color bgSurface;

  /// Recessed alternate surface, e.g. chip backgrounds (`color.bg.surfaceAlt`).
  final Color bgSurfaceAlt;

  /// Primary text: headings and body (`color.text.primary`).
  final Color textPrimary;

  /// Secondary text: descriptions, labels (`color.text.secondary`).
  final Color textSecondary;

  /// Tertiary text: hints, placeholders (`color.text.tertiary`).
  final Color textTertiary;

  /// Brand / active-state accent (`color.accent.primary`).
  final Color accentPrimary;

  /// Action accent for triggers and primary buttons (`color.accent.action`).
  final Color accentAction;

  /// Celebration accent for the "punctual" moment (`color.accent.celebrate`).
  final Color accentCelebrate;

  /// Text/icon color on accent (green) surfaces (`color.on.accent`).
  final Color onAccent;

  /// Subtle border, default dividers (`color.border.subtle`).
  final Color borderSubtle;

  /// Strong border for hover, focus, emphasis (`color.border.strong`).
  final Color borderStrong;

  /// Success state, confirmed actions (`color.state.success`).
  final Color stateSuccess;

  /// Warning state, hints, missing permissions (`color.state.warning`).
  final Color stateWarning;

  /// Error state, error messages, deletion (`color.state.error`).
  final Color stateError;

  /// Missed-day state: neutral, not alarming (`color.state.missed`).
  final Color stateMissed;

  /// Light-mode role mapping (§2.3 "hell" column).
  static const ZackSemanticColors light = ZackSemanticColors(
    bgCanvas: AppPrimitives.cream,
    bgSurface: AppPrimitives.white,
    bgSurfaceAlt: AppPrimitives.surfaceAltLight,
    textPrimary: AppPrimitives.ink,
    textSecondary: AppPrimitives.olive,
    textTertiary: AppPrimitives.textTertiaryLight,
    accentPrimary: AppPrimitives.greenHero,
    accentAction: AppPrimitives.greenFresh,
    accentCelebrate: AppPrimitives.sun,
    onAccent: AppPrimitives.greenDeep,
    borderSubtle: AppPrimitives.borderSubtleLight,
    borderStrong: AppPrimitives.borderStrongLight,
    stateSuccess: AppPrimitives.greenHero,
    stateWarning: AppPrimitives.warningLight,
    stateError: AppPrimitives.clay,
    stateMissed: AppPrimitives.missedLight,
  );

  /// Dark-mode role mapping (§2.3 "dunkel" column).
  static const ZackSemanticColors dark = ZackSemanticColors(
    bgCanvas: AppPrimitives.darkBg,
    bgSurface: AppPrimitives.darkSurface,
    bgSurfaceAlt: AppPrimitives.surfaceAltDark,
    textPrimary: AppPrimitives.darkText,
    textSecondary: AppPrimitives.darkMuted,
    textTertiary: AppPrimitives.textTertiaryDark,
    accentPrimary: AppPrimitives.greenFresh,
    accentAction: AppPrimitives.greenBright,
    accentCelebrate: AppPrimitives.sun,
    onAccent: AppPrimitives.greenDeep,
    borderSubtle: AppPrimitives.borderSubtleDark,
    borderStrong: AppPrimitives.borderStrongDark,
    stateSuccess: AppPrimitives.greenFresh,
    stateWarning: AppPrimitives.warningDark,
    stateError: AppPrimitives.errorDark,
    stateMissed: AppPrimitives.missedDark,
  );
}
