// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get welcomeTitle => 'Welcome to Awas Bharat Setu!';

  @override
  String get description => 'Awas Bharat Setu helps estimate cost at early stage of construction, generate a rough sketch of your house and provides AI-backed advisory.';

  @override
  String get selectLanguage => 'Select your language:';

  @override
  String get continueButton => 'Continue';
}
