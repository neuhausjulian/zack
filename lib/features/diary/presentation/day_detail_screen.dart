// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:zack/core/theme/app_primitives.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/camera_lens.dart';
import 'package:zack/features/diary/presentation/day_detail_controller.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The day-detail screen (`/day/:dayFolder`): a routed view of one calendar
/// day, reached by tapping a populated cell on the calendar (S04).
///
/// Watches [dayDetailProvider] for [dayFolder] and renders one of two bodies:
///   * a has-photo day shows the picture-in-picture flip-card — the large frame
///     fills the body with the other lens's frame as a small tappable inset.
///     Tapping the large frame toggles the inset; tapping the inset swaps which
///     lens is large. A lens whose bytes are null renders a neutral
///     missing-frame placeholder ([_FramePlaceholder]) rather than an image.
///   * any non-has-photo day (no-photo / unanswered / unknown) shows a neutral
///     `dayDetailNoPhotoLabel` panel — never a failure surface (R010).
///
/// Both bodies carry the note editor: a [TextField] seeded from the day's note
/// that writes back through [EntryReader.writeNoteForDay] via the same seam the
/// calendar reads from. A forced write failure surfaces a neutral save-failed
/// banner in the [ZackColors.missed] tone (never alarm red, mirroring the
/// capture screen's neutral storage messages, R010).
///
/// Horizontal swipe advances/retreats to the adjacent populated day: on a drag
/// the screen computes the neighbour from the seam's [EntryReader.listDays]
/// ordering and `go()`s to its `/day/<folder>` route (route-driven, not a
/// PageView) — the roadmap only requires "swipe advances day" be provable.
///
/// Plugin-free: it reads/writes only through [entryReaderProvider], so the
/// seam-discipline guard keeps holding for `lib/features/diary/presentation/`.
class DayDetailScreen extends ConsumerStatefulWidget {
  /// Creates the detail screen for the YYYY-MM-DD [dayFolder].
  const DayDetailScreen({required this.dayFolder, super.key});

  /// The YYYY-MM-DD day-folder name this screen renders.
  final String dayFolder;

  @override
  ConsumerState<DayDetailScreen> createState() => _DayDetailScreenState();
}

/// The local save lifecycle of the note editor, surfaced as inspectable widget
/// state: a neutral [saved] confirmation or a neutral [failed] banner, never an
/// alarm surface.
enum _SaveState {
  /// No save in flight and none has completed since the last edit.
  idle,

  /// A [EntryReader.writeNoteForDay] is in flight.
  saving,

  /// The last save succeeded (neutral confirmation shown).
  saved,

  /// The last save threw (neutral save-failed banner shown, R010).
  failed,
}

class _DayDetailScreenState extends ConsumerState<DayDetailScreen> {
  /// Which lens is currently shown large in the flip-card. Defaults to back —
  /// the first frame of a capture (S01 ordering) — so a fresh open leads with
  /// the rear-camera frame.
  CameraLens _largeLens = CameraLens.back;

  /// Whether the picture-in-picture inset is visible. Tapping the large frame
  /// toggles this so the user can momentarily clear the inset to see the large
  /// frame unobstructed.
  bool _insetVisible = true;

  /// Seeds the note editor from the resolved day's note. Created lazily once
  /// the detail view first resolves so the field shows the stored note.
  final TextEditingController _noteController = TextEditingController();

  /// Guards [_noteController] seeding so a re-resolve (e.g. after invalidate)
  /// does not clobber in-progress edits.
  bool _noteSeeded = false;

  _SaveState _saveState = _SaveState.idle;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  /// Seeds the note field exactly once from the first resolved [view].
  void _seedNote(DayDetailView view) {
    if (_noteSeeded) {
      return;
    }
    _noteSeeded = true;
    _noteController.text = view.note ?? '';
  }

  /// Saves the current note text back through the write seam, driving
  /// [_saveState] through saving -> saved/failed. On success the detail
  /// provider is invalidated so a re-read observes the written note.
  Future<void> _saveNote() async {
    setState(() => _saveState = _SaveState.saving);
    try {
      await ref
          .read(entryReaderProvider)
          .writeNoteForDay(widget.dayFolder, _noteController.text);
      if (!mounted) {
        return;
      }
      setState(() => _saveState = _SaveState.saved);
      // Re-read so the persisted note is the new seed if the screen reloads.
      ref.invalidate(dayDetailProvider(widget.dayFolder));
    } on Object {
      // Any write failure surfaces the neutral save-failed banner rather than
      // propagating — the read-side mirror of the capture screen's neutral
      // storage messages (R010, never alarm red).
      if (!mounted) {
        return;
      }
      setState(() => _saveState = _SaveState.failed);
    }
  }

