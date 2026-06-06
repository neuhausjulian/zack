// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_primitives.dart';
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

/// The user-facing `/capture` screen: an INTERACTIVE two-step dual-camera
/// shutter (M005 UAT round 3) over a single full-bleed live preview.
///
/// The flow:
///   1. idle — the live BACK preview fills the screen with a centered circular
///      shutter; tapping it captures the back frame (`captureFirst`).
///   2. awaitingSecond — the back frame minimizes to a PiP corner (like the
///      calendar's flip-card inset) while the live FRONT preview fills the
///      screen; tapping the shutter captures the front frame (`captureSecond`),
///      which assembles the back+front pair and persists it.
///   3. reviewing — the finished pair is shown with three actions: keep (the
///      default — the pair is already saved), delete (remove from disk), and
///      retake (delete + restart). keep/delete/retake drive the controller's
///      matching review action.
///
/// Failure surfaces are unchanged from prior rounds: a denied capture shows a
/// neutral `CaptureMissed` message; the reactive no-folder / unreachable /
/// write-failed states keep their neutral recoverable surfaces (R010), each
/// with a retry that re-persists the held record without re-running the camera.
///
/// Per D011 (single-active-controller) only ONE live preview session is open at
/// a time: the screen owns it, opening the BACK session while idle and swapping
/// to a FRONT session when the flow enters awaitingSecond, releasing it once
/// the flow leaves the live-preview phases. The preview is rendered through the
/// opaque [CameraSession.buildPreview] seam (D009/MEM020), so `package:camera`
/// never reaches this widget.
///
/// A leading close (X) returns to the calendar home.
class CaptureScreen extends ConsumerStatefulWidget {
  /// Creates the capture screen.
  const CaptureScreen({super.key});

