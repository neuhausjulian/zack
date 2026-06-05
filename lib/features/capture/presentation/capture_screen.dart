// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/storage_failure_kind.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_missed_message.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The user-facing `/capture` screen: a single full-bleed live camera preview,
/// a centered circular shutter that runs S01's `captureSequential()`, and an
/// unfiltered result view (FR-4/FR-11/FR-23, R002/R011/R013).
///
/// It `switch`es over the [CaptureState] union watched from
/// [captureControllerProvider] with no default arm, so the analyzer enforces
/// exhaustiveness (MEM024). The live preview is rendered through the opaque
/// [CameraSession.buildPreview] seam (D009/MEM020/D011), so `package:camera`
/// never reaches this widget — under the fake platform the seam resolves to a
/// deterministic placeholder for VM widget tests.
///
/// Per D011 (single-active-controller) only the back camera owns a live
/// preview session, which now fills the whole preview region (the former
/// side-by-side back|front split is gone — a single live viewfinder per the
/// M005 UAT). The dual-frame capture itself is unchanged: `captureSequential()`
/// still records back THEN front into the two-frame [CaptureRecord]; only the
/// live preview is single-camera. The screen — not the controller — owns the
/// preview session, opening it in `initState` and releasing it in `dispose`.
///
/// The geo-tag preference and the proactive storage-folder pick used to live
/// here; both moved to onboarding (the project's settings surface). The screen
/// keeps only the *reactive* no-folder fallback
/// ([CaptureState.needsFolderPick]) so a capture fired before any folder was
/// picked still recovers without data loss, and a leading close (X) returns to
/// the calendar home.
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.captureCloseLabel,
          // A leading X returns to the calendar home. Pop when poppable (the
          // screen was pushed), else go home — works whether capture was pushed
          // from the calendar or reached directly.
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(l10n.captureScreenTitle),
      ),
      body: switch (state) {
        CaptureIdle() => _PreviewLayout(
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
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: switch (state) {
        // The shutter is offered while idle or mid-capture (mid-capture taps
        // are harmless — the in-flight sequence simply restarts). A centered
        // round camera-icon button, the single capture affordance now that the
        // calendar's camera button is the entry point (M005 UAT).
        CaptureIdle() || CaptureCapturing() => FloatingActionButton.large(
            tooltip: l10n.captureShutterLabel,
            onPressed: () => unawaited(
              ref
                  .read(captureControllerProvider.notifier)
                  .captureSequential(),
            ),
            child: const Icon(Icons.photo_camera),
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

/// The idle/capturing single live viewfinder: one full-bleed back-camera
/// preview filling the body.
///
/// Renders the live [backPreview] widget when the session has opened (else a
/// neutral placeholder), behind its a11y [Semantics] label. The former
/// side-by-side back|front split is gone — a single live camera per the M005
/// UAT — but the capture pipeline is unchanged: `captureSequential()` still
/// records both lenses. When [capturing] is true a progress indicator overlays
/// the viewfinder.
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
    final preview = Positioned.fill(
      child: Semantics(
        label: l10n.capturePreviewBackLabel,
        child: backPreview ?? const _PreviewPlaceholder(),
      ),
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        preview,
        if (capturing) const CircularProgressIndicator(),
      ],
    );
  }
}

/// A static, hardware-free viewfinder stand-in: a centered camera icon on a
/// neutral surface. Used until the live session opens.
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
