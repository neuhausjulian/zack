// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/storage_failure_kind.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_missed_message.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The user-facing `/capture` screen: dual front|back preview, a localized
/// "Spontan" shutter that runs S01's `captureSequential()`, and a side-by-side
/// unfiltered result view (FR-4/FR-11/FR-23, R002/R011/R013).
///
/// It `switch`es over the [CaptureState] union watched from
/// [captureControllerProvider] with no default arm, so the analyzer enforces
/// exhaustiveness (MEM024). The live back preview is rendered through the
/// opaque [CameraSession.buildPreview] seam (D009/MEM020/D011), so
/// `package:camera` never reaches this widget — under the fake platform the
/// seam resolves to a deterministic placeholder for VM widget tests.
///
/// Per D011 (single-active-controller) only the back camera owns a live
/// preview session; the front slot is a static iconographic decoration. The
/// screen — not the controller — owns the preview session, opening it in
/// `initState` and releasing it in `dispose`.
class CaptureScreen extends ConsumerStatefulWidget {
  /// Creates the capture screen.
  const CaptureScreen({super.key});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  /// The opened back-camera session whose [CameraSession.buildPreview] feeds
  /// the live preview slot, or `null` until `initState`'s open completes (or
  /// if it fails — the slot then stays on its placeholder).
  CameraSession? _backSession;

  @override
  void initState() {
    super.initState();
    unawaited(_openBackPreview());
  }

  Future<void> _openBackPreview() async {
    // Best-effort: acquire the back session purely to render its preview. If it
    // throws (e.g. permission denied), the preview slot keeps its placeholder;
    // the actual capture path surfaces failures via the controller's
    // CaptureMissed state, not here.
    try {
      final session =
          await ref.read(cameraPlatformProvider).open(CameraLens.back);
      if (!mounted) {
        await session.dispose();
        return;
      }
      setState(() => _backSession = session);
    } on CameraPermissionDenied {
      // Leave the placeholder in place.
    } on CameraPermissionPermanentlyDenied {
      // Leave the placeholder in place.
    }
  }

  @override
  void dispose() {
    // The screen owns the preview session, so it releases it here.
    unawaited(_backSession?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(captureControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.captureScreenTitle)),
      body: switch (state) {
        CaptureIdle() => _IdleLayout(
            l10n: l10n,
            backPreview: _backSession?.buildPreview(),
          ),
        CaptureCapturing() => _PreviewLayout(
            l10n: l10n,
            backPreview: _backSession?.buildPreview(),
            capturing: true,
          ),
        CaptureCaptured(:final record) => _ResultLayout(
            l10n: l10n,
            record: record,
          ),
        // S03's rich failure path: a localized, neutrally-styled message.
        CaptureMissed(:final reason) => Center(
            child: CaptureMissedMessage(reason: reason),
          ),
        // The write is in flight: a calm centered spinner, no shutter.
        CapturePersisting() => const Center(
            child: CircularProgressIndicator(),
          ),
        // Durably saved. The persisted entry carries only relative SAF paths
        // (not openable as dart:io Files), and the captured frames are not
        // retained on this state, so we render a calm saved-confirmation
        // rather than re-show the frames. The FAB stays hidden (write done).
        CapturePersisted() => const _SavedConfirmation(),
        // First persist with no folder picked: a guided prompt (never a
        // crash) whose button drives pickTree() → writeTreeUri() →
        // persistRecord(pendingRecord) to retry the write (slice demo, R010).
        CaptureNeedsFolderPick(:final pendingRecord) => _FolderPickPrompt(
            l10n: l10n,
            pendingRecord: pendingRecord,
          ),
        // The picked folder is gone (removed card / revoked grant): a neutral,
        // recoverable "reconnect" message with a retry affordance (R010 — the
        // missed token, never alarm red).
        CaptureFolderUnreachable(:final pendingRecord) =>
          _NeutralStorageMessage(
            message: l10n.captureStorageUnreachable,
            pendingRecord: pendingRecord,
          ),
        // A write / geo-strip failure: neutral message keyed off the typed
        // kind, again with a retry affordance (R010).
        CapturePersistFailed(:final kind, :final pendingRecord) =>
          _NeutralStorageMessage(
            message: switch (kind) {
              StorageFailureKind.writeFailed => l10n.captureStorageWriteFailed,
              StorageFailureKind.geoStripFailed => l10n.captureGeoStripFailed,
            },
            pendingRecord: pendingRecord,
          ),
      },
      floatingActionButton: switch (state) {
        // The shutter is offered while idle or mid-capture (mid-capture taps
        // are harmless — the in-flight sequence simply restarts).
        CaptureIdle() || CaptureCapturing() => FloatingActionButton.extended(
            onPressed: () => unawaited(
              ref
                  .read(captureControllerProvider.notifier)
                  .captureSequential(),
            ),
            label: Text(l10n.captureSpontan),
          ),
        // Terminal result/saved states, plus the neutral recoverable failure
        // states (which also carry an in-body retry), get a "take another"
        // affordance that resets to idle — without it these states have no path
        // back and the screen is stuck on the confirmation with no shutter.
        CaptureCaptured() ||
        CapturePersisted() ||
        CaptureMissed() ||
        CaptureNeedsFolderPick() ||
        CaptureFolderUnreachable() ||
        CapturePersistFailed() =>
          FloatingActionButton.extended(
            onPressed: () =>
                ref.read(captureControllerProvider.notifier).reset(),
            label: Text(l10n.captureTakeAnother),
          ),
        // The write is in flight: no affordance until it resolves.
        CapturePersisting() => null,
      },
    );
  }
}

