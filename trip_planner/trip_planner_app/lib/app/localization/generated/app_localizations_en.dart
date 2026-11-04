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
  String get loginTitle => 'Welcome to Bharat Yatra';

  @override
  String get loginSubtitle =>
      'Sign in to plan divine pilgrimage circuits, explore certified darshan timings, and connect with trusted local services.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get connectingWithGoogle => 'Connecting with Google...';

  @override
  String get completeProfileTitle => 'Complete Your Yatra Profile';

  @override
  String get completeProfileSubtitle =>
      'Tell us a few details to customize your sacred journey with certified timings and verified services.';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get phoneNumberLabel => 'Mobile Number';

  @override
  String get phoneNumberHint => '10-digit mobile number';

  @override
  String get homeCityLabel => 'Home City / State';

  @override
  String get homeCityHint => 'e.g. Ahmedabad, Surat, Mumbai, Jaipur';

  @override
  String get dietaryPreferenceLabel => 'Dietary Preference';

  @override
  String get dietGeneral => 'General Veg / Non-Veg';

  @override
  String get dietPureVeg => 'Pure Vegetarian';

  @override
  String get dietJain => 'Jain (No Root Veg)';

  @override
  String get dietSatvik => 'Satvik (Temple Strict)';

  @override
  String get seniorChildrenLabel =>
      'Traveling with senior citizens or children';

  @override
  String get seniorChildrenSubtitle =>
      'We will highlight ropeways (udankhatola), palanquin (doli) porters, and avoid steep staircase climbs.';

  @override
  String get saveAndContinueButton => 'Save & Start Yatra';

  @override
  String get savingProfile => 'Saving Profile...';

  @override
  String get invalidPhoneError =>
      'Please enter a valid 10-digit Indian mobile number (starts with 6-9)';

  @override
  String get invalidCityError => 'Please enter your home city or state';

  @override
  String get invalidNameError => 'Please enter your full name';

  @override
  String get authGenericError =>
      'Authentication failed. Please check your connection and try again.';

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

  @override
  String get searchAttractionsHint => 'Search temples, viewpoints, lakes...';

  @override
  String get allCircuits => 'All Circuits';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryTemple => 'Temples';

  @override
  String get categoryNature => 'Nature';

  @override
  String get categoryViewpoint => 'Viewpoints';

  @override
  String get categoryHeritage => 'Heritage';

  @override
  String get wheelchairAccessible => 'Wheelchair Accessible';

  @override
  String get doliAvailable => 'Doli / Palanquin Available';

  @override
  String get dressCodeTitle => 'Dress Code & Guidelines';

  @override
  String get photographyRules => 'Photography Rules';

  @override
  String get openingHours => 'Timings';

  @override
  String get entryFee => 'Entry Fee';

  @override
  String get freeEntry => 'Free Entry';

  @override
  String get getDirections => 'Get Directions';

  @override
  String get viewDetails => 'View Details';

  @override
  String attractionsCount(int count) {
    return '$count sacred places found';
  }

  @override
  String get openNow => 'Open';

  @override
  String get closed => 'Closed';
}
