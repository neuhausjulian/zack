// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';

/// Primitive ("Bloom") design tokens: raw, role-free values.
///
/// These are the lowest tier of the token system (DESIGN_SYSTEM.md §1/§12,
/// MEM004, D008). A primitive carries only a value — a concrete green, a
/// concrete number — never a meaning. Semantic tokens (`ZackSemanticColors`)
/// map roles onto these primitives per brightness; the app consumes semantics,
/// not these raw values directly.
///
/// Sources: colors §2.2 + §2.3, spacing §4, radii §6.2, motion §8.
abstract final class AppPrimitives {
  const AppPrimitives._();

  // ---------------------------------------------------------------------------
  // Colors — §2.2 base palette
  // ---------------------------------------------------------------------------

  /// Warm cream neutral (`color.base.cream`, #F7F4EA).
  static const Color cream = Color(0xFFF7F4EA);

  /// Pure white (`color.base.white`, #FFFFFF).
  static const Color white = Color(0xFFFFFFFF);

  /// Warm green-black ink (`color.base.ink`, #1E2A1E).
  static const Color ink = Color(0xFF1E2A1E);

  /// Olive grey (`color.base.olive`, #6E7468).
  static const Color olive = Color(0xFF6E7468);

  /// Hero green (`color.base.greenHero`, #2FA75A).
  static const Color greenHero = Color(0xFF2FA75A);

  /// Fresh green (`color.base.greenFresh`, #38C46B).
  static const Color greenFresh = Color(0xFF38C46B);

  /// Bright green for dark mode (`color.base.greenBright`, #5CD587).
  static const Color greenBright = Color(0xFF5CD587);

  /// Deep green for text on green surfaces (`color.base.greenDeep`, #0F3D22).
  static const Color greenDeep = Color(0xFF0F3D22);

  /// Apricot sun tone (`color.base.sun`, #F4A93B).
  static const Color sun = Color(0xFFF4A93B);

  /// Warm red-brown clay, used for errors (`color.base.clay`, #CE4B2E).
  static const Color clay = Color(0xFFCE4B2E);

  /// Dark mode background (`color.base.darkBg`, #13160F).
  static const Color darkBg = Color(0xFF13160F);

  /// Dark mode surface (`color.base.darkSurface`, #1C2016).
  static const Color darkSurface = Color(0xFF1C2016);

  /// Dark mode light text (`color.base.darkText`, #EEF1E6).
  static const Color darkText = Color(0xFFEEF1E6);

  /// Dark mode muted text (`color.base.darkMuted`, #9AA08C).
  static const Color darkMuted = Color(0xFF9AA08C);

  // ---------------------------------------------------------------------------
  // Colors — §2.3 brightness-specific values not covered by the §2.2 base table
  // ---------------------------------------------------------------------------

  /// Light alternate surface (`color.bg.surfaceAlt` hell, #F1ECDF).
  static const Color surfaceAltLight = Color(0xFFF1ECDF);

  /// Dark alternate surface (`color.bg.surfaceAlt` dunkel, #232818).
  static const Color surfaceAltDark = Color(0xFF232818);

  /// Light tertiary text (`color.text.tertiary` hell, #9A9E90).
  static const Color textTertiaryLight = Color(0xFF9A9E90);

  /// Dark tertiary text (`color.text.tertiary` dunkel, #6E7464).
  static const Color textTertiaryDark = Color(0xFF6E7464);

  /// Light subtle border (`color.border.subtle` hell, #E7E1D2).
  static const Color borderSubtleLight = Color(0xFFE7E1D2);

  /// Dark subtle border (`color.border.subtle` dunkel, #2A2E22).
  static const Color borderSubtleDark = Color(0xFF2A2E22);

  /// Light strong border (`color.border.strong` hell, #D8D0BE).
  static const Color borderStrongLight = Color(0xFFD8D0BE);

  /// Dark strong border (`color.border.strong` dunkel, #353A2B).
  static const Color borderStrongDark = Color(0xFF353A2B);

  /// Light warning (`color.state.warning` hell, #E8932A).
  static const Color warningLight = Color(0xFFE8932A);

  /// Dark warning (`color.state.warning` dunkel, #F4A93B). Equal to [sun].
  static const Color warningDark = Color(0xFFF4A93B);

  /// Dark error (`color.state.error` dunkel, #E2674A).
  static const Color errorDark = Color(0xFFE2674A);

  /// Light "missed" neutral (`color.state.missed` hell, #B9B3A4).
  static const Color missedLight = Color(0xFFB9B3A4);

  /// Dark "missed" neutral (`color.state.missed` dunkel, #4A4F3F).
  static const Color missedDark = Color(0xFF4A4F3F);

  // ---------------------------------------------------------------------------
  // Spacing — §4, 4-pt scale
  // ---------------------------------------------------------------------------

  /// No gap (`space.0`, 0).
  static const double space0 = 0;

  /// Tiny gap (`space.1`, 4).
  static const double space1 = 4;

  /// Small gap (`space.2`, 8).
  static const double space2 = 8;

  /// Medium gap (`space.3`, 12).
  static const double space3 = 12;

  /// Standard gap (`space.4`, 16).
  static const double space4 = 16;

  /// Large gap (`space.5`, 24).
  static const double space5 = 24;

  /// Extra large gap (`space.6`, 32).
  static const double space6 = 32;

  /// XL gap (`space.7`, 48).
  static const double space7 = 48;

  /// XXL gap (`space.8`, 64).
  static const double space8 = 64;

  // ---------------------------------------------------------------------------
  // Radii — §6.2
  // ---------------------------------------------------------------------------

  /// Very small radius (`radius.xs`, 6).
  static const double radiusXs = 6;

  /// Small radius (`radius.s`, 10).
  static const double radiusS = 10;

  /// Medium radius (`radius.m`, 14).
  static const double radiusM = 14;

  /// Large radius (`radius.l`, 20).
  static const double radiusL = 20;

  /// Very large radius (`radius.xl`, 28).
  static const double radiusXl = 28;

  /// Pill radius (`radius.pill`, 999).
  static const double radiusPill = 999;

  // ---------------------------------------------------------------------------
  // Motion — §8 durations
  // ---------------------------------------------------------------------------

  /// Quick motion (`motion.duration.quick`, 120 ms).
  static const Duration motionQuick = Duration(milliseconds: 120);

  /// Base motion (`motion.duration.base`, 200 ms).
  static const Duration motionBase = Duration(milliseconds: 200);

  /// Gentle motion (`motion.duration.gentle`, 320 ms).
  static const Duration motionGentle = Duration(milliseconds: 320);
}
