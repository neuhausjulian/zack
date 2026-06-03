// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/app.dart';

void main() {
  testWidgets('ZackApp boots and renders the placeholder screen',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ZackApp()));
    await tester.pumpAndSettle();

    expect(find.text('Zack'), findsOneWidget);
  });
}
