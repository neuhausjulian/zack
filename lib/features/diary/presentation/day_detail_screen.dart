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
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/date_time_formatter.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store_provider.dart';
import 'package:zack/features/storage/data/entry_reader_provider.dart';
import 'package:zack/features/storage/domain/entry_reader.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// The day-detail screen (`/day/:dayFolder`): a routed view of one calendar
/// day, reached by tapping a populated cell on the calendar (S04, M005).
///
/// A day may hold SEVERAL capture-pairs (M005 UAT round 3): the body is a
/// VERTICALLY-scrollable list of pair cards, newest-first, resolved from
/// [dayDetailProvider]. Each card carries its own picture-in-picture flip-card
/// over that pair's two frames, a fullscreen affordance, and a per-pair note
/// editor that writes back through [EntryReader.writeNoteForCapture] addressed
/// by that pair's marker name. A no-photo / unanswered pair renders the neutral
/// `dayDetailNoPhotoLabel` panel (never a failure surface, R010) and still
/// accepts a note. A day with no parseable pair at all shows a single neutral
/// panel with no note editor (nothing to attach a note to).
///
/// Horizontal swipe still steps to the adjacent listed DAY: a horizontal fling
/// computes the neighbour from [EntryReader.listDays] ordering and `go()`s to
/// its `/day/<folder>` route. The pair list owns the vertical axis; days own the
/// horizontal axis.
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

class _DayDetailScreenState extends ConsumerState<DayDetailScreen> {
  /// The persisted clock-format choice, loaded in [initState] (mirroring
  /// `SettingsScreen._loadState`). Defaults to [TimeFormatChoice.system] until
  /// the async read resolves, so the first frame never renders a wrong format.
  TimeFormatChoice _timeChoice = TimeFormatChoice.system;

  /// The persisted date-format choice, loaded in [initState]. Defaults to
  /// [DateFormatChoice.system] until the async read resolves.
  DateFormatChoice _dateChoice = DateFormatChoice.system;

  @override
  void initState() {
    super.initState();
    unawaited(_loadFormatChoices());
  }

  /// Loads the persisted date/time format choices through the same store seam
  /// the Settings rows write (T01/T02), so the day-detail header and per-capture
  /// time lines reflect the user's choice. Defaults stand until this resolves.
  Future<void> _loadFormatChoices() async {
    final store = ref.read(dateTimeFormatPreferenceStoreProvider);
    final time = await store.readTimeFormat();
    final date = await store.readDateFormat();
    if (!mounted) {
      return;
    }
    setState(() {
      _timeChoice = time;
      _dateChoice = date;
    });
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

  /// Returns to the calendar: pop when poppable (came via push), else go home,
  /// so the back arrow works whether the screen was pushed or deep-linked.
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
    final detail = ref.watch(dayDetailProvider(widget.dayFolder));
    final locale = Localizations.localeOf(context).toString();
    final systemUses24h = MediaQuery.alwaysUse24HourFormatOf(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: l10n.dayDetailBackLabel,
          onPressed: () => _back(context),
        ),
        title: Text(_dateHeader(widget.dayFolder, locale)),
      ),
      body: GestureDetector(
        // Route-driven day stepping: a horizontal fling navigates to the
        // adjacent listed day (drag right -> previous, drag left -> next). The
        // pair list scrolls vertically, so the horizontal axis stays free for
        // day navigation.
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v > 0) {
            unawaited(_navigateAdjacent(forward: false));
          } else if (v < 0) {
            unawaited(_navigateAdjacent(forward: true));
          }
        },
        child: detail.when(
          // Neutral centered progress while the day resolves -- no alarm.
          loading: () => const Center(child: CircularProgressIndicator()),
          // An unexpected read error still renders neutrally: a single empty
          // no-photo panel, never an alarm surface.
          error: (_, _) => _EmptyDayPanel(label: l10n.dayDetailNoPhotoLabel),
          data: (views) => _body(
            context,
            l10n,
            widget.dayFolder,
            views,
            locale: locale,
            systemUses24h: systemUses24h,
          ),
        ),
      ),
    );
  }

  /// The scrollable body: one [_PairCard] per resolved pair, newest-first. An
  /// empty list (no parseable pair) renders a single neutral panel.
  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    String dayFolder,
    List<DayDetailView> views, {
    required String locale,
    required bool systemUses24h,
  }) {
    if (views.isEmpty) {
      return _EmptyDayPanel(label: l10n.dayDetailNoPhotoLabel);
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppPrimitives.space4),
      itemCount: views.length,
      separatorBuilder: (_, _) =>
          const SizedBox(height: AppPrimitives.space5),
      itemBuilder: (context, index) {
        final view = views[index];
        // Key each card by its marker so per-card state (large lens, note
        // controller, save lifecycle) stays bound to that pair across rebuilds
        // and a re-resolve does not reshuffle one card's state onto another.
        return _PairCard(
          key: ValueKey('pair-${view.entryFile}-$index'),
          dayFolder: dayFolder,
          view: view,
          timeChoice: _timeChoice,
          locale: locale,
          systemUses24h: systemUses24h,
        );
      },
    );
  }

  /// A formatted date header from the YYYY-MM-DD [dayFolder], rendered through
  /// [formatDate] honoring the user's persisted [DateFormatChoice].
  ///
  /// The folder is the wall-clock date string; we parse it to a [DateTime] and
  /// route it through the pure formatter so the header reflects the chosen
  /// field order (or the locale default for `system`). A non-parseable folder
  /// falls back to the raw string so a malformed route never blanks the title.
  ///
  /// Scope note (per S02 research): the date-format choice is applied only to
  /// this clearest user-visible date header. The calendar month label and the
  /// month-grid weekday chrome stay on locale defaults — formatting that chrome
  /// to a fixed field order would read as noise, not as the user's date.
  String _dateHeader(String dayFolder, String locale) {
    final date = DateTime.tryParse('${dayFolder}T00:00:00');
    if (date == null) {
      return dayFolder;
    }
    return formatDate(date, choice: _dateChoice, locale: locale);
  }
}

