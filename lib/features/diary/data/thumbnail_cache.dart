// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

/// A bounded, least-recently-used cache of decoded thumbnail bytes, keyed by
/// `dayFolder` string.
///
/// This retires R012 (smooth paging over many entries): the calendar can hold
/// at most [capacity] decoded thumbnails in memory, evicting the least-recently
/// touched entry when full so a many-day tree never grows the byte footprint
/// without bound.
///
/// This is deliberately **bytes-bounded** and distinct from the Riverpod
/// provider cache (D034): the provider cache memoizes resolved *futures*
/// unboundedly per key, whereas this caps the actual decoded [Uint8List]
/// payloads to [capacity] entries. The two layers solve different problems and
/// neither subsumes the other.
///
/// Pure data structure: no SAF, no Riverpod, no `dart:io`, no plugin imports.
/// Its entire state is reconstructable from the sequence of [get]/[put] calls,
/// which keeps the LRU semantics unit-testable in the VM.
///
/// Recency is tracked by exploiting the insertion-order guarantee of Dart's
/// default [Map] (a `LinkedHashMap`): the first key is the LRU and the last is
/// the MRU. [get] and [put] re-insert a touched key to move it to the MRU end.
class ThumbnailCache {
  /// Creates a cache holding at most [capacity] thumbnails (default 64).
  ThumbnailCache({this.capacity = 64});

  /// The maximum number of thumbnails retained before LRU eviction kicks in.
  final int capacity;

  /// Insertion-ordered backing store: `keys.first` is the LRU, `keys.last` the
  /// MRU.
  final _map = <String, Uint8List>{};

  /// Returns the bytes for [key] and promotes it to most-recently-used, or
  /// `null` if absent.
  ///
  /// A hit removes and re-inserts the entry so it survives the next eviction;
  /// a miss leaves the cache untouched.
  Uint8List? get(String key) {
    final value = _map.remove(key);
    if (value == null) {
      return null;
    }
    _map[key] = value;
    return value;
  }

  /// Inserts [bytes] for [key] as the most-recently-used entry, evicting the
  /// least-recently-used entries until the cache is within [capacity].
  ///
  /// Re-putting an existing key refreshes its recency (it moves to the MRU end)
  /// rather than leaving it stranded at its old position.
  void put(String key, Uint8List bytes) {
    _map.remove(key);
    _map[key] = bytes;
    while (_map.length > capacity) {
      _map.remove(_map.keys.first);
    }
  }

  /// Whether [key] currently has cached bytes. Does not affect recency.
  bool contains(String key) => _map.containsKey(key);

  /// The number of thumbnails currently cached.
  int get length => _map.length;

  /// Drops every cached thumbnail.
  void clear() => _map.clear();
}
