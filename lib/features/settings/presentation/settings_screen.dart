// Copyright 2026 The Zack Authors.
// SPDX-License-Identifier: Apache-2.0

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zack/core/theme/app_theme.dart';
import 'package:zack/features/settings/domain/date_time_format_choice.dart';
import 'package:zack/features/settings/domain/language_choice.dart';
import 'package:zack/features/settings/presentation/language_override_controller.dart';
import 'package:zack/features/storage/data/date_time_format_preference_store_provider.dart';
import 'package:zack/features/storage/data/geo_tag_preference_store_provider.dart';
import 'package:zack/features/storage/data/picked_tree_store_provider.dart';
import 'package:zack/features/storage/data/saf_folder_picker_provider.dart';
import 'package:zack/l10n/gen/app_localizations.dart';

/// A stable [Key] for the settings screen root, so the composition-root boot
/// test (T03) can assert a completed install can reach `/settings` (mirrors
/// `onboardingScreenKey` at onboarding_screen.dart:23).
const Key settingsScreenKey = ValueKey('settings-screen');

/// The dedicated settings surface (M006): the geo-tag preference toggle and the
/// storage-folder pick, lifted out of onboarding's terminal step into a screen
/// reachable from the calendar home app bar.
///
/// Reads and writes the SAME single-source-of-truth stores onboarding uses
/// ([geoTagPreferenceStoreProvider] / [pickedTreeStoreProvider]) -- no parallel
/// preference path (R009/R006). The geo switch is off by default until the
/// stored value resolves; the folder row shows a calm, never-alarm status line
/// and opens [safFolderPickerProvider] on tap, persisting a non-null grant. All
/// side effects run through providers, so the screen mounts under the VM with
/// the same fakes that prove the storage slices.
class SettingsScreen extends ConsumerStatefulWidget {
  /// Creates the settings screen.
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// Whether a storage folder is currently picked, mirrored into local state so
  /// the status line updates the instant a pick is written without a provider
  /// rebuild. Null until the first read resolves.
  bool? _hasFolder;

  /// The off-by-default geo preference, mirrored locally so flipping the switch
  /// is reflected immediately. Null until the first read resolves.
  bool? _geoEnabled;

  /// The persisted clock-format choice, mirrored locally so changing the
  /// dropdown reflects immediately. Null until the first read resolves.
  TimeFormatChoice? _timeChoice;

  /// The persisted date-format choice, mirrored locally so changing the
  /// dropdown reflects immediately. Null until the first read resolves.
  DateFormatChoice? _dateChoice;

  @override
  void initState() {
    super.initState();
    unawaited(_loadState());
  }

  Future<void> _loadState() async {
    final uri = await ref.read(pickedTreeStoreProvider).readTreeUri();
    final geo = await ref.read(geoTagPreferenceStoreProvider).readGeoEnabled();
    final store = ref.read(dateTimeFormatPreferenceStoreProvider);
    final time = await store.readTimeFormat();
    final date = await store.readDateFormat();
    if (!mounted) {
      return;
    }
    setState(() {
      _hasFolder = uri != null;
      _geoEnabled = geo;
      _timeChoice = time;
      _dateChoice = date;
    });
  }

  Future<void> _setTimeFormat(TimeFormatChoice choice) async {
    await ref
        .read(dateTimeFormatPreferenceStoreProvider)
        .writeTimeFormat(choice);
    if (!mounted) {
      return;
    }
    setState(() => _timeChoice = choice);
  }

  Future<void> _setDateFormat(DateFormatChoice choice) async {
    await ref
        .read(dateTimeFormatPreferenceStoreProvider)
        .writeDateFormat(choice);
    if (!mounted) {
      return;
    }
    setState(() => _dateChoice = choice);
  }

  Future<void> _toggleGeo({required bool enabled}) async {
    await ref
        .read(geoTagPreferenceStoreProvider)
        .writeGeoEnabled(enabled: enabled);
    if (!mounted) {
      return;
    }
    setState(() => _geoEnabled = enabled);
  }

  Future<void> _pickFolder() async {
    final uri = await ref.read(safFolderPickerProvider).pickTree();
    if (uri == null) {
      // Cancelled -- leave the current state unchanged.
      return;
    }
    await ref.read(pickedTreeStoreProvider).writeTreeUri(uri);
    if (!mounted) {
      return;
    }
    setState(() => _hasFolder = true);
  }

  /// The l10n label for each [TimeFormatChoice], used for the dropdown items.
  String _timeFormatLabel(AppLocalizations l10n, TimeFormatChoice choice) =>
      switch (choice) {
        TimeFormatChoice.system => l10n.settingsTimeFormatSystem,
        TimeFormatChoice.hour24 => l10n.settingsTimeFormat24h,
        TimeFormatChoice.hour12 => l10n.settingsTimeFormat12h,
      };