/// The local save lifecycle of a pair's note editor, surfaced as inspectable
/// widget state: a neutral [saved] confirmation or a neutral [failed] banner,
/// never an alarm surface.
enum _SaveState {
  /// No save in flight and none has completed since the last edit.
  idle,

  /// A note write is in flight.
  saving,

  /// The last save succeeded (neutral confirmation shown).
  saved,

  /// The last save threw (neutral save-failed banner shown, R010).
  failed,
}

/// One capture-pair card: the pair's PiP flip-card (or neutral no-photo panel)
/// above its own note editor, with a fullscreen affordance for has-photo pairs.
///
/// Owns its own flip-card state (large lens / inset visibility) and note editor
/// lifecycle so each pair on a multi-pair day toggles, swaps, and saves
/// independently. The note write targets THIS pair's marker
/// ([DayDetailView.entryFile]) via [EntryReader.writeNoteForCapture].
class _PairCard extends ConsumerStatefulWidget {
  const _PairCard({
    required this.dayFolder,
    required this.view,
    required this.timeChoice,
    required this.locale,
    required this.systemUses24h,
    super.key,
  });

  final String dayFolder;
  final DayDetailView view;

  /// The persisted clock-format choice this card's per-capture time line
  /// renders through [formatTime].
  final TimeFormatChoice timeChoice;

  /// The locale string passed to [formatTime] so the AM/PM marker and separators
  /// follow the active locale.
  final String locale;

  /// The device's 24h/12h clock setting, consulted only when [timeChoice] is
  /// [TimeFormatChoice.system].
  final bool systemUses24h;

  @override
  ConsumerState<_PairCard> createState() => _PairCardState();
}

class _PairCardState extends ConsumerState<_PairCard> {
  /// Which lens is currently shown large in this pair's flip-card. Defaults to
  /// back — the first frame of a capture — so a fresh open leads with the rear
  /// frame.
  CameraLens _largeLens = CameraLens.back;

  /// Whether this pair's picture-in-picture inset is visible.
  bool _insetVisible = true;

  final TextEditingController _noteController = TextEditingController();
  bool _noteSeeded = false;
  _SaveState _saveState = _SaveState.idle;

  /// Reverts the button from its 2-second saved confirmation back to idle.
  Timer? _savedRevertTimer;

