// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/features/placeholder/domain/placeholder_state.dart';
import 'package:zack/features/placeholder/presentation/placeholder_controller.dart';

void main() {
  group('PlaceholderState (freezed model)', () {
    test('constructs and exposes its value', () {
      const state = PlaceholderState(label: 'Zack');
      expect(state.label, 'Zack');
    });

    test('supports value equality and copyWith from generated code', () {
      const a = PlaceholderState(label: 'Zack');
      const b = PlaceholderState(label: 'Zack');
      expect(a, b);
      expect(
        a.copyWith(label: 'Other'),
        const PlaceholderState(label: 'Other'),
      );
      expect(a.copyWith(label: 'Other'), isNot(a));
    });
  });

  group('placeholderControllerProvider (@riverpod)', () {
    test('yields the expected placeholder state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(
        container.read(placeholderControllerProvider),
        const PlaceholderState(label: 'Zack'),
      );
    });

    test('can be overridden in a ProviderContainer for tests', () {
      final container = ProviderContainer(
        overrides: [
          placeholderControllerProvider.overrideWithValue(
            const PlaceholderState(label: 'Overridden'),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(
        container.read(placeholderControllerProvider).label,
        'Overridden',
      );
    });
  });
}