  @override
  ConsumerState<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends ConsumerState<CaptureScreen> {
  /// The single live preview session (the lens depends on the flow phase): the
  /// BACK camera while idle, the FRONT camera while awaiting the second frame.
  /// Null until the first open completes, or if an open is denied (the slot
  /// then shows its neutral placeholder).
  CameraSession? _previewSession;

  /// The lens [_previewSession] is currently open on, so a state transition can
  /// tell whether the live preview already matches the phase or must be
  /// swapped.
  CameraLens? _previewLens;

  @override
  void initState() {
    super.initState();
    // Idle leads with the back preview.
    unawaited(_openPreview(CameraLens.back));
  }

  /// Opens a live preview session for [lens], disposing any prior session first
  /// so only one camera is ever live (D011). Best-effort: a denied open leaves
  /// the slot on its neutral placeholder -- the capture path surfaces denials
  /// via the controller's CaptureMissed state, not here.
  Future<void> _openPreview(CameraLens lens) async {
    if (_previewLens == lens && _previewSession != null) {
      return;
    }
    final prior = _previewSession;
    _previewSession = null;
    _previewLens = null;
    unawaited(prior?.dispose());
    try {
      final session = await ref.read(cameraPlatformProvider).open(lens);
      if (!mounted) {
        await session.dispose();
        return;
      }
      setState(() {
        _previewSession = session;
        _previewLens = lens;
      });
    } on CameraPermissionDenied {
      // Leave the placeholder in place.
    } on CameraPermissionPermanentlyDenied {
      // Leave the placeholder in place.
    }
  }

  /// Releases the live preview session (when the flow leaves the live phases).
  void _closePreview() {
    final prior = _previewSession;
    if (prior == null) {
      return;
    }
    _previewSession = null;
    _previewLens = null;
    unawaited(prior.dispose());
  }

  @override
  void dispose() {
    unawaited(_previewSession?.dispose());
    super.dispose();
  }

  /// Reconciles the live preview session with the controller [state]: a back
  /// preview while idle, a front preview while awaiting the second frame, and
  /// no live preview during capture/persist/review/failure phases.
  void _syncPreview(CaptureState state) {
    switch (state) {
      case CaptureIdle():
        unawaited(_openPreview(CameraLens.back));
      case CaptureAwaitingSecond():
        unawaited(_openPreview(CameraLens.front));
      // During an in-flight snap/persist, the review, or any failure surface,
      // no live preview is shown — release it so no camera stays live.
      case CaptureCapturing():
      case CapturePersisting():
      case CaptureReviewing():
      case CaptureCaptured():
      case CapturePersisted():
      case CaptureMissed():
      case CaptureNeedsFolderPick():
      case CaptureFolderUnreachable():
      case CapturePersistFailed():
        _closePreview();
    }
  }

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // React to phase transitions to swap/release the live preview session.
    ref.listen(captureControllerProvider, (_, next) => _syncPreview(next));
    final state = ref.watch(captureControllerProvider);
    final notifier = ref.read(captureControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.captureCloseLabel,
          onPressed: () => _back(context),
        ),
        title: Text(l10n.captureScreenTitle),
      ),
      body: switch (state) {
        // Idle: the live back preview behind the round shutter.
        CaptureIdle() => _ShutterLayout(
            l10n: l10n,
            preview: _previewSession?.buildPreview(),
            onShutter: () => unawaited(notifier.captureFirst()),
          ),
        // Awaiting the second frame: live FRONT preview, the captured back
        // frame minimized to a PiP corner, round shutter to capture the front.
        CaptureAwaitingSecond(:final firstFrame) => _ShutterLayout(
            l10n: l10n,
            preview: _previewSession?.buildPreview(),
            pipFramePath: firstFrame.filePath,
            onShutter: () => unawaited(notifier.captureSecond()),
          ),
        // A snap is in flight: the live preview behind a spinner (no shutter).
        CaptureCapturing() => _ShutterLayout(
            l10n: l10n,
            preview: _previewSession?.buildPreview(),
            busy: true,
          ),
        // The write is in flight: a calm centered spinner.
        CapturePersisting() => const Center(
            child: CircularProgressIndicator(),
          ),
        // The finished pair under review: both frames + keep / delete / retake.
        CaptureReviewing(:final record) => _ReviewLayout(
            l10n: l10n,
            record: record,
            onKeep: notifier.keepReviewed,
            onDelete: () => unawaited(notifier.deleteReviewed()),
            onRetake: () => unawaited(notifier.retakeReviewed()),
          ),
        // Unreachable terminal states under the two-step flow (capture also
        // routes to review), kept neutral: fall back to a calm result view.
        CaptureCaptured(:final record) => _ReviewLayout(
            l10n: l10n,
            record: record,
            onKeep: notifier.reset,
            onDelete: notifier.reset,
            onRetake: notifier.reset,
          ),
        CapturePersisted() => const _SavedConfirmation(),
        // S03's rich failure path: a localized, neutrally-styled message.
        CaptureMissed(:final reason) => Center(
            child: CaptureMissedMessage(reason: reason),
          ),
        // First persist with no folder picked: a guided prompt (never a crash)
        // whose button drives pickTree -> writeTreeUri -> persistRecord retry.
        CaptureNeedsFolderPick(:final pendingRecord) => _FolderPickPrompt(
            l10n: l10n,
            pendingRecord: pendingRecord,
          ),
        // The picked folder is gone: a neutral, recoverable reconnect message.
        CaptureFolderUnreachable(:final pendingRecord) =>
          _NeutralStorageMessage(
            message: l10n.captureStorageUnreachable,
            pendingRecord: pendingRecord,
          ),
        // A write / geo-strip failure: neutral message keyed off the typed kind.
        CapturePersistFailed(:final kind, :final pendingRecord) =>
          _NeutralStorageMessage(
            message: switch (kind) {
              StorageFailureKind.writeFailed => l10n.captureStorageWriteFailed,
              StorageFailureKind.geoStripFailed => l10n.captureGeoStripFailed,
            },
            pendingRecord: pendingRecord,
          ),
      },
      // A neutral terminal surface (a missed capture, or the legacy
      // captured/persisted states) is not a dead end: a "take another" FAB
      // resets to idle so the user can start a fresh capture. The interactive
      // phases (idle / awaiting / review) carry their own affordances and the
      // recoverable failure states carry an in-body retry, so no FAB there.
      floatingActionButton: switch (state) {
        CaptureMissed() || CaptureCaptured() || CapturePersisted() =>
          FloatingActionButton.extended(
            onPressed: notifier.reset,
            label: Text(l10n.captureTakeAnother),
          ),
        CaptureIdle() ||
        CaptureAwaitingSecond() ||
        CaptureCapturing() ||
        CapturePersisting() ||
        CaptureReviewing() ||
        CaptureNeedsFolderPick() ||
        CaptureFolderUnreachable() ||
        CapturePersistFailed() =>
          null,
      },
    );
  }
}

