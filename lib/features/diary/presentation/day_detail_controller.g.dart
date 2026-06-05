// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'day_detail_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Resolves one day folder into a [DayDetailView] by fanning the read seam
/// across that day's parsed entry plus both frames' real bytes.
///
/// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
/// folder instead of month: reads [entryReaderProvider], calls
/// [EntryReader.readEntryForDay] once, and — only when the day is
/// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
/// frames, resolving each frame to its lens so the detail view can place the
/// back and front frames in the PiP flip-card.
///
/// A frame whose bytes come back null (missing / unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
/// any
/// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
/// stay null: there is no flip-card, only the neutral panel and the note
/// editor.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

@ProviderFor(dayDetail)
final dayDetailProvider = DayDetailFamily._();

/// Resolves one day folder into a [DayDetailView] by fanning the read seam
/// across that day's parsed entry plus both frames' real bytes.
///
/// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
/// folder instead of month: reads [entryReaderProvider], calls
/// [EntryReader.readEntryForDay] once, and — only when the day is
/// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
/// frames, resolving each frame to its lens so the detail view can place the
/// back and front frames in the PiP flip-card.
///
/// A frame whose bytes come back null (missing / unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
/// any
/// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
/// stay null: there is no flip-card, only the neutral panel and the note
/// editor.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

final class DayDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<DayDetailView>,
          DayDetailView,
          FutureOr<DayDetailView>
        >
    with $FutureModifier<DayDetailView>, $FutureProvider<DayDetailView> {
  /// Resolves one day folder into a [DayDetailView] by fanning the read seam
  /// across that day's parsed entry plus both frames' real bytes.
  ///
  /// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
  /// folder instead of month: reads [entryReaderProvider], calls
  /// [EntryReader.readEntryForDay] once, and — only when the day is
  /// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
  /// frames, resolving each frame to its lens so the detail view can place the
  /// back and front frames in the PiP flip-card.
  ///
  /// A frame whose bytes come back null (missing / unreadable) leaves that lens's
  /// bytes null in the view-model, surfacing the missing-frame condition as
  /// inspectable widget state (a neutral placeholder) rather than a throw — the
  /// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
  /// any
  /// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
  /// stay null: there is no flip-card, only the neutral panel and the note
  /// editor.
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
  $FutureProviderElement<DayDetailView> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DayDetailView> create(Ref ref) {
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

String _$dayDetailHash() => r'b1847c45d8d763736e945361a81eef7b47b11aad';

/// Resolves one day folder into a [DayDetailView] by fanning the read seam
/// across that day's parsed entry plus both frames' real bytes.
///
/// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
/// folder instead of month: reads [entryReaderProvider], calls
/// [EntryReader.readEntryForDay] once, and — only when the day is
/// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
/// frames, resolving each frame to its lens so the detail view can place the
/// back and front frames in the PiP flip-card.
///
/// A frame whose bytes come back null (missing / unreadable) leaves that lens's
/// bytes null in the view-model, surfacing the missing-frame condition as
/// inspectable widget state (a neutral placeholder) rather than a throw — the
/// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
/// any
/// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
/// stay null: there is no flip-card, only the neutral panel and the note
/// editor.
///
/// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
/// provider per day and Riverpod caches each resolved day independently.

final class DayDetailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<DayDetailView>, String> {
  DayDetailFamily._()
    : super(
        retry: null,
        name: r'dayDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Resolves one day folder into a [DayDetailView] by fanning the read seam
  /// across that day's parsed entry plus both frames' real bytes.
  ///
  /// Mirrors the S03 month fan-out (`calendarMonth`, MEM086) but keyed by day
  /// folder instead of month: reads [entryReaderProvider], calls
  /// [EntryReader.readEntryForDay] once, and — only when the day is
  /// [DayState.hasPhoto] — fans [EntryReader.readFrameBytes] across the entry's
  /// frames, resolving each frame to its lens so the detail view can place the
  /// back and front frames in the PiP flip-card.
  ///
  /// A frame whose bytes come back null (missing / unreadable) leaves that lens's
  /// bytes null in the view-model, surfacing the missing-frame condition as
  /// inspectable widget state (a neutral placeholder) rather than a throw — the
  /// read-side mirror of [EntryReader.readEntryForDay]'s corrupt-isolation. For
  /// any
  /// non-has-photo state (no-photo / unanswered / unknown) both lens byte slots
  /// stay null: there is no flip-card, only the neutral panel and the note
  /// editor.
  ///
  /// Returned as a `family` keyed by [dayFolder] so the detail screen watches one
  /// provider per day and Riverpod caches each resolved day independently.

  DayDetailProvider call(String dayFolder) =>
      DayDetailProvider._(argument: dayFolder, from: this);

  @override
  String toString() => r'dayDetailProvider';
}
