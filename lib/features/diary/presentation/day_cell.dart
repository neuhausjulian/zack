// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:zack/core/theme/app_primitives.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// One pure, stateless calendar day cell rendering [day] in one neutral
/// [DayState] (D030 token mapping — no new token layer).
///
/// Every state is rendered neutrally and distinctly, never as a failure/red:
///   * [DayState.hasPhoto] — a filled square ([AspectRatio] 1.0) placeholder
///     box in the surface-container tone standing in for the real thumbnail
///     (real thumbnail bytes land in S05), with a small photo glyph.
///   * [DayState.noPhoto] / [DayState.unanswered] / [DayState.unknown] —
///     quiet, distinct outlined cells in the neutral [ZackColors.missed] token,
///     each with its own glyph (an open circle, a calm dash, a question mark)
///     so the three read apart without any of them implying blame.
///
/// Each cell is wrapped in a [Semantics] label drawn from the T01 ARB keys so
/// the VM widget test can assert the three states are each present by their
/// distinct localized labels, and screen readers announce a neutral phrase.
/// [state] is null for a day with no folder at all — rendered as a bare,
/// label-free empty cell so an empty day is simply an empty day.
class DayCell extends StatelessWidget {
  /// Creates a cell for [day] (1..31) in [state]; a null [state] is an empty
  /// (no-folder) day rendered as a quiet blank cell with no a11y label.
  const DayCell({required this.day, required this.state, super.key});

  /// The day-of-month number shown in the cell.
  final int day;

  /// The neutral state this day reads as, or null for a day with no folder.
  final DayState? state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zack = Theme.of(context).extension<ZackColors>()!;
    final scheme = Theme.of(context).colorScheme;

    final state = this.state;
    if (state == null) {
      // A day with no folder: a bare, unlabelled empty cell filling its slot.
      return Center(
        child: Text('$day', style: TextStyle(color: zack.missed)),
      );
    }

    final label = _semanticsLabel(l10n, state);
    // Each populated cell fills the slot its grid row gives it (so the grid,
    // not the cell, owns layout and never overflows). The has-photo thumbnail
    // box is the one square element: an AspectRatio 1.0 placeholder centered
    // inside the slot (real thumbnail bytes are S05).
    //
    // container + excludeSemantics: the cell publishes exactly its neutral
    // state label as a single node, rather than merging the day-number Text and
    // glyph into the label, so a screen reader (and the widget test's
    // bySemanticsLabel) sees the clean state phrase.
    return Semantics(
      label: label,
      container: true,
      excludeSemantics: true,
      child: switch (state) {
        // Has-photo: a centered square placeholder box for the thumbnail (S05).
        DayState.hasPhoto => _PhotoCell(day: day, color: scheme.onSurface),
        // No-photo / unanswered / unknown: quiet outlined neutral cells in the
        // missed token, distinguished only by their glyph — never alarm red.
        DayState.noPhoto => _NeutralCell(
            day: day,
            icon: Icons.circle_outlined,
            color: zack.missed,
          ),
        DayState.unanswered => _NeutralCell(
            day: day,
            icon: Icons.remove,
            color: zack.missed,
          ),
        DayState.unknown => _NeutralCell(
            day: day,
            icon: Icons.help_outline,
            color: zack.missed,
          ),
      },
    );
  }

  /// Maps [state] to its neutral localized [Semantics] label (T01 ARB keys).
  static String _semanticsLabel(AppLocalizations l10n, DayState state) {
    return switch (state) {
      DayState.hasPhoto => l10n.calendarDayHasPhotoLabel,
      DayState.noPhoto => l10n.calendarDayNoPhotoLabel,
      DayState.unanswered => l10n.calendarDayUnansweredLabel,
      DayState.unknown => l10n.calendarDayUnknownLabel,
    };
  }
}

/// The has-photo cell: a centered square ([AspectRatio] 1.0) placeholder box
/// in the surface-container tone, standing in for the real thumbnail (S05),
/// with a small photo glyph over the day number. The AspectRatio is centered
/// inside the slot rather than driving the slot's size, so the grid owns the
/// layout.
class _PhotoCell extends StatelessWidget {
  const _PhotoCell({required this.day, required this.color});

  final int day;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppPrimitives.radiusXs),
          ),
          child: _CellContents(
            day: day,
            icon: Icons.photo_outlined,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// A quiet outlined neutral cell (no-photo / unanswered / unknown): a thin
/// [color] border filling the slot around the day number and its distinguishing
/// [icon].
class _NeutralCell extends StatelessWidget {
  const _NeutralCell({
    required this.day,
    required this.icon,
    required this.color,
  });

  final int day;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(AppPrimitives.radiusXs),
      ),
      child: _CellContents(day: day, icon: icon, color: color),
    );
  }
}

/// The shared inner layout for a populated cell: the day number above its
/// state glyph, both in [color], centered, clipped to the slot. [FittedBox]
/// scales the content down on a very short row rather than overflowing.
class _CellContents extends StatelessWidget {
  const _CellContents({
    required this.day,
    required this.icon,
    required this.color,
  });

  final int day;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$day', style: TextStyle(color: color)),
            const SizedBox(height: AppPrimitives.space1),
            Icon(icon, size: 16, color: color),
          ],
        ),
      ),
    );
  }
}
