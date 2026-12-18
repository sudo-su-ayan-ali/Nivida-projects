import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_gu.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('en'),
    Locale('gu'),
    Locale('hi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Bharat Yatra'**
  String get appTitle;

  /// No description provided for @tagLine.
  ///
  /// In en, this message translates to:
  /// **'Sacred Journeys & Cultural Explorations'**
  String get tagLine;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Bharat Yatra'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to plan divine pilgrimage circuits, explore certified darshan timings, and connect with trusted local services.'**
  String get loginSubtitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @connectingWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Connecting with Google...'**
  String get connectingWithGoogle;

  /// No description provided for @completeProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete Your Yatra Profile'**
  String get completeProfileTitle;

  /// No description provided for @completeProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us a few details to customize your sacred journey with certified timings and verified services.'**
  String get completeProfileSubtitle;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @phoneNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get phoneNumberLabel;

  /// No description provided for @phoneNumberHint.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get phoneNumberHint;

  /// No description provided for @homeCityLabel.
  ///
  /// In en, this message translates to:
  /// **'Home City / State'**
  String get homeCityLabel;

  /// No description provided for @homeCityHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ahmedabad, Surat, Mumbai, Jaipur'**
  String get homeCityHint;

  /// No description provided for @dietaryPreferenceLabel.
  ///
  /// In en, this message translates to:
  /// **'Dietary Preference'**
  String get dietaryPreferenceLabel;

  /// No description provided for @dietGeneral.
  ///
  /// In en, this message translates to:
  /// **'General Veg / Non-Veg'**
  String get dietGeneral;

  /// No description provided for @dietPureVeg.
  ///
  /// In en, this message translates to:
  /// **'Pure Vegetarian'**
  String get dietPureVeg;

  /// No description provided for @dietJain.
  ///
  /// In en, this message translates to:
  /// **'Jain (No Root Veg)'**
  String get dietJain;

  /// No description provided for @dietSatvik.
  ///
  /// In en, this message translates to:
  /// **'Satvik (Temple Strict)'**
  String get dietSatvik;

  /// No description provided for @seniorChildrenLabel.
  ///
  /// In en, this message translates to:
  /// **'Traveling with senior citizens or children'**
  String get seniorChildrenLabel;

  /// No description provided for @seniorChildrenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will highlight ropeways (udankhatola), palanquin (doli) porters, and avoid steep staircase climbs.'**
  String get seniorChildrenSubtitle;

  /// No description provided for @saveAndContinueButton.
  ///
  /// In en, this message translates to:
  /// **'Save & Start Yatra'**
  String get saveAndContinueButton;

  /// No description provided for @savingProfile.
  ///
  /// In en, this message translates to:
  /// **'Saving Profile...'**
  String get savingProfile;

  /// No description provided for @invalidPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10-digit Indian mobile number (starts with 6-9)'**
  String get invalidPhoneError;

  /// No description provided for @invalidCityError.
  ///
  /// In en, this message translates to:
  /// **'Please enter your home city or state'**
  String get invalidCityError;

  /// No description provided for @invalidNameError.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get invalidNameError;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Authentication failed. Please check your connection and try again.'**
  String get authGenericError;

  /// No description provided for @homeTab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get homeTab;

  /// No description provided for @exploreTab.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get exploreTab;

  /// No description provided for @plannerTab.
  ///
  /// In en, this message translates to:
  /// **'Yatra Planner'**
  String get plannerTab;

  /// No description provided for @profileTab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTab;

  /// No description provided for @welcomeUser.
  ///
  /// In en, this message translates to:
  /// **'Namaste, {name}'**
  String welcomeUser(String name);

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get selectLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'हिन्दी'**
  String get hindi;

  /// No description provided for @gujarati.
  ///
  /// In en, this message translates to:
  /// **'ગુજરાતી'**
  String get gujarati;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get logout;

  /// No description provided for @elderAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Elder & Senior-Citizen Guidance'**
  String get elderAccessibility;

  /// No description provided for @ropewayAvailable.
  ///
  /// In en, this message translates to:
  /// **'Ropeway (Udankhatola) Operational'**
  String get ropewayAvailable;

  /// No description provided for @stepCountAlert.
  ///
  /// In en, this message translates to:
  /// **'{count} steps to summit. Doli/Palanquin available.'**
  String stepCountAlert(int count);

  /// No description provided for @officialPassBook.
  ///
  /// In en, this message translates to:
  /// **'Book via Official Trust Portal'**
  String get officialPassBook;

  /// No description provided for @darshanTimings.
  ///
  /// In en, this message translates to:
  /// **'Verified Aarti & Darshan Schedule'**
  String get darshanTimings;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @emptyState.
  ///
  /// In en, this message translates to:
  /// **'No records found.'**
  String get emptyState;

  /// No description provided for @searchAttractionsHint.
  ///
  /// In en, this message translates to:
  /// **'Search temples, viewpoints, lakes...'**
  String get searchAttractionsHint;

  /// No description provided for @allCircuits.
  ///
  /// In en, this message translates to:
  /// **'All Circuits'**
  String get allCircuits;

  /// No description provided for @categoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get categoryAll;

  /// No description provided for @categoryTemple.
  ///
  /// In en, this message translates to:
  /// **'Temples'**
  String get categoryTemple;

  /// No description provided for @categoryNature.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get categoryNature;

  /// No description provided for @categoryViewpoint.
  ///
  /// In en, this message translates to:
  /// **'Viewpoints'**
  String get categoryViewpoint;

  /// No description provided for @categoryHeritage.
  ///
  /// In en, this message translates to:
  /// **'Heritage'**
  String get categoryHeritage;

  /// No description provided for @wheelchairAccessible.
  ///
  /// In en, this message translates to:
  /// **'Wheelchair Accessible'**
  String get wheelchairAccessible;

  /// No description provided for @doliAvailable.
  ///
  /// In en, this message translates to:
  /// **'Doli / Palanquin Available'**
  String get doliAvailable;

  /// No description provided for @dressCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Dress Code & Guidelines'**
  String get dressCodeTitle;

  /// No description provided for @photographyRules.
  ///
  /// In en, this message translates to:
  /// **'Photography Rules'**
  String get photographyRules;

  /// No description provided for @openingHours.
  ///
  /// In en, this message translates to:
  /// **'Timings'**
  String get openingHours;

  /// No description provided for @entryFee.
  ///
  /// In en, this message translates to:
  /// **'Entry Fee'**
  String get entryFee;

  /// No description provided for @freeEntry.
  ///
  /// In en, this message translates to:
  /// **'Free Entry'**
  String get freeEntry;

  /// No description provided for @getDirections.
  ///
  /// In en, this message translates to:
  /// **'Get Directions'**
  String get getDirections;

  /// No description provided for @viewDetails.
  ///
  /// In en, this message translates to:
  /// **'View Details'**
  String get viewDetails;

  /// No description provided for @attractionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} sacred places found'**
  String attractionsCount(int count);

  /// No description provided for @openNow.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openNow;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;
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
      <String>['en', 'gu', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'gu':
      return AppLocalizationsGu();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
