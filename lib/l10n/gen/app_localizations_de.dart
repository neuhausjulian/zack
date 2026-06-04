// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Zack';

  @override
  String get placeholderWelcome => 'Willkommen bei Zack';

  @override
  String get captureScreenTitle => 'Aufnahme';

  @override
  String get captureSpontan => 'Spontan';

  @override
  String get capturePreviewBackLabel => 'Vorschau Rückkamera';

  @override
  String get capturePreviewFrontLabel => 'Vorschau Frontkamera';

  @override
  String get captureResultBackLabel => 'Foto Rückkamera';

  @override
  String get captureResultFrontLabel => 'Foto Frontkamera';

  @override
  String get captureMissedPermissionDenied =>
      'Aufnahme verpasst — Kamerazugriff wurde verweigert.';

  @override
  String get captureMissedPermissionPermanentlyDenied =>
      'Aufnahme verpasst — aktiviere den Kamerazugriff in den Systemeinstellungen, um aufzunehmen.';

  @override
  String get captureGeoToggleLabel => 'Standort in Fotos speichern';

  @override
  String get captureFolderPickPrompt =>
      'Wähle einen Ordner zum Speichern deiner Tagebucheinträge.';

  @override
  String get captureFolderPickButton => 'Ordner wählen';

  @override
  String get captureStorageUnreachable =>
      'Verbinde deinen Speicherordner erneut, um weiter zu speichern.';

  @override
  String get captureStorageWriteFailed =>
      'Speichern fehlgeschlagen. Versuche die Aufnahme erneut.';

  @override
  String get captureGeoStripFailed =>
      'Standortdaten konnten nicht entfernt werden, daher wurde das Foto nicht gespeichert.';

  @override
  String get captureTakeAnother => 'Weitere Aufnahme';
}