  /// The l10n label for each [DateFormatChoice], used for the dropdown items.
  String _dateFormatLabel(AppLocalizations l10n, DateFormatChoice choice) =>
      switch (choice) {
        DateFormatChoice.system => l10n.settingsDateFormatSystem,
        DateFormatChoice.ymd => l10n.settingsDateFormatYmd,
        DateFormatChoice.dmy => l10n.settingsDateFormatDmy,
        DateFormatChoice.mdy => l10n.settingsDateFormatMdy,
      };

  /// The l10n label for each [LanguageChoice], used for the dropdown items.
  String _languageLabel(AppLocalizations l10n, LanguageChoice choice) =>
      switch (choice) {
        LanguageChoice.system => l10n.settingsLanguageSystem,
        LanguageChoice.german => l10n.settingsLanguageGerman,
        LanguageChoice.english => l10n.settingsLanguageEnglish,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final zack = Theme.of(context).extension<ZackColors>()!;
    final hasFolder = _hasFolder ?? false;

    return Scaffold(
      key: settingsScreenKey,
      appBar: AppBar(title: Text(l10n.settingsScreenTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Off by default until the stored value resolves
            // (R009/FR-36/FR-37).
            SwitchListTile(
              title: Text(l10n.captureGeoToggleLabel),
              value: _geoEnabled ?? false,
              onChanged: (value) => unawaited(_toggleGeo(enabled: value)),
            ),
            // Folder pick: a neutral status line plus the picker button.
            // Picking is optional -- a capture still falls back to the
            // in-capture prompt -- so the not-yet-picked state is calm, never
            // an error (R006).
            ListTile(
              title: Text(
                hasFolder
                    ? l10n.onboardingFolderSelectedLabel
                    : l10n.onboardingFolderNotSelectedLabel,
                style: TextStyle(color: hasFolder ? null : zack.missed),
              ),
              trailing: ElevatedButton(
                onPressed: () => unawaited(_pickFolder()),
                child: Text(l10n.captureFolderPickButton),
              ),
            ),
            // Time format: System (the pre-filled default) / 24-hour / 12-hour.
            // Disabled until the stored choice resolves so the dropdown never
            // shows a wrong selection mid-load (R014).
            ListTile(
              title: Text(l10n.settingsTimeFormatLabel),
              trailing: DropdownButton<TimeFormatChoice>(
                value: _timeChoice,
                onChanged: _timeChoice == null
                    ? null
                    : (choice) {
                        if (choice != null) {
                          unawaited(_setTimeFormat(choice));
                        }
                      },
                items: [
                  for (final choice in TimeFormatChoice.values)
                    DropdownMenuItem<TimeFormatChoice>(
                      value: choice,
                      child: Text(_timeFormatLabel(l10n, choice)),
                    ),
                ],
              ),
            ),
            // Date format: System (the pre-filled default) plus the explicit
            // field orders. Same disabled-until-loaded treatment (R014).
            ListTile(
              title: Text(l10n.settingsDateFormatLabel),
              trailing: DropdownButton<DateFormatChoice>(
                value: _dateChoice,
                onChanged: _dateChoice == null
                    ? null
                    : (choice) {
                        if (choice != null) {
                          unawaited(_setDateFormat(choice));
                        }
                      },
                items: [
                  for (final choice in DateFormatChoice.values)
                    DropdownMenuItem<DateFormatChoice>(
                      value: choice,
                      child: Text(_dateFormatLabel(l10n, choice)),
                    ),
                ],
              ),
            ),
            // Language override: System (follow the device locale, the default)
            // or a forced DE/EN. Unlike the format rows, this watches the
            // provider DIRECTLY (no local mirror) so the dropdown reflects the
            // live override value that MaterialApp.router flips on (R014/FR-38).
            ListTile(
              title: Text(l10n.settingsLanguageLabel),
              trailing: DropdownButton<LanguageChoice>(
                value: LanguageChoiceLocale.fromLocale(
                  ref.watch(languageOverrideProvider),
                ),
                onChanged: (choice) {
                  if (choice != null) {
                    unawaited(
                      ref
                          .read(languageOverrideProvider.notifier)
                          .set(choice.locale),
                    );
                  }
                },
                items: [
                  for (final choice in LanguageChoice.values)
                    DropdownMenuItem<LanguageChoice>(
                      value: choice,
                      child: Text(_languageLabel(l10n, choice)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
