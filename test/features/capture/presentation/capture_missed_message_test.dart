// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/capture/domain/capture_state.dart';
import 'package:zack/features/capture/domain/missed_reason.dart';
import 'package:zack/features/capture/presentation/capture_controller.dart';
import 'package:zack/features/capture/presentation/capture_missed_message.dart';
import 'package:zack/features/capture/presentation/capture_screen.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../data/fake_camera_platform.dart';
import 'capture_screen_test.dart';

/// Pumps a lone [CaptureMissedMessage] for [reason] under the wired theme +
/// gen-l10n delegates at [locale] and optional [brightness]. Mirrors the
/// capture/placeholder pump helpers so the widget is proven in isolation,
/// independent of the controller or full screen.
Future<void> pumpMissedMessage(
  WidgetTester tester, {
  required MissedReason reason,
  required Locale locale,
  Brightness brightness = Brightness.light,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode:
            brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: CaptureMissedMessage(reason: reason)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('CaptureMissedMessage', () {
    // reason x locale matrix: the rendered message resolves the matching
    // gen-l10n getter (never a hardcoded literal — MEM017) and is painted in
    // the neutral ZackColors.missed token, never the alarm-red ColorScheme
    // error (R010).
    for (final reason in MissedReason.values) {
      for (final localeTag in const ['en', 'de']) {
        testWidgets(
            'renders the localized message in neutral missed color '
            '($reason / $localeTag)', (tester) async {
          await pumpMissedMessage(
            tester,
            reason: reason,
            locale: Locale(localeTag),
          );

          final context = tester.element(find.byType(CaptureMissedMessage));
          final l10n = AppLocalizations.of(context);
          final zack = Theme.of(context).extension<ZackColors>()!;

          final expected = switch (reason) {
            MissedReason.permissionDenied => l10n.captureMissedPermissionDenied,
            MissedReason.permissionPermanentlyDenied =>
              l10n.captureMissedPermissionPermanentlyDenied,
          };

          // The matching localized message is shown.
          expect(find.text(expected), findsOneWidget);

          // It is painted in the neutral missed token.
          final text = tester.widget<Text>(find.text(expected));
          expect(text.style?.color, zack.missed);

          // Neutral-color guard (R010): nothing in the subtree uses the
          // alarm-red ColorScheme.error.
          final error = Theme.of(context).colorScheme.error;
          final texts = tester.widgetList<Text>(find.byType(Text));
          for (final t in texts) {
            expect(t.style?.color, isNot(error));
          }
          final icons = tester.widgetList<Icon>(find.byType(Icon));
          for (final i in icons) {
            expect(i.color, isNot(error));
            expect(i.color, zack.missed);
          }
        });
      }
    }

    testWidgets(
        'brightness-locks the neutral token: dark missed differs from light '
        '(MEM015)', (tester) async {
      // Light pump: the resolved color is the light missed primitive.
      await pumpMissedMessage(
        tester,
        reason: MissedReason.permissionDenied,
        locale: const Locale('en'),
      );
      var context = tester.element(find.byType(CaptureMissedMessage));
      final lightMissed =
          Theme.of(context).extension<ZackColors>()!.missed;
      expect(lightMissed, ZackColors.light.missed);
      expect(lightMissed, const Color(0xFFB9B3A4));

      // Dark pump: the resolved color is the dark missed primitive, which is a
      // genuinely different neutral (not an alarm red, not the light value).
      await pumpMissedMessage(
        tester,
        reason: MissedReason.permissionDenied,
        locale: const Locale('en'),
        brightness: Brightness.dark,
      );
      context = tester.element(find.byType(CaptureMissedMessage));
      final darkMissed = Theme.of(context).extension<ZackColors>()!.missed;
      expect(darkMissed, ZackColors.dark.missed);
      expect(darkMissed, const Color(0xFF4A4F3F));
      expect(darkMissed, isNot(lightMissed));

      // The rendered text actually picks up the dark token after the switch.
      final l10n = AppLocalizations.of(context);
      final text =
          tester.widget<Text>(find.text(l10n.captureMissedPermissionDenied));
      expect(text.style?.color, darkMissed);
    });
  });

  group('CaptureScreen missed arm (end-to-end via controller)', () {
    testWidgets(
        'denied capture renders the denied message and offers "take another" '
        '(en)', (tester) async {
      final fake = FakeCameraPlatform(denyWith: FakeDenial.denied);
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('en'), fake: fake);

      final element = tester.element(find.byType(CaptureScreen));
      final container = ProviderScope.containerOf(element);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();
      await tester.pumpAndSettle();

      // The controller resolved the denied branch to missed(reason).
      final state = container.read(captureControllerProvider);
      expect(state, isA<CaptureMissed>());
      expect((state as CaptureMissed).reason, MissedReason.permissionDenied);

      // The matching localized message is on screen; the missed state is no
      // longer a dead end — a "take another" FAB returns the user to idle (the
      // raw Spontan shutter is not shown directly on the missed surface).
      final l10n = AppLocalizations.of(element);
      expect(find.text(l10n.captureMissedPermissionDenied), findsOneWidget);
      expect(find.text(l10n.captureTakeAnother), findsOneWidget);
      expect(find.text(l10n.captureSpontan), findsNothing);
    });

    testWidgets(
        'permanently-denied capture renders the permanent message and offers '
        '"take another" (de)', (tester) async {
      final fake = FakeCameraPlatform(denyWith: FakeDenial.permanentlyDenied);
      addTearDown(() => fake.tempDir.deleteSync(recursive: true));

      await pumpCaptureScreen(tester, locale: const Locale('de'), fake: fake);

      final element = tester.element(find.byType(CaptureScreen));
      final container = ProviderScope.containerOf(element);

      await container
          .read(captureControllerProvider.notifier)
          .captureSequential();
      await tester.pumpAndSettle();

      final state = container.read(captureControllerProvider);
      expect(state, isA<CaptureMissed>());
      expect(
        (state as CaptureMissed).reason,
        MissedReason.permissionPermanentlyDenied,
      );

      final l10n = AppLocalizations.of(element);
      expect(
        find.text(l10n.captureMissedPermissionPermanentlyDenied),
        findsOneWidget,
      );
      // The missed state offers a "take another" FAB back to idle.
      expect(find.text(l10n.captureTakeAnother), findsOneWidget);
    });
  });
}
