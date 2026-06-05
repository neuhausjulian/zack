// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'thumbnail_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The single, page-change-surviving [ThumbnailCache] the has-photo calendar
/// cells share.
///
/// `keepAlive: true` so the one bounded LRU instance persists across PageView
/// month swipes rather than being torn down and rebuilt per page — otherwise
/// every swipe back to a month would re-read and re-downscale its thumbnails
/// through the seam, defeating the cache. The bytes-LRU bound (R012/D034) keeps
/// this single instance from growing without limit over a many-day tree.
///
/// Distinct from the Riverpod provider cache that memoizes each
/// [dayThumbnail] *future* per key: that bounds nothing, this bounds the actual
/// decoded [Uint8List] payloads. The two layers are deliberately separate
/// (D034); neither subsumes the other.

@ProviderFor(thumbnailCache)
final thumbnailCacheProvider = ThumbnailCacheProvider._();

/// The single, page-change-surviving [ThumbnailCache] the has-photo calendar
/// cells share.
///
/// `keepAlive: true` so the one bounded LRU instance persists across PageView
/// month swipes rather than being torn down and rebuilt per page — otherwise
/// every swipe back to a month would re-read and re-downscale its thumbnails
/// through the seam, defeating the cache. The bytes-LRU bound (R012/D034) keeps
/// this single instance from growing without limit over a many-day tree.
///
/// Distinct from the Riverpod provider cache that memoizes each
/// [dayThumbnail] *future* per key: that bounds nothing, this bounds the actual
/// decoded [Uint8List] payloads. The two layers are deliberately separate
/// (D034); neither subsumes the other.

final class ThumbnailCacheProvider
    extends $FunctionalProvider<ThumbnailCache, ThumbnailCache, ThumbnailCache>
    with $Provider<ThumbnailCache> {
  /// The single, page-change-surviving [ThumbnailCache] the has-photo calendar
  /// cells share.
  ///
  /// `keepAlive: true` so the one bounded LRU instance persists across PageView
  /// month swipes rather than being torn down and rebuilt per page — otherwise
  /// every swipe back to a month would re-read and re-downscale its thumbnails
  /// through the seam, defeating the cache. The bytes-LRU bound (R012/D034) keeps
  /// this single instance from growing without limit over a many-day tree.
  ///
  /// Distinct from the Riverpod provider cache that memoizes each
  /// [dayThumbnail] *future* per key: that bounds nothing, this bounds the actual
  /// decoded [Uint8List] payloads. The two layers are deliberately separate
  /// (D034); neither subsumes the other.
  ThumbnailCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'thumbnailCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$thumbnailCacheHash();

  @$internal
  @override
  $ProviderElement<ThumbnailCache> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ThumbnailCache create(Ref ref) {
    return thumbnailCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ThumbnailCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ThumbnailCache>(value),
    );
  }
}

String _$thumbnailCacheHash() => r'df1b256cf70315aad5b29a49518825942465f0de';

/// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
/// served from the shared [thumbnailCacheProvider] on a hit and read through the
/// [entryReaderProvider] seam on a miss.
///
/// The perf seam between the calendar cell and the cache+reader (R012): it does
/// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
/// resolves day *states* through that family, while a has-photo cell separately
/// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
/// caches the resolved future per day and the bytes-LRU bounds memory.
///
/// Resolution:
/// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
///   immediately, skipping the seam (and promoting the entry to MRU);
/// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
///   day (no back frame) returns null and is NOT cached (nothing to memoize);
/// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
///   frame's downscaled bytes, and non-null bytes are cached before returning.
///
/// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
/// data(null) / error -> the same neutral grey placeholder (R010 tone), never
/// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
/// null rather than throwing, so the common missing-thumbnail case lands as
/// `data(null)`.

@ProviderFor(dayThumbnail)
final dayThumbnailProvider = DayThumbnailFamily._();

/// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
/// served from the shared [thumbnailCacheProvider] on a hit and read through the
/// [entryReaderProvider] seam on a miss.
///
/// The perf seam between the calendar cell and the cache+reader (R012): it does
/// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
/// resolves day *states* through that family, while a has-photo cell separately
/// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
/// caches the resolved future per day and the bytes-LRU bounds memory.
///
/// Resolution:
/// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
///   immediately, skipping the seam (and promoting the entry to MRU);
/// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
///   day (no back frame) returns null and is NOT cached (nothing to memoize);
/// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
///   frame's downscaled bytes, and non-null bytes are cached before returning.
///
/// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
/// data(null) / error -> the same neutral grey placeholder (R010 tone), never
/// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
/// null rather than throwing, so the common missing-thumbnail case lands as
/// `data(null)`.

