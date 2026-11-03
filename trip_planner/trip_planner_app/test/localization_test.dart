import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/app/localization/generated/app_localizations_en.dart';
import 'package:trip_planner_app/app/localization/generated/app_localizations_gu.dart';
import 'package:trip_planner_app/app/localization/generated/app_localizations_hi.dart';
import 'package:trip_planner_app/app/localization/locale_provider.dart';

void main() {
  group('Localization Framework Tests', () {
    test('SupportedLocales returns correct display names', () {
      expect(
        SupportedLocales.getDisplayName(SupportedLocales.english),
        'English',
      );
      expect(SupportedLocales.getDisplayName(SupportedLocales.hindi), 'हिन्दी');
      expect(
        SupportedLocales.getDisplayName(SupportedLocales.gujarati),
        'ગુજરાતી',
      );
    });

    test('LocaleNotifier switches locales seamlessly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(localeProvider), const Locale('en'));

      final notifier = container.read(localeProvider.notifier);
      notifier.setLocale(SupportedLocales.hindi);
      expect(container.read(localeProvider), const Locale('hi'));

      notifier.setLanguageCode('gu');
      expect(container.read(localeProvider), const Locale('gu'));

      notifier.setLanguageCode('en');
      expect(container.read(localeProvider), const Locale('en'));
    });

    test('Trilingual strings are properly defined across EN, HI, and GU', () {
      final en = AppLocalizationsEn();
      final hi = AppLocalizationsHi();
      final gu = AppLocalizationsGu();

      // App title
      expect(en.appTitle, 'Bharat Yatra');
      expect(hi.appTitle, 'भारत यात्रा');
      expect(gu.appTitle, 'ભારત યાત્રા');

      // Login title
      expect(en.loginTitle, 'Welcome to Bharat Yatra');
      expect(hi.loginTitle, 'भारत यात्रा में आपका स्वागत है');
      expect(gu.loginTitle, 'ભારત યાત્રામાં આપનું સ્વાગત છે');

      // Google OAuth strings
      expect(en.continueWithGoogle, 'Continue with Google');
      expect(hi.continueWithGoogle, 'Google के साथ आगे बढ़ें');
      expect(gu.continueWithGoogle, 'Google સાથે આગળ વધો');

      // Accessibility strings
      expect(en.elderAccessibility, isNotEmpty);
      expect(hi.elderAccessibility, isNotEmpty);
      expect(gu.elderAccessibility, isNotEmpty);
    });
  });
}
