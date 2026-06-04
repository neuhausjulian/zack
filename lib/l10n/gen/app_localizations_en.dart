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
}
