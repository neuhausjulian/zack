// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';

/// Light and dark [ThemeData] for the Zack app.
///
/// S01 establishes only the *skeleton*: both themes are built from a single
/// stock seed color so the app compiles and runs themed. S02 owns R003 and
/// will replace [_seed] / these factories with `ThemeData` built from the typed
/// design-token classes (primitive + semantic, light/dark) under this same
/// `core/theme/` directory — without restructuring how `app.dart` consumes the
/// two getters below.
///
/// ### S02 attach point — non-stock-Material roles
/// The design system defines roles that do **not** map onto stock Material
/// `ColorScheme` slots and therefore require a [ThemeExtension] (see
/// [ZackColors] below):
///   * `color.accent.celebrate` — light/dark `#F4A93B`
///   * `color.on.accent`        — light/dark `#0F3D22`
///   * `color.state.missed`     — light `#B9B3A4` / dark `#4A4F3F`
/// S01 ships the extension as an unpopulated seam; S02 fills the real token
/// values (sourced from the typed token classes, not literal hexes here).
abstract final class AppTheme {
  const AppTheme._();

  /// Placeholder seed color for the S01 skeleton. Replaced by the design
  /// tokens in S02.
  static const Color _seed = Color(0xFF2FA75A);

  /// The light theme.
  static ThemeData get light => _build(Brightness.light);

  /// The dark theme.
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: _seed,
        brightness: brightness,
      ),
      // S02: attach the populated ZackColors extension here.
      extensions: const <ThemeExtension<dynamic>>[],
    );
  }
}

/// App-specific color roles that have no stock Material `ColorScheme` slot.
///
/// S01 declares the seam only — every field is nullable and unset. S02 will
/// populate it with the real design-token values (celebrate / onAccent /
/// missed, each with a light and dark value) and register it in
/// [AppTheme._build]'s `extensions` list, so widgets can read app roles via
/// `Theme.of(context).extension<ZackColors>()`.
@immutable
class ZackColors extends ThemeExtension<ZackColors> {
  /// Creates the app-specific color extension. All roles are optional in S01.
  const ZackColors({
    this.celebrate,
    this.onAccent,
    this.missed,
  });

  /// "Punctual" reward accent (design role `color.accent.celebrate`).
  final Color? celebrate;

  /// Text/icon color on accent surfaces (design role `color.on.accent`).
  final Color? onAccent;

  /// Neutral "missed" day color (design role `color.state.missed`).
  final Color? missed;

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
      celebrate: Color.lerp(celebrate, other.celebrate, t),
      onAccent: Color.lerp(onAccent, other.onAccent, t),
      missed: Color.lerp(missed, other.missed, t),
    );
  }
}