final class DayThumbnailProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  /// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
  /// served from the shared [thumbnailCacheProvider] on a hit and read through the
  /// [entryReaderProvider] seam on a miss.
  ///
  /// The perf seam between the calendar cell and the cache+reader (R012): it does
  /// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
  /// resolves day *states* through that family, while a has-photo cell separately
  /// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
  /// caches the resolved future per day and the bytes-LRU bounds memory.
  ///
  /// Resolution:
  /// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
  ///   immediately, skipping the seam (and promoting the entry to MRU);
  /// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
  ///   day (no back frame) returns null and is NOT cached (nothing to memoize);
  /// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
  ///   frame's downscaled bytes, and non-null bytes are cached before returning.
  ///
  /// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
  /// data(null) / error -> the same neutral grey placeholder (R010 tone), never
  /// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
  /// null rather than throwing, so the common missing-thumbnail case lands as
  /// `data(null)`.
  DayThumbnailProvider._({
    required DayThumbnailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'dayThumbnailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$dayThumbnailHash();

  @override
  String toString() {
    return r'dayThumbnailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as String;
    return dayThumbnail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is DayThumbnailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$dayThumbnailHash() => r'9d3e23dd6f82fc1038c17639b353de20f65f2044';

/// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
/// served from the shared [thumbnailCacheProvider] on a hit and read through the
/// [entryReaderProvider] seam on a miss.
///
/// The perf seam between the calendar cell and the cache+reader (R012): it does
/// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
/// resolves day *states* through that family, while a has-photo cell separately
/// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
/// caches the resolved future per day and the bytes-LRU bounds memory.
///
/// Resolution:
/// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
///   immediately, skipping the seam (and promoting the entry to MRU);
/// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
///   day (no back frame) returns null and is NOT cached (nothing to memoize);
/// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
///   frame's downscaled bytes, and non-null bytes are cached before returning.
///
/// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
/// data(null) / error -> the same neutral grey placeholder (R010 tone), never
/// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
/// null rather than throwing, so the common missing-thumbnail case lands as
/// `data(null)`.

final class DayThumbnailFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, String> {
  DayThumbnailFamily._()
    : super(
        retry: null,
        name: r'dayThumbnailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Resolves the has-photo cell's downscaled thumbnail bytes for [dayFolder],
  /// served from the shared [thumbnailCacheProvider] on a hit and read through the
  /// [entryReaderProvider] seam on a miss.
  ///
  /// The perf seam between the calendar cell and the cache+reader (R012): it does
  /// NOT touch the proven S03 `calendarMonth` fan-out — the month grid still
  /// resolves day *states* through that family, while a has-photo cell separately
  /// watches this family for its thumbnail. Keyed by [dayFolder] so Riverpod
  /// caches the resolved future per day and the bytes-LRU bounds memory.
  ///
  /// Resolution:
  /// - cache hit ([ThumbnailCache.get] non-null) returns the cached bytes
  ///   immediately, skipping the seam (and promoting the entry to MRU);
  /// - on a miss, [EntryReader.readEntryForDay] resolves the day; a non-has-photo
  ///   day (no back frame) returns null and is NOT cached (nothing to memoize);
  /// - otherwise [EntryReader.readThumbnailBytes] reads the first back-lens
  ///   frame's downscaled bytes, and non-null bytes are cached before returning.
  ///
  /// Surfaces as an inspectable AsyncValue per day: loading -> placeholder,
  /// data(null) / error -> the same neutral grey placeholder (R010 tone), never
  /// an alarm cell. The reader already degrades a missing/undecodable thumbnail to
  /// null rather than throwing, so the common missing-thumbnail case lands as
  /// `data(null)`.

  DayThumbnailProvider call(String dayFolder) =>
      DayThumbnailProvider._(argument: dayFolder, from: this);

  @override
  String toString() => r'dayThumbnailProvider';
}
