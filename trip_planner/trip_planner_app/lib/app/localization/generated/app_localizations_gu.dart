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
  String get loginTitle => 'ભારત યાત્રામાં આપનું સ્વાગત છે';

  @override
  String get loginSubtitle =>
      'તીર્થ સર્કિટનું આયોજન કરવા, દર્શનના સમય જાણવા અને વિશ્વસનીય સ્થાનિક સેવાઓ સાથે જોડાવા સાઇન ઇન કરો.';

  @override
  String get continueWithGoogle => 'Google સાથે આગળ વધો';

  @override
  String get connectingWithGoogle => 'Google સાથે જોડાઈ રહ્યું છે...';

  @override
  String get completeProfileTitle => 'તમારી યાત્રા પ્રોફાઇલ પૂર્ણ કરો';

  @override
  String get completeProfileSubtitle =>
      'તમારી પવિત્ર યાત્રાને અનુકૂળ બનાવવા માટે કેટલીક જરૂરી વિગતો આપો.';

  @override
  String get fullNameLabel => 'પૂરું નામ';

  @override
  String get emailLabel => 'ઇમેઇલ સરનામું';

  @override
  String get phoneNumberLabel => 'મોબાઇલ નંબર';

  @override
  String get phoneNumberHint => '10 અંકનો મોબાઇલ નંબર';

  @override
  String get homeCityLabel => 'શહેર / રાજ્ય';

  @override
  String get homeCityHint => 'દા.ત. અમદાવાદ, સુરત, મુંબઈ, જયપુર';

  @override
  String get dietaryPreferenceLabel => 'ખોરાકની પસંદગી';

  @override
  String get dietGeneral => 'સામાન્ય';

  @override
  String get dietPureVeg => 'શુદ્ધ શાકાહારી';

  @override
  String get dietJain => 'જૈન (કંદમૂળ રહિત)';

  @override
  String get dietSatvik => 'સાત્વિક';

  @override
  String get seniorChildrenLabel => 'વરિષ્ઠ નાગરિકો અથવા બાળકો સાથે યાત્રા';

  @override
  String get seniorChildrenSubtitle =>
      'અમે ઉડનખટોલા (રોપવે) અને ડોલી/પાલખી સુવિધાઓને પ્રાધાન્ય આપીશું.';

  @override
  String get saveAndContinueButton => 'સાચવો અને યાત્રા શરૂ કરો';

  @override
  String get savingProfile => 'સાચવી રહ્યું છે...';

  @override
  String get invalidPhoneError =>
      'કૃપા કરીને માન્ય 10 અંકનો ભારતીય મોબાઇલ નંબર દાખલ કરો (6-9 થી શરૂ)';

  @override
  String get invalidCityError => 'કૃપા કરીને તમારું શહેર કે રાજ્ય દાખલ કરો';

  @override
  String get invalidNameError => 'કૃપા કરીને તમારું પૂરું નામ દાખલ કરો';

  @override
  String get authGenericError =>
      'પ્રમાણીકરણ નિષ્ફળ. કૃપા કરીને તમારું નેટવર્ક તપાસો.';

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

  @override
  String get searchAttractionsHint => 'મંદિર, જોવાલાયક સ્થળો, તળાવ શોધો...';

  @override
  String get allCircuits => 'બધા સર્કિટ';

  @override
  String get categoryAll => 'બધા';

  @override
  String get categoryTemple => 'મંદિરો';

  @override
  String get categoryNature => 'પ્રકૃતિ';

  @override
  String get categoryViewpoint => 'વ્યૂપોઇન્ટ્સ';

  @override
  String get categoryHeritage => 'વારસો';

  @override
  String get wheelchairAccessible => 'વ્હીલચેર સુલભ';

  @override
  String get doliAvailable => 'ડોલી / પાલખી ઉપલબ્ધ';

  @override
  String get dressCodeTitle => 'પોશાક નિયમ અને માર્ગદર્શિકા';

  @override
  String get photographyRules => 'ફોટોગ્રાફી નિયમો';

  @override
  String get openingHours => 'સમય';

  @override
  String get entryFee => 'પ્રવેશ ફી';

  @override
  String get freeEntry => 'મફત પ્રવેશ';

  @override
  String get getDirections => 'દિશા-નિર્દેશ';

  @override
  String get viewDetails => 'વિગતો જુઓ';

  @override
  String attractionsCount(int count) {
    return '$count પવિત્ર સ્થળો મળ્યા';
  }

  @override
  String get openNow => 'ખુલ્લું છે';

  @override
  String get closed => 'બંધ છે';
}
