// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Bharat Yatra';

  @override
  String get tagLine => 'Sacred Journeys & Cultural Explorations';

  @override
  String get loginTitle => 'Sign In with Mobile';

  @override
  String get loginSubtitle =>
      'Enter your Indian mobile number to receive a secure OTP';

  @override
  String get phoneNumberLabel => 'Mobile Number';

  @override
  String get phoneNumberHint => '10-digit mobile number';

  @override
  String get sendOtpButton => 'Send OTP';

  @override
  String get sendingOtp => 'Sending OTP...';

  @override
  String get enterOtpTitle => 'Verify Mobile Number';

  @override
  String enterOtpSubtitle(String phone) {
    return 'Enter the 6-digit verification code sent to $phone';
  }

  @override
  String get verifyOtpButton => 'Verify & Continue';

  @override
  String get verifyingOtp => 'Verifying OTP...';

  @override
  String get resendOtpPrompt => 'Didn\'t receive the code?';

  @override
  String resendOtpIn(int seconds) {
    return 'Resend OTP in ${seconds}s';
  }

  @override
  String get resendOtpAction => 'Resend Code';

  @override
  String get invalidPhoneError =>
      'Please enter a valid 10-digit Indian mobile number (starts with 6-9)';

  @override
  String get invalidOtpError => 'Please enter a valid 6-digit OTP code';

  @override
  String get authGenericError =>
      'Authentication failed. Please check your network and try again.';

  @override
  String get homeTab => 'Home';

  @override
  String get exploreTab => 'Explore';

  @override
  String get plannerTab => 'Yatra Planner';

  @override
  String get profileTab => 'Profile';

  @override
  String welcomeUser(String name) {
    return 'Namaste, $name';
  }

  @override
  String get selectLanguage => 'Choose Language';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get gujarati => 'ગુજરાતી';

  @override
  String get logout => 'Sign Out';

  @override
  String get elderAccessibility => 'Elder & Senior-Citizen Guidance';

  @override
  String get ropewayAvailable => 'Ropeway (Udankhatola) Operational';

  @override
  String stepCountAlert(int count) {
    return '$count steps to summit. Doli/Palanquin available.';
  }

  @override
  String get officialPassBook => 'Book via Official Trust Portal';

  @override
  String get darshanTimings => 'Verified Aarti & Darshan Schedule';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading...';

  @override
  String get emptyState => 'No records found.';
}