  /// Navigates to the day adjacent to the current day in the seam's
  /// chronological [EntryReader.listDays] ordering: [forward] true steps to the
  /// next (later) day, false to the previous (earlier) day. A no-op at the ends
  /// of the list or when the current day is not listed.
  Future<void> _navigateAdjacent({required bool forward}) async {
    final days = await ref.read(entryReaderProvider).listDays();
    final index = days.indexOf(widget.dayFolder);
    if (index < 0) {
      return;
    }
    final target = forward ? index + 1 : index - 1;
    if (target < 0 || target >= days.length) {
      return;
    }
    if (!mounted) {
      return;
    }
    context.go('/day/${days[target]}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(dayDetailProvider(widget.dayFolder));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.dayDetailCloseLabel,
          onPressed: () {
            // Pop when poppable (came via push), else go home — keeps the X
            // working whether the screen was pushed or deep-linked.
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Text(_dateHeader(widget.dayFolder)),
      ),
      body: detail.when(
        // Neutral centered progress while the day resolves — no alarm surface.
        loading: () => const Center(child: CircularProgressIndicator()),
        // An unexpected read error still renders neutrally, not as an alarm:
        // fall through to the no-photo panel so the note editor stays usable.
        error: (_, _) => _body(context, l10n, view: null),
        data: (view) {
          _seedNote(view);
          return _body(context, l10n, view: view);
        },
      ),
    );
  }

  /// The scrollable detail body: the photo region (flip-card or neutral
  /// no-photo panel) above the always-present note editor. [view] is null only
  /// on the unexpected error path, which renders as the neutral no-photo panel.
  Widget _body(
    BuildContext context,
    AppLocalizations l10n, {
    required DayDetailView? view,
  }) {
    final hasPhoto =
        view != null && view.entry.state == DayState.hasPhoto;

    final photoRegion = hasPhoto
        ? _FlipCard(
            largeLens: _largeLens,
            insetVisible: _insetVisible,
            backBytes: view.backBytes,
            frontBytes: view.frontBytes,
            onTapLarge: () =>
                setState(() => _insetVisible = !_insetVisible),
            onTapInset: () => setState(
              () => _largeLens = _largeLens == CameraLens.back
                  ? CameraLens.front
                  : CameraLens.back,
            ),
          )
        : _NoPhotoPanel(label: l10n.dayDetailNoPhotoLabel);

    return GestureDetector(
      // Route-driven day stepping: a horizontal fling navigates to the adjacent
      // listed day (drag right -> previous, drag left -> next). Sufficient to
      // prove "swipe advances day" without a PageView.
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v > 0) {
          unawaited(_navigateAdjacent(forward: false));
        } else if (v < 0) {
          unawaited(_navigateAdjacent(forward: true));
        }
      },
      child: ListView(
        padding: const EdgeInsets.all(AppPrimitives.space4),
        children: [
          SizedBox(height: 360, child: photoRegion),
          const SizedBox(height: AppPrimitives.space5),
          _NoteEditor(
            controller: _noteController,
            saveState: _saveState,
            onSave: () => unawaited(_saveNote()),
          ),
        ],
      ),
    );
  }

  /// A date header from the YYYY-MM-DD [dayFolder]: returns the folder verbatim
  /// (already the wall-clock date) so the header stays correct without
  /// re-parsing — the test asserts the folder string is present.
  String _dateHeader(String dayFolder) => dayFolder;
}

/// The picture-in-picture flip-card: a large frame filling the region with the
/// other lens's frame as a small tappable inset.
///
/// The large frame is [largeLens]'s bytes; the inset shows the opposite lens.
/// A lens whose bytes are null renders a neutral [_FramePlaceholder] instead of
/// the image, so a missing/unreadable frame is a calm placeholder, never a
/// crash or an alarm. Tapping the large frame calls [onTapLarge] (toggles the
/// inset); tapping the inset calls [onTapInset] (swaps which lens is large).
class _FlipCard extends StatelessWidget {
  const _FlipCard({
    required this.largeLens,
    required this.insetVisible,
    required this.backBytes,
    required this.frontBytes,
    required this.onTapLarge,
    required this.onTapInset,
  });

  final CameraLens largeLens;
  final bool insetVisible;
  final Uint8List? backBytes;
  final Uint8List? frontBytes;
  final VoidCallback onTapLarge;
  final VoidCallback onTapInset;

  Uint8List? _bytesFor(CameraLens lens) =>
      lens == CameraLens.back ? backBytes : frontBytes;

