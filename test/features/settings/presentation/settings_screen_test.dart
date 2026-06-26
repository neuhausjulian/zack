// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/language_choice.dart';
import 'package:zack/features/settings/presentation/settings_screen.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/data/language_override_store_provider.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

import '../../storage/data/fake_date_time_format_preference_store.dart';
import '../../storage/data/fake_geo_tag_preference_store.dart';
import '../../storage/data/fake_language_override_store.dart';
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
  FakeDateTimeFormatPreferenceStore fmt,
  FakeLanguageOverrideStore lang,
})> pumpSettingsScreen(
  WidgetTester tester, {
  required Locale locale,
  FakeGeoTagPreferenceStore? geo,
  FakePickedTreeStore? tree,
  FakeSafFolderPicker? picker,
  FakeDateTimeFormatPreferenceStore? fmt,
  FakeLanguageOverrideStore? lang,
}) async {
  final geoStore = geo ?? FakeGeoTagPreferenceStore();
  final treeStore = tree ?? FakePickedTreeStore();
  final folderPicker = picker ?? FakeSafFolderPicker();
  final fmtStore = fmt ?? FakeDateTimeFormatPreferenceStore();
  final langStore = lang ?? FakeLanguageOverrideStore();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        geoTagPreferenceStoreProvider.overrideWithValue(geoStore),
        pickedTreeStoreProvider.overrideWithValue(treeStore),
        safFolderPickerProvider.overrideWithValue(folderPicker),
        dateTimeFormatPreferenceStoreProvider.overrideWithValue(fmtStore),
        languageOverrideStoreProvider.overrideWithValue(langStore),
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
  return (
    geo: geoStore,
    tree: treeStore,
    picker: folderPicker,
    fmt: fmtStore,
    lang: langStore,
  );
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

    testWidgets('both format rows render their titles (en)', (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('en'));

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);
      expect(find.text(l10n.settingsTimeFormatLabel), findsOneWidget);
      expect(find.text(l10n.settingsDateFormatLabel), findsOneWidget);
    });

    testWidgets('both format rows render their titles (de)', (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('de'));

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);
      expect(find.text(l10n.settingsTimeFormatLabel), findsOneWidget);
      expect(find.text(l10n.settingsDateFormatLabel), findsOneWidget);
    });

    testWidgets('selecting 12-hour writes hour12 and reflects it (en)',
        (tester) async {
      final fakes = await pumpSettingsScreen(
        tester,
        locale: const Locale('en'),
      );

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);

      // Open the time-format dropdown and pick the 12-hour option.
      await tester.tap(find.byType(DropdownButton<TimeFormatChoice>));
      await tester.pumpAndSettle();
      // The dropdown menu re-renders the open item, so target the tappable
      // menu entry (the last match is the one in the open overlay).
      await tester.tap(find.text(l10n.settingsTimeFormat12h).last);
      await tester.pumpAndSettle();

      // The fake recorded the persisted choice through the new provider.
      expect(fakes.fmt.timeWrites, contains(TimeFormatChoice.hour12));
      // And the dropdown now reflects the new value.
      final dropdown = tester.widget<DropdownButton<TimeFormatChoice>>(
        find.byType(DropdownButton<TimeFormatChoice>),
      );
      expect(dropdown.value, TimeFormatChoice.hour12);
    });

    testWidgets('selecting a date option writes the matching choice (en)',
        (tester) async {
      final fakes = await pumpSettingsScreen(
        tester,
        locale: const Locale('en'),
      );

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);

      // Open the date-format dropdown and pick the day.month.year option.
      await tester.tap(find.byType(DropdownButton<DateFormatChoice>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsDateFormatDmy).last);
      await tester.pumpAndSettle();

      expect(fakes.fmt.dateWrites, contains(DateFormatChoice.dmy));
      final dropdown = tester.widget<DropdownButton<DateFormatChoice>>(
        find.byType(DropdownButton<DateFormatChoice>),
      );
      expect(dropdown.value, DateFormatChoice.dmy);
    });

    testWidgets('the language label renders in en and de', (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('en'));
      var context = tester.element(find.byType(SettingsScreen));
      expect(
        find.text(AppLocalizations.of(context).settingsLanguageLabel),
        findsOneWidget,
      );

      await pumpSettingsScreen(tester, locale: const Locale('de'));
      context = tester.element(find.byType(SettingsScreen));
      expect(
        find.text(AppLocalizations.of(context).settingsLanguageLabel),
        findsOneWidget,
      );
    });

    testWidgets('the language dropdown defaults to System when store is empty',
        (tester) async {
      await pumpSettingsScreen(tester, locale: const Locale('en'));

      // An empty store resolves to follow-system (null override), so the
      // dropdown sits on the System item.
      final dropdown = tester.widget<DropdownButton<LanguageChoice>>(
        find.byType(DropdownButton<LanguageChoice>),
      );
      expect(dropdown.value, LanguageChoice.system);
    });

    testWidgets('selecting German writes Locale(de) and reflects it (en)',
        (tester) async {
      final fakes = await pumpSettingsScreen(
        tester,
        locale: const Locale('en'),
      );

      final context = tester.element(find.byType(SettingsScreen));
      final l10n = AppLocalizations.of(context);

      // Open the language dropdown and pick the German option.
      await tester.tap(find.byType(DropdownButton<LanguageChoice>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.settingsLanguageGerman).last);
      await tester.pumpAndSettle();

      // The fake recorded the forced locale through the override store.
      expect(fakes.lang.writes, contains(const Locale('de')));
      // The dropdown reads the provider live, so it now reflects German.
      final dropdown = tester.widget<DropdownButton<LanguageChoice>>(
        find.byType(DropdownButton<LanguageChoice>),
      );
      expect(dropdown.value, LanguageChoice.german);
    });
  });
}