/// The idle screen: the dual preview row above the off-by-default geo toggle.
///
/// The toggle lives only on the idle layout (it is meaningless mid-capture or
/// mid-persist) and defaults visually to OFF until the stored preference
/// resolves, matching the store's off-by-default contract (R009/FR-36/FR-37).
class _IdleLayout extends StatelessWidget {
  const _IdleLayout({required this.l10n, required this.backPreview});

  final AppLocalizations l10n;
  final Widget? backPreview;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _PreviewLayout(l10n: l10n, backPreview: backPreview),
        ),
        _GeoToggle(l10n: l10n),
      ],
    );
  }
}

/// The off-by-default "save location in photos" toggle (R009/FR-36/FR-37).
///
/// Reads the current preference through [geoTagPreferenceStoreProvider] as a
/// one-shot future and renders a [SwitchListTile]. The switch shows OFF until
/// the stored value resolves (and OFF whenever the read errors or is still
/// pending), so a fresh install never visually implies geo is on. Flipping it
/// writes the new value back through the store; the controller re-reads the
/// store on the next persist, so no local mutable state is needed here.
class _GeoToggle extends ConsumerWidget {
  const _GeoToggle({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(geoTagPreferenceStoreProvider);
    return FutureBuilder<bool>(
      future: store.readGeoEnabled(),
      builder: (context, snapshot) {
        final enabled = snapshot.data ?? false;
        return SwitchListTile(
          title: Text(l10n.captureGeoToggleLabel),
          value: enabled,
          onChanged: (value) => unawaited(
            store.writeGeoEnabled(enabled: value),
          ),
        );
      },
    );
  }
}

/// The guided first-persist folder pick (slice demo, R010): a calm prompt and
/// a button that opens the SAF picker, persists the granted tree, and retries
/// the held [pendingRecord] — never a crash.
///
/// On a non-null pick the granted URI is written through
/// [pickedTreeStoreProvider] so a cold relaunch never re-prompts (D016), then
/// the same [CaptureRecord] is re-persisted via the controller's
/// [CaptureController.persistRecord] without re-running the camera. A cancelled
/// pick (null) leaves the prompt in place.
class _FolderPickPrompt extends ConsumerWidget {
  const _FolderPickPrompt({required this.l10n, required this.pendingRecord});

  final AppLocalizations l10n;
  final CaptureRecord pendingRecord;

