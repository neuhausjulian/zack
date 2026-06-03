// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/placeholder/presentation/placeholder_controller.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The single placeholder screen registered on the router in M001.
///
/// It exercises the architecture end-to-end: it is a Riverpod [ConsumerWidget]
/// that reads [placeholderControllerProvider] (a `@riverpod` provider returning
/// a `freezed` model), proving the running app actually consumes generated
/// code. This screen is the shared attach point that S02 themes and S03
/// localizes; its hardcoded label is replaced by an ARB string in S03.
class PlaceholderScreen extends ConsumerWidget {
  /// Creates the placeholder screen.
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The provider is still watched so the running app exercises the
    // freezed/@riverpod codegen surface, even though its value no longer
    // drives any user-facing string (all visible/a11y text is ARB-sourced).
    ref.watch(placeholderControllerProvider);
    // Every user-facing string comes from ARB via gen-l10n (no hardcoded UI
    // string): the visible foundation welcome diverges DE/EN, and the a11y
    // label uses the brand word.
    final l10n = AppLocalizations.of(context);
    // Consume a semantic token so the screen renders themed from the design
    // tokens (S02): the title colors via the `onAccent` ZackColors role.
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Scaffold(
      body: Center(
        child: Semantics(
          label: l10n.appTitle,
          child: Text(
            l10n.placeholderWelcome,
            style: TextStyle(color: zack.onAccent),
          ),
        ),
      ),
    );
  }
}
