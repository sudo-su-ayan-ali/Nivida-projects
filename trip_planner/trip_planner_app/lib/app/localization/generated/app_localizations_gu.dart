// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Gujarati (`gu`).
class AppLocalizationsGu extends AppLocalizations {
  AppLocalizationsGu([String locale = 'gu']) : super(locale);

  @override
  String get appTitle => 'ભારત યાત્રા';

  @override
  String get tagLine => 'પવિત્ર યાત્રાઓ અને સાંસ્કૃતિક પરિભ્રમણ';

  @override
  String get loginTitle => 'મોબાઇલ દ્વારા સાઇન ઇન કરો';

  @override
  String get loginSubtitle =>
      'સુરક્ષિત ઓટીપી મેળવવા માટે તમારો ભારતીય મોબાઇલ નંબર દાખલ કરો';

  @override
  String get phoneNumberLabel => 'મોબાઇલ નંબર';

  @override
  String get phoneNumberHint => '10 અંકનો મોબાઇલ નંબર';

  @override
  String get sendOtpButton => 'ઓટીપી મોકલો';

  @override
  String get sendingOtp => 'ઓટીપી મોકલાઈ રહ્યો છે...';

  @override
  String get enterOtpTitle => 'મોબાઇલ નંબર ચકાસો';

  @override
  String enterOtpSubtitle(String phone) {
    return '$phone પર મોકલેલો 6 અંકનો ચકાસણી કોડ દાખલ કરો';
  }

  @override
  String get verifyOtpButton => 'ચકાસો અને આગળ વધો';

  @override
  String get verifyingOtp => 'ચકાસણી ચાલુ છે...';

  @override
  String get resendOtpPrompt => 'કોડ મળ્યો નથી?';

  @override
  String resendOtpIn(int seconds) {
    return '$seconds સેકન્ડમાં ફરી મોકલો';
  }

  @override
  String get resendOtpAction => 'ફરી કોડ મોકલો';

  @override
  String get invalidPhoneError =>
      'કૃપા કરીને માન્ય 10 અંકનો ભારતીય મોબાઇલ નંબર દાખલ કરો (6-9 થી શરૂ)';

  @override
  String get invalidOtpError => 'કૃપા કરીને માન્ય 6 અંકનો ઓટીપી કોડ દાખલ કરો';

  @override
  String get authGenericError =>
      'પ્રમાણીકરણ નિષ્ફળ. કૃપા કરીને તમારું નેટવર્ક તપાસો અને ફરી પ્રયાસ કરો.';

  @override
  String get homeTab => 'હોમ';

  @override
  String get exploreTab => 'શોધો';

  @override
  String get plannerTab => 'યાત્રા આયોજક';

  @override
  String get profileTab => 'પ્રોફાઇલ';

  @override
  String welcomeUser(String name) {
    return 'નમસ્તે, $name';
  }

  @override
  String get selectLanguage => 'ભાષા પસંદ કરો';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get gujarati => 'ગુજરાતી';

  @override
  String get logout => 'સાઇન આઉટ';

  @override
  String get elderAccessibility => 'વરિષ્ઠ નાગરિકો માટે માર્ગદર્શન';

  @override
  String get ropewayAvailable => 'ઉડનખટોલા (રોપવે) ઉપલબ્ધ';

  @override
  String stepCountAlert(int count) {
    return 'શિખર સુધી $count પગથિયાં. ડોલી/પાલખી ઉપલબ્ધ છે.';
  }

  @override
  String get officialPassBook => 'સત્તાવાર ટ્રસ્ટ પોર્ટલ દ્વારા બુક કરો';

  @override
  String get darshanTimings => 'ચકાસાયેલ આરતી અને દર્શન સમયપત્રક';

  @override
  String get retry => 'ફરી પ્રયાસ કરો';

  @override
  String get loading => 'લોડ થઈ રહ્યું છે...';

  @override
  String get emptyState => 'કોઈ રેકોર્ડ મળ્યો નથી.';
}
