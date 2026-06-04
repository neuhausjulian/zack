// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/features/capture/data/camera_platform.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/capture/domain/capture_record.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_missed_message.dart';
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
        // S03 persist phases. The union is now exhaustive over these so the
        // tree compiles; the persisting phase reuses the in-capture overlay.
        // The dedicated persisted-success and folder-pick / unreachable /
        // persist-failed treatment (R010) is wired by T03/T04 — these interim
        // arms reuse the neutral preview layout to keep the screen
        // analyzer-clean without pre-empting that work.
        CapturePersisting() => _PreviewLayout(
            l10n: l10n,
            backPreview: _backSession?.buildPreview(),
            capturing: true,
          ),
        CapturePersisted() ||
        CaptureNeedsFolderPick() ||
        CaptureFolderUnreachable() ||
        CapturePersistFailed() =>
          _PreviewLayout(
            l10n: l10n,
            backPreview: _backSession?.buildPreview(),
          ),
      },
      floatingActionButton: switch (state) {
        // The shutter is offered while idle or mid-capture (mid-capture taps
        // are harmless — the in-flight sequence simply restarts). Hidden once a
        // result is shown or while a persist phase is in flight (T03/T04 add the
        // pick/retry affordances for the recoverable failure states).
        CaptureIdle() || CaptureCapturing() => FloatingActionButton.extended(
            onPressed: () => unawaited(
              ref
                  .read(captureControllerProvider.notifier)
                  .captureSequential(),
            ),
            label: Text(l10n.captureSpontan),
          ),
        CaptureCaptured() ||
        CaptureMissed() ||
        CapturePersisting() ||
        CapturePersisted() ||
        CaptureNeedsFolderPick() ||
        CaptureFolderUnreachable() ||
        CapturePersistFailed() =>
          null,
      },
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
