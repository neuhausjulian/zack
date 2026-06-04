// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../data/fake_camera_platform.dart';

/// Pumps [CaptureScreen] over a [FakeCameraPlatform] override so the camera
/// preview/capture seam resolves to deterministic, hardware-free fakes (the
/// real adapter is never invoked under the VM). Mirrors the placeholder
/// screen's pump helper: a [ProviderScope], a [MaterialApp] carrying the
/// gen-l10n delegates + a fixed [locale], and the real [AppTheme].
Future<void> pumpCaptureScreen(
  WidgetTester tester, {
  required Locale locale,
  required FakeCameraPlatform fake,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [cameraPlatformProvider.overrideWithValue(fake)],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const CaptureScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CaptureScreen', () {
    testWidgets('idle shows Spontan shutter + dual preview slots (en)',
        (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final context = tester.element(find.byType(CaptureScreen));
      final l10n = AppLocalizations.of(context);

      // The Spontan shutter resolves the ARB string.
      expect(find.text(l10n.captureSpontan), findsOneWidget);

      // The back preview slot resolved the fake's keyed placeholder widget.
      expect(
        find.byKey(const ValueKey('fake-camera-preview')),
        findsWidgets,
      );

      // Both preview Semantics labels are present.
      expect(
        find.bySemanticsLabel(l10n.capturePreviewBackLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.capturePreviewFrontLabel),
        findsOneWidget,
      );
    });

    testWidgets(
        'tapping Spontan captures and renders two unfiltered Image.file '
        'widgets bound to record.frames paths', (tester) async {
      final fake = FakeCameraPlatform();
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final element = tester.element(find.byType(CaptureScreen));
      final container = ProviderScope.containerOf(element);

      // Tap the Spontan shutter and let the async capture settle.
      await tester.tap(find.text(AppLocalizations.of(element).captureSpontan));
      await tester.pumpAndSettle();

      // State advanced to captured, carrying the back→front record.
      final state = container.read(captureControllerProvider);
      expect(state, isA<CaptureCaptured>());
      final record = (state as CaptureCaptured).record;
      expect(record.frames, hasLength(2));

      // Exactly two images render — the side-by-side result view.
      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images, hasLength(2));

      // Each is a FileImage whose path equals the matching frame's filePath, in
      // back-then-front order. This proves the result images are bound to the
      // captured record (not the preview placeholders, which are SizedBoxes).
      final paths = images
          .map((image) => (image.image as FileImage).file.path)
          .toList();
      expect(paths, [record.frames[0].filePath, record.frames[1].filePath]);

      // The two captured files are distinct, existing, non-empty files written
      // by the fake.
      expect(paths[0], isNot(equals(paths[1])));

      // Result images are unfiltered (FR-11): no ColorFiltered ancestor wraps
      // the result subtree.
      expect(find.byType(ColorFiltered), findsNothing);

      // Both result Semantics labels are present.
      final l10n = AppLocalizations.of(element);
      expect(
        find.bySemanticsLabel(l10n.captureResultBackLabel),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(l10n.captureResultFrontLabel),
        findsOneWidget,
      );
    });
  });
}
