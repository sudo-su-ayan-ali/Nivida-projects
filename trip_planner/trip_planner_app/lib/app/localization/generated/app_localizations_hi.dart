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
  String get loginTitle => 'मोबाइल से प्रवेश करें';

  @override
  String get loginSubtitle =>
      'सुरक्षित ओटीपी प्राप्त करने के लिए अपना भारतीय मोबाइल नंबर दर्ज करें';

  @override
  String get phoneNumberLabel => 'मोबाइल नंबर';

  @override
  String get phoneNumberHint => '10 अंकों का मोबाइल नंबर';

  @override
  String get sendOtpButton => 'ओटीपी भेजें';

  @override
  String get sendingOtp => 'ओटीपी भेजा जा रहा है...';

  @override
  String get enterOtpTitle => 'मोबाइल नंबर सत्यापित करें';

  @override
  String enterOtpSubtitle(String phone) {
    return '$phone पर भेजा गया 6 अंकों का सत्यापन कोड दर्ज करें';
  }

  @override
  String get verifyOtpButton => 'सत्यापित करें और आगे बढ़ें';

  @override
  String get verifyingOtp => 'सत्यापन किया जा रहा है...';

  @override
  String get resendOtpPrompt => 'कोड प्राप्त नहीं हुआ?';

  @override
  String resendOtpIn(int seconds) {
    return '$seconds सेकंड में पुन: भेजें';
  }

  @override
  String get resendOtpAction => 'पुन: कोड भेजें';

  @override
  String get invalidPhoneError =>
      'कृपया मान्य 10 अंकों का भारतीय मोबाइल नंबर दर्ज करें (6-9 से शुरू)';

  @override
  String get invalidOtpError => 'कृपया मान्य 6 अंकों का ओटीपी दर्ज करें';

  @override
  String get authGenericError =>
      'प्रमाणीकरण विफल। कृपया अपना नेटवर्क जांचें और पुनः प्रयास करें।';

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
}
