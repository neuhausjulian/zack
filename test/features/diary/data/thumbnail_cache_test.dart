// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/diary/data/thumbnail_cache.dart';

/// Distinct, identifiable bytes per key so a hit can be asserted by content,
/// not just presence.
Uint8List _bytes(int seed) => Uint8List.fromList([seed, seed + 1, seed + 2]);

void main() {
  group('ThumbnailCache', () {
    test('get on a put key returns the stored bytes (hit)', () {
      final cache = ThumbnailCache(capacity: 4)..put('a', _bytes(10));

      expect(cache.get('a'), _bytes(10));
      expect(cache.contains('a'), isTrue);
      expect(cache.length, 1);
    });

    test('get on an absent key returns null without mutating the cache', () {
      final cache = ThumbnailCache(capacity: 4)..put('a', _bytes(10));

      expect(cache.get('missing'), isNull);
      expect(cache.length, 1);
      expect(cache.contains('a'), isTrue);
    });

    test('capacity overflow evicts the least-recently-used key', () {
      final cache = ThumbnailCache(capacity: 2)
        ..put('a', _bytes(1)) // LRU
        ..put('b', _bytes(2))
        ..put('c', _bytes(3)); // overflow -> evict 'a'

      expect(cache.contains('a'), isFalse);
      expect(cache.get('a'), isNull);
      expect(cache.contains('b'), isTrue);
      expect(cache.contains('c'), isTrue);
      expect(cache.length, 2);
    });

    test('a get promotes a key so it survives the next eviction', () {
      final cache = ThumbnailCache(capacity: 2)
        ..put('a', _bytes(1)) // oldest
        ..put('b', _bytes(2));

      // Promote 'a' to MRU; 'b' is now the LRU.
      expect(cache.get('a'), _bytes(1));

      cache.put('c', _bytes(3)); // overflow -> evict 'b', not 'a'

      expect(cache.contains('a'), isTrue);
      expect(cache.get('a'), _bytes(1));
      expect(cache.contains('b'), isFalse);
      expect(cache.contains('c'), isTrue);
    });

    test('re-putting an existing key refreshes its recency', () {
      final cache = ThumbnailCache(capacity: 2)
        ..put('a', _bytes(1)) // oldest
        ..put('b', _bytes(2));

      // Re-put 'a' -> moves to MRU; 'b' becomes the LRU. Kept as a separate
      // statement (not fused into the setup cascade above) to keep arrange and
      // act distinct.
      // ignore: cascade_invocations
      cache
        ..put('a', _bytes(9))
        ..put('c', _bytes(3)); // overflow -> evict 'b', not 'a'

      expect(cache.contains('a'), isTrue);
      expect(cache.get('a'), _bytes(9)); // refreshed value, too
      expect(cache.contains('b'), isFalse);
      expect(cache.contains('c'), isTrue);
    });

    test('clear empties the cache', () {
      final cache = ThumbnailCache(capacity: 4)
        ..put('a', _bytes(1))
        ..put('b', _bytes(2))
        ..clear();

      expect(cache.length, 0);
      expect(cache.contains('a'), isFalse);
      expect(cache.contains('b'), isFalse);
      expect(cache.get('a'), isNull);
    });
  });
}
