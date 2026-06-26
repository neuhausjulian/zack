// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Zack';

  @override
  String get placeholderWelcome => 'Welcome to Zack';

  @override
  String get captureScreenTitle => 'Capture';

  @override
  String get captureSpontan => 'Capture now';

  @override
  String get capturePreviewBackLabel => 'Back camera preview';

  @override
  String get capturePreviewFrontLabel => 'Front camera preview';

  @override
  String get captureResultBackLabel => 'Back photo';

  @override
  String get captureResultFrontLabel => 'Front photo';

  @override
  String get captureMissedPermissionDenied =>
      'Capture missed — camera access was denied.';

  @override
  String get captureMissedPermissionPermanentlyDenied =>
      'Capture missed — enable camera access in system settings to capture.';

  @override
  String get captureGeoToggleLabel => 'Save location in photos';

  @override
  String get captureFolderPickPrompt =>
      'Choose a folder to save your diary entries.';

  @override
  String get captureFolderPickButton => 'Choose folder';

  @override
  String get captureStorageUnreachable =>
      'Reconnect your storage folder to keep saving entries.';

  @override
  String get captureStorageWriteFailed =>
      'Saving failed. Try the capture again.';

  @override
  String get captureGeoStripFailed =>
      'Could not remove location data, so the photo was not saved.';

  @override
  String get captureTakeAnother => 'Take another';

  @override
  String get dailyPromptNotificationTitle => 'Time for today\'s Zack';

  @override
  String get dailyPromptNotificationBody =>
      'Tap to capture this moment before the day slips away.';

  @override
  String get onboardingTitle => 'Welcome';

  @override
  String get onboardingCameraPrompt =>
      'Zack needs your camera to capture each moment, front and back at once.';

  @override
  String get onboardingCameraButton => 'Allow camera';

  @override
  String get onboardingNotificationPrompt =>
      'We\'ll send one gentle daily reminder so a moment never slips by.';

  @override
  String get onboardingNotificationButton => 'Send a test reminder';

  @override
  String get onboardingCaptureStep =>
      'Here\'s the dual view — your back and front camera, side by side.';

  @override
  String get onboardingCaptureButton => 'Try the dual view';

  @override
  String onboardingWindowSummary(String start, String end) {
    return 'Your daily reminder window runs from $start to $end.';
  }

  @override
  String get onboardingPermissionDenied =>
      'No problem — you can enable access later in settings. You can still finish setup.';

  @override
  String get onboardingFinishButton => 'Get started';

  @override
  String get onboardingSettingsHeading => 'Settings';

  @override
  String get onboardingFolderSelectedLabel => 'Storage folder selected';

  @override
  String get onboardingFolderNotSelectedLabel =>
      'No storage folder selected yet';

  @override
  String get calendarScreenTitle => 'Diary';

  @override
  String get calendarDayHasPhotoLabel => 'Day with photo';

  @override
  String get calendarDayNoPhotoLabel => 'No photo';

  @override
  String get calendarDayUnansweredLabel => 'No entry';

  @override
  String get calendarDayUnknownLabel => 'Entry unavailable';

  @override
  String get calendarOpenCaptureLabel => 'Capture now';

  @override
  String get calendarCaptureTooltip => 'Take a spontaneous photo';

  @override
  String get captureCloseLabel => 'Close';

  @override
  String get captureShutterLabel => 'Take photo';

  @override
  String get captureFirstFramePipLabel => 'Captured back photo';

  @override
  String get captureReviewKeepLabel => 'Keep';

  @override
  String get captureReviewDeleteLabel => 'Delete';

  @override
  String get captureReviewRetakeLabel => 'Retake';

  @override
  String get dayDetailCloseLabel => 'Close';

  @override
  String get dayDetailBackLabel => 'Back';

  @override
  String get dayDetailFullscreenLabel => 'View fullscreen';

  @override
  String get dayDetailFlipLabel => 'Swap photos';

  @override
  String get dayDetailNoteHint => 'Add a note';

  @override
  String get dayDetailSaveNoteLabel => 'Save note';

  @override
  String get dayDetailNoteSavedLabel => 'Note saved';

  @override
  String get dayDetailNoteSaveFailedLabel =>
      'Could not save the note. Try again.';

  @override
  String get dayDetailNoPhotoLabel => 'No photo for this day';

  @override
  String get dayDetailMissingFrameLabel => 'Photo unavailable';

  @override
  String get settingsScreenTitle => 'Settings';

  @override
  String get calendarSettingsTooltip => 'Open settings';

  @override
  String get settingsTimeFormatLabel => 'Time format';

  @override
  String get settingsTimeFormatSystem => 'System default';

  @override
  String get settingsTimeFormat24h => '24-hour';

  @override
  String get settingsTimeFormat12h => '12-hour (AM/PM)';

  @override
  String get settingsDateFormatLabel => 'Date format';

  @override
  String get settingsDateFormatSystem => 'System default';

  @override
  String get settingsDateFormatYmd => 'Year-Month-Day';

  @override
  String get settingsDateFormatDmy => 'Day.Month.Year';

  @override
  String get settingsDateFormatMdy => 'Month/Day/Year';

  @override
  String get settingsLanguageLabel => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageGerman => 'German';

  @override
  String get settingsLanguageEnglish => 'English';
}
