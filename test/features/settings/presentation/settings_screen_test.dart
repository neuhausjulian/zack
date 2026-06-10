// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/settings/presentation/settings_screen.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../../storage/data/fake_picked_tree_store.dart';
import '../../storage/data/fake_saf_folder_picker.dart';

/// Pumps [SettingsScreen] over in-memory fakes for the three stores it reads,
/// inside a [ProviderScope] + [MaterialApp] carrying the gen-l10n delegates at
/// a fixed [locale] and the real [AppTheme]. Mirrors the calendar screen's pump
/// helper. Returns the fakes so a test can assert the round-trip writes.
Future<({
  FakeGeoTagPreferenceStore geo,
  FakePickedTreeStore tree,
  FakeSafFolderPicker picker,
})> pumpSettingsScreen(
  WidgetTester tester, {
  required Locale locale,
  FakeGeoTagPreferenceStore? geo,
  FakePickedTreeStore? tree,
  FakeSafFolderPicker? picker,
}) async {
  final geoStore = geo ?? FakeGeoTagPreferenceStore();
  final treeStore = tree ?? FakePickedTreeStore();
  final folderPicker = picker ?? FakeSafFolderPicker();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        geoTagPreferenceStoreProvider.overrideWithValue(geoStore),
        pickedTreeStoreProvider.overrideWithValue(treeStore),
        safFolderPickerProvider.overrideWithValue(folderPicker),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (geo: geoStore, tree: treeStore, picker: folderPicker);
}

void main() {
  group('SettingsScreen', () {
    testWidgets('the geo switch renders off before any interaction (en)',
        (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('en'));

      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isFalse);
    });

    testWidgets('tapping the geo switch flips it and writes true (en)',
        (tester) async {
      final fakes = await pumpSettingsScreen(
        tester,
        locale: const Locale('en'),
      );

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();

      // The fake recorded a true write through the existing store.
      expect(fakes.geo.writes, contains(true));
      // And the switch now reflects the new value.
      final switchTile = tester.widget<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switchTile.value, isTrue);
    });

    testWidgets('tapping pick drives the picker and persists the granted URI',
        (tester) async {
      final fakes = await pumpSettingsScreen(
        tester,
        locale: const Locale('en'),
      );

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);

      // Before picking, the status line shows the not-selected label.
      expect(find.text(l10n.onboardingFolderNotSelectedLabel), findsOneWidget);

      await tester.tap(find.text(l10n.captureFolderPickButton));
      await tester.pumpAndSettle();

      // The picker was launched and its granted URI round-tripped through the
      // existing store.
      expect(fakes.picker.pickCount, 1);
      expect(fakes.tree.uri, 'content://fake/tree');
      // The status line flipped to the selected label.
      expect(find.text(l10n.onboardingFolderSelectedLabel), findsOneWidget);
    });

    testWidgets('renders under de locale too', (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('de'));

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);
      expect(find.text(l10n.settingsScreenTitle), findsOneWidget);
    });
  });
}
