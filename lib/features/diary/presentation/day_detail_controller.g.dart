// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_detail_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
/// by fanning the read seam across EVERY parseable capture-pair plus each
/// pair's frame bytes.
///
/// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
/// get every pair newest-first, and for each has-photo pair fans
/// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
/// lens so the detail view can place the back/front frames in that pair's PiP
/// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
/// byte slots: only the neutral panel + its note editor render for it.
///
/// A frame whose bytes come back null (missing/unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of the reader's corrupt-isolation.
///
/// An empty list means the day has no parseable pair at all (an interrupted or
/// fully-corrupt day): the detail screen shows a single neutral no-photo panel
/// with no note editor, since there is no marker to attach a note to.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

@ProviderFor(dayDetail)
final dayDetailProvider = DayDetailFamily._();

/// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
/// by fanning the read seam across EVERY parseable capture-pair plus each
/// pair's frame bytes.
///
/// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
/// get every pair newest-first, and for each has-photo pair fans
/// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
/// lens so the detail view can place the back/front frames in that pair's PiP
/// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
/// byte slots: only the neutral panel + its note editor render for it.
///
/// A frame whose bytes come back null (missing/unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of the reader's corrupt-isolation.
///
/// An empty list means the day has no parseable pair at all (an interrupted or
/// fully-corrupt day): the detail screen shows a single neutral no-photo panel
/// with no note editor, since there is no marker to attach a note to.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

final class DayDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<DayDetailView>>,
          List<DayDetailView>,
          FutureOr<List<DayDetailView>>
        >
    with
        $FutureModifier<List<DayDetailView>>,
        $FutureProvider<List<DayDetailView>> {
  /// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
  /// by fanning the read seam across EVERY parseable capture-pair plus each
  /// pair's frame bytes.
  ///
  /// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
  /// get every pair newest-first, and for each has-photo pair fans
  /// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
  /// lens so the detail view can place the back/front frames in that pair's PiP
  /// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
  /// byte slots: only the neutral panel + its note editor render for it.
  ///
  /// A frame whose bytes come back null (missing/unreadable) leaves that lens's
  /// bytes null in the view-model, surfacing the missing-frame condition as
  /// inspectable widget state (a neutral placeholder) rather than a throw — the
  /// read-side mirror of the reader's corrupt-isolation.
  ///
  /// An empty list means the day has no parseable pair at all (an interrupted or
  /// fully-corrupt day): the detail screen shows a single neutral no-photo panel
  /// with no note editor, since there is no marker to attach a note to.
  ///
  /// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
  /// provider per day and Riverpod caches each resolved day independently.
  DayDetailProvider._({
    required DayDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'dayDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dayDetailHash();

  @override
  String toString() {
    return r'dayDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<DayDetailView>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<DayDetailView>> create(Ref ref) {
    final argument = this.argument as String;
    return dayDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DayDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dayDetailHash() => r'a6ad16eaad21907fcecefc9c71f002eb045da609';

/// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
/// by fanning the read seam across EVERY parseable capture-pair plus each
/// pair's frame bytes.
///
/// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
/// get every pair newest-first, and for each has-photo pair fans
/// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
/// lens so the detail view can place the back/front frames in that pair's PiP
/// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
/// byte slots: only the neutral panel + its note editor render for it.
///
/// A frame whose bytes come back null (missing/unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of the reader's corrupt-isolation.
///
/// An empty list means the day has no parseable pair at all (an interrupted or
/// fully-corrupt day): the detail screen shows a single neutral no-photo panel
/// with no note editor, since there is no marker to attach a note to.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

final class DayDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<DayDetailView>>, String> {
  DayDetailFamily._()
    : super(
        retry: null,
        name: r'dayDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Resolves one day folder into its list of [DayDetailView]s (M005 UAT round 3)
  /// by fanning the read seam across EVERY parseable capture-pair plus each
  /// pair's frame bytes.
  ///
  /// Reads [entryReaderProvider], calls [EntryReader.readEntriesForDay] once to
  /// get every pair newest-first, and for each has-photo pair fans
  /// [EntryReader.readFrameBytes] across its frames, resolving each frame to its
  /// lens so the detail view can place the back/front frames in that pair's PiP
  /// flip-card. A non-has-photo pair (no-photo / unanswered) resolves with null
  /// byte slots: only the neutral panel + its note editor render for it.
  ///
  /// A frame whose bytes come back null (missing/unreadable) leaves that lens's
  /// bytes null in the view-model, surfacing the missing-frame condition as
  /// inspectable widget state (a neutral placeholder) rather than a throw — the
  /// read-side mirror of the reader's corrupt-isolation.
  ///
  /// An empty list means the day has no parseable pair at all (an interrupted or
  /// fully-corrupt day): the detail screen shows a single neutral no-photo panel
  /// with no note editor, since there is no marker to attach a note to.
  ///
  /// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
  /// provider per day and Riverpod caches each resolved day independently.

  DayDetailProvider call(String dayFolder) =>
      DayDetailProvider._(argument: dayFolder, from: this);

  @override
  String toString() => r'dayDetailProvider';
}
