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

  @override
  String get dailyPromptNotificationTitle => 'Dein Zack wartet';

  @override
  String get dailyPromptNotificationBody =>
      'Tippe, um diesen Moment festzuhalten, bevor der Tag vergeht.';

  @override
  String get onboardingTitle => 'Willkommen';

  @override
  String get onboardingCameraPrompt =>
      'Zack braucht deine Kamera, um jeden Moment festzuhalten — vorne und hinten zugleich.';

  @override
  String get onboardingCameraButton => 'Kamera erlauben';

  @override
  String get onboardingNotificationPrompt =>
      'Wir senden eine sanfte tägliche Erinnerung, damit dir kein Moment entgeht.';

  @override
  String get onboardingNotificationButton => 'Testerinnerung senden';

  @override
  String get onboardingCaptureStep =>
      'Hier die Doppelansicht — deine Rück- und Frontkamera nebeneinander.';

  @override
  String get onboardingCaptureButton => 'Doppelansicht testen';

  @override
  String onboardingWindowSummary(String start, String end) {
    return 'Dein tägliches Erinnerungsfenster läuft von $start bis $end.';
  }

  @override
  String get onboardingPermissionDenied =>
      'Kein Problem — du kannst den Zugriff später in den Einstellungen aktivieren. Du kannst die Einrichtung trotzdem abschließen.';

  @override
  String get onboardingFinishButton => 'Los geht\'s';

  @override
  String get onboardingSettingsHeading => 'Einstellungen';

  @override
  String get onboardingFolderSelectedLabel => 'Speicherordner ausgewählt';

  @override
  String get onboardingFolderNotSelectedLabel =>
      'Noch kein Speicherordner ausgewählt';

  @override
  String get calendarScreenTitle => 'Tagebuch';

  @override
  String get calendarDayHasPhotoLabel => 'Tag mit Foto';

  @override
  String get calendarDayNoPhotoLabel => 'Kein Foto';

  @override
  String get calendarDayUnansweredLabel => 'Kein Eintrag';

  @override
  String get calendarDayUnknownLabel => 'Eintrag nicht verfügbar';

  @override
  String get calendarOpenCaptureLabel => 'Spontan';

  @override
  String get calendarCaptureTooltip => 'Spontan ein Foto machen';

  @override
  String get captureCloseLabel => 'Schliessen';

  @override
  String get captureShutterLabel => 'Foto aufnehmen';

  @override
  String get captureFirstFramePipLabel => 'Aufgenommenes Rückfoto';

  @override
  String get captureReviewKeepLabel => 'Behalten';

  @override
  String get captureReviewDeleteLabel => 'Löschen';

  @override
  String get captureReviewRetakeLabel => 'Wiederholen';

  @override
  String get dayDetailCloseLabel => 'Schliessen';

  @override
  String get dayDetailBackLabel => 'Zurück';

  @override
  String get dayDetailFullscreenLabel => 'Vollbild anzeigen';

  @override
  String get dayDetailFlipLabel => 'Fotos tauschen';

  @override
  String get dayDetailNoteHint => 'Notiz hinzufügen';

  @override
  String get dayDetailSaveNoteLabel => 'Notiz speichern';

  @override
  String get dayDetailNoteSavedLabel => 'Notiz gespeichert';

  @override
  String get dayDetailNoteSaveFailedLabel =>
      'Notiz konnte nicht gespeichert werden. Erneut versuchen.';

  @override
  String get dayDetailNoPhotoLabel => 'Kein Foto für diesen Tag';

  @override
  String get dayDetailMissingFrameLabel => 'Foto nicht verfügbar';

  @override
  String get settingsScreenTitle => 'Einstellungen';

  @override
  String get calendarSettingsTooltip => 'Einstellungen öffnen';

  @override
  String get settingsTimeFormatLabel => 'Zeitformat';

  @override
  String get settingsTimeFormatSystem => 'Systemstandard';

  @override
  String get settingsTimeFormat24h => '24-Stunden';

  @override
  String get settingsTimeFormat12h => '12-Stunden (AM/PM)';

  @override
  String get settingsDateFormatLabel => 'Datumsformat';

  @override
  String get settingsDateFormatSystem => 'Systemstandard';

  @override
  String get settingsDateFormatYmd => 'Jahr-Monat-Tag';

  @override
  String get settingsDateFormatDmy => 'Tag.Monat.Jahr';

  @override
  String get settingsDateFormatMdy => 'Monat/Tag/Jahr';

  @override
  String get settingsLanguageLabel => 'Sprache';

  @override
  String get settingsLanguageSystem => 'Systemstandard';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageEnglish => 'Englisch';
}
