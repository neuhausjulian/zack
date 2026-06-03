// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:zack/core/theme/app_primitives.dart';
import 'package:zack/core/theme/app_semantic_colors.dart';

/// Light and dark [ThemeData] for the Zack app.
///
/// Both themes are built from the typed "Bloom" design-token classes under this
/// same `core/theme/` directory: primitive values ([AppPrimitives]) mapped to
/// per-brightness roles ([ZackSemanticColors]), then projected onto a Material
/// [ColorScheme]. App-specific roles that have no stock Material slot are
/// carried by the [ZackColors] [ThemeExtension] (R003, MEM004, D008).
///
/// `app.dart` consumes only [light] / [dark]; their signatures are stable.
///
/// ### Non-stock-Material roles (carried by [ZackColors])
///   * `color.accent.celebrate` — light/dark `#F4A93B`
///   * `color.on.accent`        — light/dark `#0F3D22`
///   * `color.state.missed`     — light `#B9B3A4` / dark `#4A4F3F`
abstract final class AppTheme {
  const AppTheme._();

  /// The light theme.
  static ThemeData get light => _build(Brightness.light);

  /// The dark theme.
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final sem =
        brightness == Brightness.dark
            ? ZackSemanticColors.dark
            : ZackSemanticColors.light;
    final zackColors =
        brightness == Brightness.dark ? ZackColors.dark : ZackColors.light;

    // Seed from the brand accent, then override the slots that map cleanly onto
    // semantic roles so the scheme reflects the design tokens rather than the
    // seed's derived ramp.
    final colorScheme = ColorScheme.fromSeed(
      seedColor: sem.accentPrimary,
      brightness: brightness,
    ).copyWith(
      surface: sem.bgCanvas,
      onSurface: sem.textPrimary,
      primary: sem.accentPrimary,
      onPrimary: sem.onAccent,
      secondary: sem.accentAction,
      error: sem.stateError,
      outline: sem.borderSubtle,
      outlineVariant: sem.borderStrong,
    );

    return ThemeData(
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: sem.bgCanvas,
      textTheme: _textTheme,
      extensions: <ThemeExtension<dynamic>>[zackColors],
    );
  }

  /// Scale-only text theme from DESIGN_SYSTEM.md §3.3 (sizes, weights,
  /// line-heights). No `fontFamily` is set: the Fraunces/Nunito Sans assets are
  /// not bundled (D008), so the scale rides the platform default font. `height`
  /// is expressed as the unitless line-height / font-size ratio.
  static const TextTheme _textTheme = TextTheme(
    // type.display.l — 40 / 500 / 44
    displayLarge: TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w500,
      height: 44 / 40,
    ),
    // type.display.m — 30 / 500 / 36
    displayMedium: TextStyle(
      fontSize: 30,
      fontWeight: FontWeight.w500,
      height: 36 / 30,
    ),
    // type.title.l — 22 / 500 / 28
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w500,
      height: 28 / 22,
    ),
    // type.title.m — 18 / 600 / 24
    titleMedium: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 24 / 18,
    ),
    // type.body.l — 16 / 400 / 26
    bodyLarge: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 26 / 16,
    ),
    // type.body.m — 14 / 400 / 22
    bodyMedium: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 22 / 14,
    ),
    // type.label — 13 / 600 / 18
    labelLarge: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      height: 18 / 13,
    ),
  );
}

/// App-specific color roles that have no stock Material `ColorScheme` slot.
///
/// Sourced from the typed design tokens and registered per brightness in
/// [AppTheme._build]'s `extensions` list, so widgets read app roles via
/// `Theme.of(context).extension<ZackColors>()`. The [light] / [dark] instances
/// differ only in [missed] — [celebrate] and [onAccent] are brightness-stable
/// per the design table.
@immutable
class ZackColors extends ThemeExtension<ZackColors> {
  /// Creates the app-specific color extension; all roles are required.
  const ZackColors({
    required this.celebrate,
    required this.onAccent,
    required this.missed,
  });

  /// "Punctual" reward accent (design role `color.accent.celebrate`).
  final Color celebrate;

  /// Text/icon color on accent surfaces (design role `color.on.accent`).
  final Color onAccent;

  /// Neutral "missed" day color (design role `color.state.missed`).
  final Color missed;

  /// Light-mode instance (§2.3 "hell": missed `#B9B3A4`).
  static const ZackColors light = ZackColors(
    celebrate: AppPrimitives.sun,
    onAccent: AppPrimitives.greenDeep,
    missed: AppPrimitives.missedLight,
  );

  /// Dark-mode instance (§2.3 "dunkel": missed `#4A4F3F`).
  static const ZackColors dark = ZackColors(
    celebrate: AppPrimitives.sun,
    onAccent: AppPrimitives.greenDeep,
    missed: AppPrimitives.missedDark,
  );

  @override
  ZackColors copyWith({Color? celebrate, Color? onAccent, Color? missed}) {
    return ZackColors(
      celebrate: celebrate ?? this.celebrate,
      onAccent: onAccent ?? this.onAccent,
      missed: missed ?? this.missed,
    );
  }

  @override
  ZackColors lerp(ThemeExtension<ZackColors>? other, double t) {
    if (other is! ZackColors) {
      return this;
    }
    return ZackColors(
      celebrate: Color.lerp(celebrate, other.celebrate, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      missed: Color.lerp(missed, other.missed, t)!,
    );
  }
}
