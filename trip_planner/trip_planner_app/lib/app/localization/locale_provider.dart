import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Supported locales in Bharat Yatra.
class SupportedLocales {
  static const Locale english = Locale('en');
  static const Locale hindi = Locale('hi');
  static const Locale gujarati = Locale('gu');

  static const List<Locale> all = [english, hindi, gujarati];

  static String getDisplayName(Locale locale) {
    switch (locale.languageCode) {
      case 'hi':
        return 'हिन्दी';
      case 'gu':
        return 'ગુજરાતી';
      case 'en':
      default:
        return 'English';
    }
  }
}

/// Modern Riverpod 3.x Notifier for reactive runtime language switching.
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    return SupportedLocales.english;
  }

  void setLocale(Locale newLocale) {
    if (SupportedLocales.all.contains(newLocale)) {
      state = newLocale;
    }
  }

  void setLanguageCode(String languageCode) {
    switch (languageCode) {
      case 'hi':
        state = SupportedLocales.hindi;
        break;
      case 'gu':
        state = SupportedLocales.gujarati;
        break;
      case 'en':
      default:
        state = SupportedLocales.english;
        break;
    }
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