  @override
  Widget build(BuildContext context) {
    final largeBytes = _bytesFor(largeLens);
    final insetLens =
        largeLens == CameraLens.back ? CameraLens.front : CameraLens.back;
    final insetBytes = _bytesFor(insetLens);

    return LayoutBuilder(
      builder: (context, constraints) {
        final insetWidth = constraints.maxWidth / 3;
        final insetHeight = constraints.maxHeight / 3;
        return Stack(
          children: [
            // Large frame fills the region; a tap toggles the inset.
            Positioned.fill(
              child: GestureDetector(
                onTap: onTapLarge,
                child: _Frame(bytes: largeBytes, radius: AppPrimitives.radiusM),
              ),
            ),
            // PiP inset (~1/3 size) for the other lens; a tap swaps lenses.
            if (insetVisible)
              Positioned(
                right: AppPrimitives.space3,
                bottom: AppPrimitives.space3,
                width: insetWidth,
                height: insetHeight,
                child: GestureDetector(
                  onTap: onTapInset,
                  child: Semantics(
                    label: AppLocalizations.of(context).dayDetailFlipLabel,
                    button: true,
                    // Keep the placeholder's own missing-frame Semantics a
                    // distinct child node rather than merging it into this
                    // button's label, so each label is independently findable.
                    explicitChildNodes: true,
                    child: _Frame(
                      bytes: insetBytes,
                      radius: AppPrimitives.radiusM,
                      overlay: const Icon(Icons.flip, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// One frame slot: [Image.memory] of [bytes] clipped to [radius], or a neutral
/// [_FramePlaceholder] when [bytes] is null (missing/unreadable). An optional
/// [overlay] (the inset's flip glyph) is stacked centered over the image.
class _Frame extends StatelessWidget {
  const _Frame({required this.bytes, required this.radius, this.overlay});

  final Uint8List? bytes;
  final double radius;
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final bytes = this.bytes;
    if (bytes == null) {
      return _FramePlaceholder(radius: radius);
    }
    final overlay = this.overlay;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // cacheWidth caps the decode resolution: a detail frame fills at most
          // the screen width, so decoding the full-res source into the image
          // cache wastes memory. 1080 covers common device widths while
          // bounding the decoded bitmap — a pure memory polish, no visible
          // change.
          Image.memory(bytes, fit: BoxFit.cover, cacheWidth: 1080),
          if (overlay != null) Center(child: overlay),
        ],
      ),
    );
  }
}

/// The neutral missing-frame placeholder: a calm surface-container box with a
/// broken-image glyph, labelled `dayDetailMissingFrameLabel`. Shown when a
/// lens's frame bytes are null — a missing frame is rendered calmly, never as
/// an error (R010).
class _FramePlaceholder extends StatelessWidget {
  const _FramePlaceholder({required this.radius});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Semantics(
      label: AppLocalizations.of(context).dayDetailMissingFrameLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Center(
          child: Icon(Icons.broken_image_outlined, color: zack.missed),
        ),
      ),
    );
  }
}

/// The neutral no-photo panel shown for any non-has-photo day: a calm
/// [ZackColors.missed]-toned [label] with a quiet glyph, never a failure
/// surface (R010). The note editor stays available below it.
class _NoPhotoPanel extends StatelessWidget {
  const _NoPhotoPanel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final zack = Theme.of(context).extension<ZackColors>()!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_outlined, color: zack.missed, size: 48),
          const SizedBox(height: AppPrimitives.space2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: zack.missed),
          ),
        ],
      ),
    );
  }
}

/// The note editor shared across has-photo and no-photo days: a multi-line
/// [TextField] seeded from the day's note with a save affordance, plus a
/// neutral status line that reflects [saveState] (a `dayDetailNoteSavedLabel`
/// confirmation or a neutral `dayDetailNoteSaveFailedLabel` banner in the
/// [ZackColors.missed] tone — never alarm red, R010).
class _NoteEditor extends StatelessWidget {
  const _NoteEditor({
    required this.controller,
    required this.saveState,
    required this.onSave,
  });

  final TextEditingController controller;
  final _SaveState saveState;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zack = Theme.of(context).extension<ZackColors>()!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            hintText: l10n.dayDetailNoteHint,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppPrimitives.space3),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: saveState == _SaveState.saving ? null : onSave,
            child: Text(l10n.dayDetailSaveNoteLabel),
          ),
        ),
        // Neutral status line: a calm confirmation or a calm save-failed
        // banner, both in the missed tone. Idle/saving show nothing.
        if (saveState == _SaveState.saved)
          Padding(
            padding: const EdgeInsets.only(top: AppPrimitives.space2),
            child: Text(
              l10n.dayDetailNoteSavedLabel,
              style: TextStyle(color: zack.missed),
            ),
          )
        else if (saveState == _SaveState.failed)
          Padding(
            padding: const EdgeInsets.only(top: AppPrimitives.space2),
            child: Row(
              children: [
                Icon(Icons.circle, color: zack.missed, size: 12),
                const SizedBox(width: AppPrimitives.space2),
                Expanded(
                  child: Text(
                    l10n.dayDetailNoteSaveFailedLabel,
                    style: TextStyle(color: zack.missed),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
