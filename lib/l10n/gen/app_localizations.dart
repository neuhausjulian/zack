import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
  ];

  /// The application's brand name. Intentionally identical across all locales (it is a proper noun); used for the OS task/window title and the screen's accessibility label.
  ///
  /// In en, this message translates to:
  /// **'Zack'**
  String get appTitle;

  /// Foundation welcome string shown on the placeholder screen. Diverges between DE and EN to prove locale switching resolves real translated strings via gen-l10n, not just the shared brand word.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Zack'**
  String get placeholderWelcome;

  /// AppBar/screen title for the /capture dual-camera screen.
  ///
  /// In en, this message translates to:
  /// **'Capture'**
  String get captureScreenTitle;

  /// Label for the Spontan shutter button (FR-23) that runs the sequential dual capture. Intentionally diverges EN ('Capture now') vs DE ('Spontan') so the locale-resolution proof in T04 asserts a real translated string, not a shared word (MEM017).
  ///
  /// In en, this message translates to:
  /// **'Capture now'**
  String get captureSpontan;

  /// Accessibility/Semantics label for the live back-camera preview slot on the capture screen.
  ///
  /// In en, this message translates to:
  /// **'Back camera preview'**
  String get capturePreviewBackLabel;

  /// Accessibility/Semantics label for the front-camera preview slot on the capture screen.
  ///
  /// In en, this message translates to:
  /// **'Front camera preview'**
  String get capturePreviewFrontLabel;

  /// Accessibility/Semantics label for the captured back-camera result image shown side by side after capture.
  ///
  /// In en, this message translates to:
  /// **'Back photo'**
  String get captureResultBackLabel;

  /// Accessibility/Semantics label for the captured front-camera result image shown side by side after capture.
  ///
  /// In en, this message translates to:
  /// **'Front photo'**
  String get captureResultFrontLabel;

  /// Neutral, non-alarming missed message shown when a one-off camera permission denial causes a capture to resolve to missed. Must stay factual and neutral (color.state.missed / ZackColors.missed), never alarm-styled or red.
  ///
  /// In en, this message translates to:
  /// **'Capture missed — camera access was denied.'**
  String get captureMissedPermissionDenied;

  /// Neutral missed message shown when camera permission is permanently denied; guides the user to system settings (text only, no button). Must stay neutral, never alarm-styled or red.
  ///
  /// In en, this message translates to:
  /// **'Capture missed — enable camera access in system settings to capture.'**
  String get captureMissedPermissionPermanentlyDenied;

  /// Label for the off-by-default geo-tag toggle on the capture screen (R009/FR-36/FR-37). When on, the captured photo keeps its embedded location; when off (the default), the GPS strip path runs.
  ///
  /// In en, this message translates to:
  /// **'Save location in photos'**
  String get captureGeoToggleLabel;

  /// Guided prompt shown the first time a capture needs to persist but no storage folder has been picked yet. Calm and instructional, never an error — the first persist is gated on a folder pick (R010 neutral treatment).
  ///
  /// In en, this message translates to:
  /// **'Choose a folder to save your diary entries.'**
  String get captureFolderPickPrompt;

  /// Label for the button that opens the SAF folder picker from the guided folder-pick prompt.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get captureFolderPickButton;

  /// Neutral, recoverable state shown when the previously picked storage folder is no longer reachable (e.g. removed SD card, revoked grant). Must stay neutral (R010 treatment), never alarm-styled or red.
  ///
  /// In en, this message translates to:
  /// **'Reconnect your storage folder to keep saving entries.'**
  String get captureStorageUnreachable;

  /// Neutral, recoverable state shown when a write to the storage folder failed. Must stay neutral (R010 treatment), never alarm-styled or red.
  ///
  /// In en, this message translates to:
  /// **'Saving failed. Try the capture again.'**
  String get captureStorageWriteFailed;

  /// Neutral, recoverable state shown when stripping location data from the photo failed; the photo was intentionally not saved rather than leak location. Must stay neutral (R010 treatment), never alarm-styled or red.
  ///
  /// In en, this message translates to:
  /// **'Could not remove location data, so the photo was not saved.'**
  String get captureGeoStripFailed;

  /// Label for the affordance shown on the captured-result and saved-confirmation states that returns the screen to idle so the user can start a fresh capture. Without it the result/saved view has no path back and the screen is stuck on the confirmation.
  ///
  /// In en, this message translates to:
  /// **'Take another'**
  String get captureTakeAnother;

  /// Title of the once-a-day local notification (S02/D020) that reminds the user to capture their diary entry. Tapping it opens /capture. Diverges EN ('Time for today's Zack') vs DE ('Dein Zack wartet') so the gen-l10n DE!=EN proof asserts a real translation, not a shared word (R004/MEM017).
  ///
  /// In en, this message translates to:
  /// **'Time for today\'s Zack'**
  String get dailyPromptNotificationTitle;

  /// Body of the once-a-day local notification (S02/D020). Calm, inviting, never alarm-styled. Diverges EN vs DE so the gen-l10n DE!=EN proof asserts a real translation (R004/MEM017).
  ///
  /// In en, this message translates to:
  /// **'Tap to capture this moment before the day slips away.'**
  String get dailyPromptNotificationBody;

  /// Title of the first-run onboarding flow (R013). Diverges EN ('Welcome') vs DE ('Willkommen') so the gen-l10n DE!=EN proof asserts a real translated string, not a shared word (MEM017).
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get onboardingTitle;

  /// Per-step prompt asking the user to grant camera permission during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Zack needs your camera to capture each moment, front and back at once.'**
  String get onboardingCameraPrompt;

  /// Label for the button that requests camera permission during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Allow camera'**
  String get onboardingCameraButton;

  /// Per-step prompt explaining the notification permission and test notification during onboarding.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send one gentle daily reminder so a moment never slips by.'**
  String get onboardingNotificationPrompt;

  /// Label for the button that fires the one-off test notification during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Send a test reminder'**
  String get onboardingNotificationButton;

  /// Prompt for the discarded test-capture step that demonstrates the dual-camera layout during onboarding. The captured frames are discarded, not saved.
  ///
  /// In en, this message translates to:
  /// **'Here\'s the dual view — your back and front camera, side by side.'**
  String get onboardingCaptureStep;

  /// Label for the button that runs the discarded demonstration capture during onboarding.
  ///
  /// In en, this message translates to:
  /// **'Try the dual view'**
  String get onboardingCaptureButton;

  /// Summary line shown during onboarding stating the surfaced default reminder window (09:00-22:00). The start and end placeholders are plain time strings.
  ///
  /// In en, this message translates to:
  /// **'Your daily reminder window runs from {start} to {end}.'**
  String onboardingWindowSummary(String start, String end);

  /// Neutral, non-alarming message shown during onboarding when a camera or notification permission is denied. Mirrors the captureMissedPermissionDenied tone — factual and calm, never alarm-styled or red. The finish button stays enabled (R010 treatment).
  ///
  /// In en, this message translates to:
  /// **'No problem — you can enable access later in settings. You can still finish setup.'**
  String get onboardingPermissionDenied;

  /// Label for the finish button that completes onboarding and navigates to the capture screen.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingFinishButton;

  /// Heading for the settings block on the onboarding summary step that gathers the geo-tag preference and the storage folder (moved out of the capture screen in M005, since there is no dedicated settings section yet).
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get onboardingSettingsHeading;

  /// Neutral confirmation shown on the onboarding settings block once a storage folder has been picked. Factual, never alarm-styled.
  ///
  /// In en, this message translates to:
  /// **'Storage folder selected'**
  String get onboardingFolderSelectedLabel;

  /// Neutral status shown on the onboarding settings block when no storage folder has been picked yet; picking is optional here because a capture still falls back to the in-capture folder prompt. Never alarm-styled or blaming.
  ///
  /// In en, this message translates to:
  /// **'No storage folder selected yet'**
  String get onboardingFolderNotSelectedLabel;

  /// AppBar/screen title for the / month-grid calendar home surface (S03). Diverges EN ('Diary') vs DE ('Tagebuch') intentionally — this is the boot-proof key whose DE!=EN difference the S03 boot-from-/ test asserts to prove locale resolution (R004/MEM017).
  ///
  /// In en, this message translates to:
  /// **'Diary'**
  String get calendarScreenTitle;

  /// Neutral Semantics label for a calendar day cell in DayState.hasPhoto (the entry.json parsed with a real back+front capture). Tone is neutral and factual, never failure or blame (see DayState doc).
  ///
  /// In en, this message translates to:
  /// **'Day with photo'**
  String get calendarDayHasPhotoLabel;

  /// Neutral Semantics label for a calendar day cell in DayState.noPhoto (a day folder with no valid capture). Neutral, not a failure state — an empty day is simply an empty day (see DayState doc).
  ///
  /// In en, this message translates to:
  /// **'No photo'**
  String get calendarDayNoPhotoLabel;

  /// Neutral Semantics label for a calendar day cell in DayState.unanswered (a scheduled prompt that rolled over unanswered). Neutral, never blaming — a missed prompt is not the user's fault (see DayState doc).
  ///
  /// In en, this message translates to:
  /// **'No entry'**
  String get calendarDayUnansweredLabel;

  /// Neutral Semantics label for a calendar day cell in DayState.unknown (the entry.json could not be parsed/corrupt). Rendered neutrally rather than as an error so one bad day never blanks the grid; an unparseable record is not the user's fault (see DayState doc).
  ///
  /// In en, this message translates to:
  /// **'Entry unavailable'**
  String get calendarDayUnknownLabel;

  /// Label for the capture affordance on the calendar app bar that keeps /capture reachable from the home surface (S03 boot reachability). Mirrors the captureSpontan wording but kept as a distinct key so the calendar affordance can diverge from the shutter button independently.
  ///
  /// In en, this message translates to:
  /// **'Capture now'**
  String get calendarOpenCaptureLabel;

  /// Tooltip for the camera button in the calendar app bar that opens the capture screen for a spontaneous photo. Fuller than calendarOpenCaptureLabel, since the camera button now replaces the in-screen shutter as the primary entry point to capture (DE: 'Spontan ein Foto machen').
  ///
  /// In en, this message translates to:
  /// **'Take a spontaneous photo'**
  String get calendarCaptureTooltip;

  /// Accessibility/tooltip label for the X close button in the top corner of the capture screen that returns to the calendar home surface.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get captureCloseLabel;

  /// Accessibility label for the circular shutter button at the bottom of the capture screen that runs the dual-camera capture. Replaces the former extended 'Spontan' shutter as a centered round camera-icon button.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get captureShutterLabel;

  /// Accessibility label for the picture-in-picture thumbnail of the already-captured back frame shown in the corner while the live front preview fills the screen during the interactive two-step capture (M005 UAT round 3).
  ///
  /// In en, this message translates to:
  /// **'Captured back photo'**
  String get captureFirstFramePipLabel;

  /// Label for the primary review action that keeps the just-captured pair (it is already saved) and returns to the capture screen idle state (M005 UAT round 3).
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get captureReviewKeepLabel;

  /// Label for the review action that deletes the just-captured pair from disk (both photos + entry.json) and returns to idle (M005 UAT round 3).
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get captureReviewDeleteLabel;

  /// Label for the review action that deletes the just-captured pair from disk and restarts a fresh two-step capture (M005 UAT round 3).
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get captureReviewRetakeLabel;

  /// Accessibility/tooltip label for the X close button on the day-detail screen (S04) that returns to the calendar home surface. Reused as the close affordance inside the fullscreen photo view.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dayDetailCloseLabel;

  /// Accessibility/tooltip label for the back arrow in the top-left of the day-detail screen app bar that returns to the calendar.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get dayDetailBackLabel;

  /// Accessibility/tooltip label for the fullscreen button in the top-right of the day-detail screen app bar (has-photo days), which opens the frames in an immersive fullscreen view.
  ///
  /// In en, this message translates to:
  /// **'View fullscreen'**
  String get dayDetailFullscreenLabel;

  /// Accessibility label for the picture-in-picture inset affordance on the day-detail flip-card (S04); tapping the inset swaps which lens's frame is shown large.
  ///
  /// In en, this message translates to:
  /// **'Swap photos'**
  String get dayDetailFlipLabel;

  /// Hint text shown in the empty note editor TextField on the day-detail screen (S04), inviting the user to add a free-text note for the day.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get dayDetailNoteHint;

  /// Label for the button that saves the edited note back through the EntryReader write seam on the day-detail screen (S04).
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get dayDetailSaveNoteLabel;

  /// Neutral confirmation shown after a note is successfully written back through the seam on the day-detail screen (S04).
  ///
  /// In en, this message translates to:
  /// **'Note saved'**
  String get dayDetailNoteSavedLabel;

  /// Neutral, recoverable state shown when writing the note back through the seam failed on the day-detail screen (S04). Must stay neutral (R010 treatment, ZackColors.missed tone), never alarm-styled or red — mirrors captureStorageWriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the note. Try again.'**
  String get dayDetailNoteSaveFailedLabel;

  /// Neutral panel message shown on the day-detail screen (S04) when the day has no photo (no-photo / unanswered / unknown state); the note editor stays available below it. Never a failure or blame state.
  ///
  /// In en, this message translates to:
  /// **'No photo for this day'**
  String get dayDetailNoPhotoLabel;

  /// Neutral Semantics label for the missing-frame placeholder shown on the day-detail flip-card (S04) when a lens's frame bytes are null (missing/unreadable). Never alarm-styled — a missing frame is rendered as a calm placeholder, not an error.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get dayDetailMissingFrameLabel;

  /// App-bar title for the dedicated Settings screen (M006/S01) reached from the calendar home. Kept distinct from onboardingSettingsHeading so the screen title can diverge from the onboarding sub-heading later (DE: 'Einstellungen').
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsScreenTitle;

  /// Tooltip for the settings button in the calendar app bar that opens the Settings screen (M006/S01); mirrors the calendarCaptureTooltip @-description style (DE: 'Einstellungen oeffnen').
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get calendarSettingsTooltip;

  /// Row title for the time-format chooser on the Settings screen (M006/S02). Lets the user pick whether rendered times use a 24-hour or 12-hour AM/PM clock, or follow the device default (DE: 'Zeitformat').
  ///
  /// In en, this message translates to:
  /// **'Time format'**
  String get settingsTimeFormatLabel;

  /// Option label for the time-format chooser meaning the rendered clock follows the device's 24h/AM-PM setting (TimeFormatChoice.system). The pre-filled selection on a fresh install (DE: 'Systemstandard').
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsTimeFormatSystem;

  /// Option label for the time-format chooser forcing a 24-hour clock regardless of the device default (TimeFormatChoice.hour24; e.g. 13:05) (DE: '24-Stunden').
  ///
  /// In en, this message translates to:
  /// **'24-hour'**
  String get settingsTimeFormat24h;

  /// Option label for the time-format chooser forcing a 12-hour AM/PM clock regardless of the device default (TimeFormatChoice.hour12; e.g. 1:05 PM) (DE: '12-Stunden (AM/PM)').
  ///
  /// In en, this message translates to:
  /// **'12-hour (AM/PM)'**
  String get settingsTimeFormat12h;

  /// Row title for the date-format chooser on the Settings screen (M006/S02). Lets the user pick the field order for rendered dates, or follow the locale default (DE: 'Datumsformat').
  ///
  /// In en, this message translates to:
  /// **'Date format'**
  String get settingsDateFormatLabel;

  /// Option label for the date-format chooser meaning rendered dates follow the active locale's default medium-date pattern (DateFormatChoice.system). The pre-filled selection on a fresh install (DE: 'Systemstandard').
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsDateFormatSystem;

  /// Option label for the date-format chooser forcing a year-month-day field order regardless of locale (DateFormatChoice.ymd; e.g. 2026-06-10) (DE: 'Jahr-Monat-Tag').
  ///
  /// In en, this message translates to:
  /// **'Year-Month-Day'**
  String get settingsDateFormatYmd;

  /// Option label for the date-format chooser forcing a day-month-year field order regardless of locale (DateFormatChoice.dmy; e.g. 10.06.2026) (DE: 'Tag.Monat.Jahr').
  ///
  /// In en, this message translates to:
  /// **'Day.Month.Year'**
  String get settingsDateFormatDmy;

  /// Option label for the date-format chooser forcing a month-day-year field order regardless of locale (DateFormatChoice.mdy; e.g. 06/10/2026) (DE: 'Monat/Tag/Jahr').
  ///
  /// In en, this message translates to:
  /// **'Month/Day/Year'**
  String get settingsDateFormatMdy;

  /// Row title for the in-app language override chooser on the Settings screen (M006/S03). Lets the user force DE or EN strings regardless of the device locale, or follow the system default (DE: 'Sprache').
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageLabel;

  /// Option label for the language chooser meaning the UI follows the device locale (LanguageChoice.system). The pre-filled selection on a fresh install (DE: 'Systemstandard').
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// Option label for the language chooser forcing German strings regardless of the device locale (LanguageChoice.german) (DE: 'Deutsch').
  ///
  /// In en, this message translates to:
  /// **'German'**
  String get settingsLanguageGerman;

  /// Option label for the language chooser forcing English strings regardless of the device locale (LanguageChoice.english) (DE: 'Englisch').
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