  Future<void> _pickAndRetry(WidgetRef ref) async {
    final uri = await ref.read(safFolderPickerProvider).pickTree();
    if (uri == null) {
      // User cancelled; keep the prompt so they can try again.
      return;
    }
    await ref.read(pickedTreeStoreProvider).writeTreeUri(uri);
    await ref
        .read(captureControllerProvider.notifier)
        .persistRecord(pendingRecord);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.captureFolderPickPrompt,
            textAlign: TextAlign.center,
            style: TextStyle(color: zack.missed),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => unawaited(_pickAndRetry(ref)),
            child: Text(l10n.captureFolderPickButton),
          ),
        ],
      ),
    );
  }
}

/// A neutral, recoverable storage-failure surface (R010): a calm [message] in
/// the [ZackColors.missed] token — never the alarm-red `ColorScheme.error` —
/// with a retry button that re-persists the held [pendingRecord].
///
/// Used for the folder-unreachable and write/geo-strip-failed states, which all
/// share the same calm "here is what happened, try again" shape; only the copy
/// differs. Retry re-runs [CaptureController.persistRecord] with the same
/// record so the camera is never re-run.
class _NeutralStorageMessage extends ConsumerWidget {
  const _NeutralStorageMessage({
    required this.message,
    required this.pendingRecord,
  });

  final String message;
  final CaptureRecord pendingRecord;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, color: zack.missed),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: zack.missed),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => unawaited(
              ref
                  .read(captureControllerProvider.notifier)
                  .persistRecord(pendingRecord),
            ),
            child: Text(l10n.captureFolderPickButton),
          ),
        ],
      ),
    );
  }
}

/// A calm icon-only confirmation that the entry was durably saved.
///
/// The persisted entry carries only relative SAF paths (not openable as
/// `dart:io` Files) and the captured frames are not retained on the state, so
/// rather than re-show the frames we render a neutral check glyph in the
/// [ZackColors.missed] token. Kept string-free to avoid a redundant l10n key;
/// the labelled side-by-side result view is owned by [_ResultLayout].
class _SavedConfirmation extends StatelessWidget {
  const _SavedConfirmation();

  @override
  Widget build(BuildContext context) {
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Center(
      child: Icon(Icons.check_circle_outline, color: zack.missed, size: 48),
    );
  }
}

/// The idle/capturing dual front|back preview: a [Row] of two equal slots.
///
/// The back slot renders the live [backPreview] widget when available (else a
/// placeholder); the front slot is always a static iconographic decoration
/// (D011). Each slot carries its a11y [Semantics] label. When [capturing] is
/// true a small progress indicator overlays the row.
class _PreviewLayout extends StatelessWidget {
  const _PreviewLayout({
    required this.l10n,
    required this.backPreview,
    this.capturing = false,
  });

  final AppLocalizations l10n;
  final Widget? backPreview;
  final bool capturing;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      children: [
        Expanded(
          child: Semantics(
            label: l10n.capturePreviewBackLabel,
            child: backPreview ?? const _PreviewPlaceholder(),
          ),
        ),
        Expanded(
          child: Semantics(
            label: l10n.capturePreviewFrontLabel,
            // Front is decoration only (single-active-controller, D011).
            child: const _PreviewPlaceholder(),
          ),
        ),
      ],
    );

    if (!capturing) {
      return row;
    }
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(child: row),
        const CircularProgressIndicator(),
      ],
    );
  }
}

/// A static, hardware-free preview slot stand-in: a centered camera icon on a
/// neutral surface. Used for the front slot always, and the back slot until its
/// live session opens.
class _PreviewPlaceholder extends StatelessWidget {
  const _PreviewPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.photo_camera_outlined)),
    );
  }
}

/// The captured result: the two frames side by side, raw and unfiltered.
///
/// Renders `record.frames[0]` (back) and `record.frames[1]` (front) as plain
/// [Image.file] widgets with no `ColorFilter`/`ImageFilter` wrapping (FR-11),
/// each behind its result a11y [Semantics] label.
class _ResultLayout extends StatelessWidget {
  const _ResultLayout({required this.l10n, required this.record});

  final AppLocalizations l10n;
  final CaptureRecord record;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: l10n.captureResultBackLabel,
            child: Image.file(File(record.frames[0].filePath)),
          ),
        ),
        Expanded(
          child: Semantics(
            label: l10n.captureResultFrontLabel,
            child: Image.file(File(record.frames[1].filePath)),
          ),
        ),
      ],
    );
  }
}