/// The live-preview + round-shutter layout shared by the idle and
/// awaiting-second phases.
///
/// The live [preview] fills the screen (or a neutral placeholder until the
/// session opens). When [pipFramePath] is non-null (the awaiting-second phase)
/// the already-captured back frame is shown minimized in the bottom-right PiP
/// corner, mirroring the diary flip-card's inset. A centered circular shutter
/// runs [onShutter] (hidden when [busy], i.e. a snap is in flight, with a
/// spinner overlay instead).
class _ShutterLayout extends StatelessWidget {
  const _ShutterLayout({
    required this.l10n,
    required this.preview,
    this.pipFramePath,
    this.onShutter,
    this.busy = false,
  });

  final AppLocalizations l10n;
  final Widget? preview;
  final String? pipFramePath;
  final VoidCallback? onShutter;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final pipPath = pipFramePath;
    return Stack(
      children: [
        // Full-bleed live preview (or neutral placeholder until it opens).
        Positioned.fill(
          child: Semantics(
            label: l10n.capturePreviewBackLabel,
            child: preview ?? const _PreviewPlaceholder(),
          ),
        ),
        // The captured back frame, minimized to the PiP corner while the front
        // preview is live (the awaiting-second phase).
        if (pipPath != null)
          Positioned(
            right: AppPrimitives.space3,
            bottom: AppPrimitives.space6,
            width: 96,
            height: 96,
            child: Semantics(
              label: l10n.captureFirstFramePipLabel,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppPrimitives.radiusM),
                child: Image.file(File(pipPath), fit: BoxFit.cover),
              ),
            ),
          ),
        // The round shutter, centered near the bottom. Hidden while a snap is
        // in flight (a spinner shows instead).
        if (busy)
          const Positioned.fill(
            child: Center(child: CircularProgressIndicator()),
          )
        else
          Positioned(
            left: 0,
            right: 0,
            bottom: AppPrimitives.space6,
            child: Center(
              child: _RoundShutter(
                label: l10n.captureShutterLabel,
                onPressed: onShutter,
              ),
            ),
          ),
      ],
    );
  }
}

/// The centered circular camera-icon shutter (M005 UAT). A large filled circle
/// with a camera glyph; [onPressed] runs the matching capture step.
class _RoundShutter extends StatelessWidget {
  const _RoundShutter({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: scheme.primary,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 72,
            height: 72,
            child: Icon(
              Icons.photo_camera,
              color: scheme.onPrimary,
              size: 32,
            ),
          ),
        ),
      ),
    );
  }
}

/// The finished-pair review (M005 UAT round 3): the two captured frames side by
/// side, raw and unfiltered (FR-11), above three actions — keep (default),
/// delete, retake.
class _ReviewLayout extends StatelessWidget {
  const _ReviewLayout({
    required this.l10n,
    required this.record,
    required this.onKeep,
    required this.onDelete,
    required this.onRetake,
  });

  final AppLocalizations l10n;
  final CaptureRecord record;
  final VoidCallback onKeep;
  final VoidCallback onDelete;
  final VoidCallback onRetake;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Row(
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
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppPrimitives.space4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Delete and retake are secondary (outlined); keep is the primary
              // default action.
              OutlinedButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.captureReviewDeleteLabel),
              ),
              OutlinedButton.icon(
                onPressed: onRetake,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.captureReviewRetakeLabel),
              ),
              ElevatedButton.icon(
                onPressed: onKeep,
                icon: const Icon(Icons.check),
                label: Text(l10n.captureReviewKeepLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The guided first-persist folder pick (R010): a calm prompt and a button that
/// opens the SAF picker, persists the granted tree, and retries the held
/// [pendingRecord] — never a crash.
class _FolderPickPrompt extends ConsumerWidget {
  const _FolderPickPrompt({required this.l10n, required this.pendingRecord});

  final AppLocalizations l10n;
  final CaptureRecord pendingRecord;

  Future<void> _pickAndRetry(WidgetRef ref) async {
    final uri = await ref.read(safFolderPickerProvider).pickTree();
    if (uri == null) {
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
/// the [ZackColors.missed] token with a retry button that re-persists the held
/// [pendingRecord] (the camera is never re-run).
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

/// A calm icon-only confirmation that an entry was durably saved (the legacy
/// persisted terminal; unreachable in the two-step flow but kept for the
/// exhaustive switch).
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

/// A static, hardware-free preview slot stand-in: a centered camera icon on a
/// neutral surface. Shown until the live session opens (or if its open denied).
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