  static const Duration _savedConfirmationDuration = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    _seedNote();
  }

  @override
  void didUpdateWidget(_PairCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Re-seed only when this card is rebound to a DIFFERENT pair (the marker
    // changed); a same-pair rebuild keeps the user's in-progress edits.
    if (oldWidget.view.entryFile != widget.view.entryFile) {
      _noteSeeded = false;
      _seedNote();
    }
  }

  @override
  void dispose() {
    _savedRevertTimer?.cancel();
    _noteController.dispose();
    super.dispose();
  }

  void _seedNote() {
    if (_noteSeeded) {
      return;
    }
    _noteSeeded = true;
    _noteController.text = widget.view.note ?? '';
  }

  /// Saves this pair's note back through the per-pair write seam, driving
  /// [_saveState] through saving -> saved/failed. On success the day's detail
  /// provider is invalidated so a re-read observes the written note.
  Future<void> _saveNote() async {
    _savedRevertTimer?.cancel();
    setState(() => _saveState = _SaveState.saving);
    try {
      await ref.read(entryReaderProvider).writeNoteForCapture(
            widget.dayFolder,
            widget.view.entryFile,
            _noteController.text,
          );
      if (!mounted) {
        return;
      }
      setState(() => _saveState = _SaveState.saved);
      _savedRevertTimer = Timer(_savedConfirmationDuration, () {
        if (!mounted) {
          return;
        }
        setState(() => _saveState = _SaveState.idle);
      });
      ref.invalidate(dayDetailProvider(widget.dayFolder));
    } on Object {
      // Any write failure surfaces the neutral save-failed banner (R010).
      if (!mounted) {
        return;
      }
      setState(() => _saveState = _SaveState.failed);
    }
  }

  /// Opens this pair's frames in an immersive fullscreen view (has-photo only),
  /// seeded from this card's current large-lens state.
  Future<void> _openFullscreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _FullscreenPhotoView(
          initialLargeLens: _largeLens,
          backBytes: widget.view.backBytes,
          frontBytes: widget.view.frontBytes,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = widget.view;
    final hasPhoto = view.entry.state == DayState.hasPhoto;

    // The per-capture time-of-day line, rendered from the capture's startedAt
    // through the chosen clock format. Scoped to has-photo pairs: only a real
    // capture has a meaningful capture instant to stamp — a no-photo / missed
    // pair has nothing to time. GUARDED on the parsed entry: a corrupt pair (no
    // parsed entry) has no startedAt, so the time line is omitted rather than
    // crashing — the absence is the observable failure signal (R010), never an
    // alarm surface.
    final parsedEntry = view.entry.entry;
    final timeLabel = (hasPhoto && parsedEntry != null)
        ? formatTime(
            parsedEntry.startedAt,
            choice: widget.timeChoice,
            locale: widget.locale,
            systemUses24h: widget.systemUses24h,
          )
        : null;

    final photoRegion = hasPhoto
        ? _FlipCard(
            largeLens: _largeLens,
            insetVisible: _insetVisible,
            backBytes: view.backBytes,
            frontBytes: view.frontBytes,
            onTapLarge: () => setState(() => _insetVisible = !_insetVisible),
            onTapInset: () => setState(
              () => _largeLens = _largeLens == CameraLens.back
                  ? CameraLens.front
                  : CameraLens.back,
            ),
          )
        : _NoPhotoPanel(label: l10n.dayDetailNoPhotoLabel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The per-capture time-of-day, in the chosen clock format. Omitted for
        // a corrupt pair (timeLabel null) so a missing entry never crashes the
        // card.
        if (timeLabel != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppPrimitives.space2),
            child: Text(
              timeLabel,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        Stack(
          children: [
            SizedBox(height: 360, child: photoRegion),
            // Fullscreen is only meaningful for a pair that has frames to show;
            // it sits in the card's top-right corner.
            if (hasPhoto)
              Positioned(
                top: AppPrimitives.space2,
                right: AppPrimitives.space2,
                child: Material(
                  type: MaterialType.transparency,
                  child: IconButton(
                    icon: const Icon(Icons.fullscreen, color: Colors.white),
                    tooltip: l10n.dayDetailFullscreenLabel,
                    onPressed: () => unawaited(_openFullscreen()),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppPrimitives.space4),
        _NoteEditor(
          controller: _noteController,
          saveState: _saveState,
          onSave: () => unawaited(_saveNote()),
        ),
      ],
    );
  }
}

/// The neutral panel for a day with no parseable pair at all (interrupted /
/// fully-corrupt day): a calm centered no-photo message with NO note editor,
/// since there is no marker to attach a note to. Distinct from a no-photo PAIR
/// (which has a marker and keeps its note editor) handled inside [_PairCard].
class _EmptyDayPanel extends StatelessWidget {
  const _EmptyDayPanel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppPrimitives.space4),
      child: _NoPhotoPanel(label: label),
    );
  }
}

/// The immersive fullscreen photo view pushed from a pair card's fullscreen
/// button (has-photo pairs only).
///
/// Fills the screen on a black surface with the same picture-in-picture
/// flip-card — tap the large frame to toggle the inset, tap the inset to swap
/// which lens is large. It owns its own large-lens / inset state (seeded from
/// the caller's [initialLargeLens]). A single close (X) affordance sits in the
/// top-right; tapping it pops back to the detail screen.
class _FullscreenPhotoView extends StatefulWidget {
  const _FullscreenPhotoView({
    required this.initialLargeLens,
    required this.backBytes,
    required this.frontBytes,
  });

  final CameraLens initialLargeLens;
  final Uint8List? backBytes;
  final Uint8List? frontBytes;

  @override
  State<_FullscreenPhotoView> createState() => _FullscreenPhotoViewState();
}

class _FullscreenPhotoViewState extends State<_FullscreenPhotoView> {
  late CameraLens _largeLens = widget.initialLargeLens;
  bool _insetVisible = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: _FlipCard(
                largeLens: _largeLens,
                insetVisible: _insetVisible,
                backBytes: widget.backBytes,
                frontBytes: widget.frontBytes,
                onTapLarge: () =>
                    setState(() => _insetVisible = !_insetVisible),
                onTapInset: () => setState(
                  () => _largeLens = _largeLens == CameraLens.back
                      ? CameraLens.front
                      : CameraLens.back,
                ),
              ),
            ),
            // The fullscreen close (X) lives in the top-right per the UAT
            // request, distinct from the detail screen's top-left back arrow.
            Positioned(
              top: AppPrimitives.space2,
              right: AppPrimitives.space2,
              child: Material(
                type: MaterialType.transparency,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  tooltip: l10n.dayDetailCloseLabel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
            // Large frame fills the region; a tap toggles the inset. An
            // AnimatedSwitcher keyed by the large lens cross-fades the frame
            // when the user swaps which lens is large, so the swap is a smooth
            // dissolve rather than an instant cut.
            Positioned.fill(
              child: GestureDetector(
                onTap: onTapLarge,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: _Frame(
                    key: ValueKey(largeLens),
                    bytes: largeBytes,
                    radius: AppPrimitives.radiusM,
                  ),
                ),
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
  const _Frame({
    required this.bytes,
    required this.radius,
    this.overlay,
    super.key,
  });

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

/// The neutral no-photo panel shown for any non-has-photo pair: a calm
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

/// A pair's note editor: a multi-line [TextField] seeded from the pair's note
/// with a save affordance that doubles as the success surface.
///
/// On a successful write the save button's *label* transforms — for ~2s it
/// shows a check-in-circle glyph (and is disabled) before reverting to the
/// normal `dayDetailSaveNoteLabel`. The button keeps a fixed footprint across
/// the swap so the transform never resizes it or shifts the surrounding layout.
/// A failed write keeps the neutral `dayDetailNoteSaveFailedLabel` banner in
/// the [ZackColors.missed] tone below the button -- never alarm red (R010).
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

    final saved = saveState == _SaveState.saved;
    final onPressed =
        saveState == _SaveState.saving || saved ? null : onSave;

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
            onPressed: onPressed,
            // The button's footprint is pinned to the normal save label so the
            // saved-confirmation swap never resizes it. A [Stack] lays out an
            // invisible copy of the save label as the size-defining floor; on
            // top, an [AnimatedSwitcher] cross-fades between the visible save
            // label and a single check-in-circle confirmation glyph.
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: 0,
                  child: Text(l10n.dayDetailSaveNoteLabel),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: saved
                      ? Semantics(
                          key: const ValueKey('saved'),
                          label: l10n.dayDetailNoteSavedLabel,
                          child: const Icon(Icons.check_circle, size: 20),
                        )
                      : Text(
                          l10n.dayDetailSaveNoteLabel,
                          key: const ValueKey('save'),
                        ),
                ),
              ],
            ),
          ),
        ),
        if (saveState == _SaveState.failed)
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
