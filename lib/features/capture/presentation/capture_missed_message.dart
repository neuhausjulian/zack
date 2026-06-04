// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The in-app, localized surface for a missed capture (R010): when a capture
/// resolves to `CaptureState.missed(reason)`, the screen renders this instead
/// of crashing or silently failing.
///
/// The message is mapped from [reason] through an exhaustive `switch`
/// expression over [MissedReason] with no default arm, so the analyzer flags
/// any future reason that forgets to provide copy here (MEM024). Every visible
/// element is painted in the neutral `color.state.missed` token
/// ([ZackColors.missed]) — never the alarm-red `ColorScheme.error` — because a
/// missed day is a calm, non-punitive state in the design language, not a
/// failure to scold the user over.
class CaptureMissedMessage extends StatelessWidget {
  /// Creates the missed-capture message for [reason].
  const CaptureMissedMessage({required this.reason, super.key});

  /// Why the capture was missed; selects the localized copy.
  final MissedReason reason;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zack = Theme.of(context).extension<ZackColors>()!;

    // Exhaustive over MissedReason (no default) so a new reason fails to
    // compile until it is given user-facing copy here (MEM024). Strings come
    // from gen-l10n, never inline literals (MEM017).
    final message = switch (reason) {
      MissedReason.permissionDenied => l10n.captureMissedPermissionDenied,
      MissedReason.permissionPermanentlyDenied =>
        l10n.captureMissedPermissionPermanentlyDenied,
    };

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Neutral status dot in the missed token (icon.missed) — calm, not
          // an alarm-red error glyph.
          Icon(Icons.circle, color: zack.missed),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: zack.missed),
          ),
        ],
      ),
    );
  }
}
