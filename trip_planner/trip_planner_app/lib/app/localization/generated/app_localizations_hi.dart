// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'भारत यात्रा';

  @override
  String get tagLine => 'पवित्र यात्राएं एवं सांस्कृतिक अन्वेषण';

  @override
  String get loginTitle => 'भारत यात्रा में आपका स्वागत है';

  @override
  String get loginSubtitle =>
      'पवित्र तीर्थ सर्किट की योजना बनाने, दर्शन समय जानने और स्थानीय सेवाओं से जुड़ने के लिए साइन इन करें।';

  @override
  String get continueWithGoogle => 'Google के साथ आगे बढ़ें';

  @override
  String get connectingWithGoogle => 'Google से जुड़ रहा है...';

  @override
  String get completeProfileTitle => 'अपनी यात्रा प्रोफाइल पूर्ण करें';

  @override
  String get completeProfileSubtitle =>
      'अपनी पवित्र यात्रा को अनुकूलित करने के लिए कुछ आवश्यक विवरण साझा करें।';

  @override
  String get fullNameLabel => 'पूरा नाम';

  @override
  String get emailLabel => 'ईमेल पता';

  @override
  String get phoneNumberLabel => 'मोबाइल नंबर';

  @override
  String get phoneNumberHint => '10 अंकों का मोबाइल नंबर';

  @override
  String get homeCityLabel => 'गृह नगर / राज्य';

  @override
  String get homeCityHint => 'जैसे: अहमदाबाद, सूरत, मुंबई, जयपुर';

  @override
  String get dietaryPreferenceLabel => 'आहार प्राथमिकता';

  @override
  String get dietGeneral => 'सामान्य';

  @override
  String get dietPureVeg => 'शुद्ध शाकाहारी';

  @override
  String get dietJain => 'जैन (कंदमूल रहित)';

  @override
  String get dietSatvik => 'सात्विक';

  @override
  String get seniorChildrenLabel => 'वरिष्ठ नागरिकों या बच्चों के साथ यात्रा';

  @override
  String get seniorChildrenSubtitle =>
      'हम उड़नखटोला (रोपवे), पालकी/डोली की सुविधा को प्राथमिकता देंगे।';

  @override
  String get saveAndContinueButton => 'सहेजें और यात्रा शुरू करें';

  @override
  String get savingProfile => 'सहेजा जा रहा है...';

  @override
  String get invalidPhoneError =>
      'कृपया मान्य 10 अंकों का भारतीय मोबाइल नंबर दर्ज करें (6-9 से शुरू)';

  @override
  String get invalidCityError => 'कृपया अपना गृह नगर या राज्य दर्ज करें';

  @override
  String get invalidNameError => 'कृपया अपना पूरा नाम दर्ज करें';

  @override
  String get authGenericError => 'प्रमाणीकरण विफल। कृपया अपना नेटवर्क जांचें।';

  @override
  String get homeTab => 'होम';

  @override
  String get exploreTab => 'अन्वेषण';

  @override
  String get plannerTab => 'यात्रा योजनाकार';

  @override
  String get profileTab => 'प्रोफाइल';

  @override
  String welcomeUser(String name) {
    return 'नमस्ते, $name';
  }

  @override
  String get selectLanguage => 'भाषा चुनें';

  @override
  String get english => 'English';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get gujarati => 'ગુજરાતી';

  @override
  String get logout => 'लॉग आउट';

  @override
  String get elderAccessibility => 'वरिष्ठ नागरिकों हेतु मार्गदर्शन';

  @override
  String get ropewayAvailable => 'उड़नखटोला (रोपवे) सेवा उपलब्ध';

  @override
  String stepCountAlert(int count) {
    return 'शिखर तक $count सीढ़ियाँ। डोली/पालकी उपलब्ध है।';
  }

  @override
  String get officialPassBook => 'आधिकारिक ट्रस्ट पोर्टल से बुक करें';

  @override
  String get darshanTimings => 'सत्यापित आरती एवं दर्शन समय';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get loading => 'लोड हो रहा है...';

  @override
  String get emptyState => 'कोई रिकॉर्ड नहीं मिला।';

  @override
  String get searchAttractionsHint => 'मंदिर, दर्शनीय स्थल, झीलें खोजें...';

  @override
  String get allCircuits => 'सभी सर्किट';

  @override
  String get categoryAll => 'सभी';

  @override
  String get categoryTemple => 'मंदिर';

  @override
  String get categoryNature => 'प्रकृति';

  @override
  String get categoryViewpoint => 'दर्शनीय स्थल';

  @override
  String get categoryHeritage => 'विरासत';

  @override
  String get wheelchairAccessible => 'व्हीलचेयर सुलभ';

  @override
  String get doliAvailable => 'डोली / पालकी उपलब्ध';

  @override
  String get dressCodeTitle => 'पोशाक संहिता एवं नियम';

  @override
  String get photographyRules => 'फोटोग्राफी नियम';

  @override
  String get openingHours => 'समय';

  @override
  String get entryFee => 'प्रवेश शुल्क';

  @override
  String get freeEntry => 'निःशुल्क प्रवेश';

  @override
  String get getDirections => 'दिशा-निर्देश';

  @override
  String get viewDetails => 'विवरण देखें';

  @override
  String attractionsCount(int count) {
    return '$count पवित्र स्थल मिले';
  }

  @override
  String get openNow => 'खुला है';

  @override
  String get closed => 'बंद है';
}
