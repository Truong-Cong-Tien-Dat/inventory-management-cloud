import 'package:flutter/material.dart';

import '../core/utils/formatters.dart';

class LocaleProvider extends ChangeNotifier {
  LocaleProvider({Locale initialLocale = viLocale})
    : _locale = _normalize(initialLocale) {
    AppFormatters.setLocale(_intlLocaleFor(_locale));
  }

  static const Locale viLocale = Locale('vi', 'VN');
  static const Locale enLocale = Locale('en', 'US');

  static const List<Locale> supportedLocales = [viLocale, enLocale];

  Locale _locale;

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isEnglish => _locale.languageCode == 'en';
  String get intlLocale => _intlLocaleFor(_locale);

  void setLocale(Locale locale) {
    final normalized = _normalize(locale);
    if (normalized == _locale) return;
    _locale = normalized;
    AppFormatters.setLocale(_intlLocaleFor(_locale));
    notifyListeners();
  }

  void toggleLocale() {
    setLocale(isEnglish ? viLocale : enLocale);
  }

  static Locale _normalize(Locale locale) {
    return locale.languageCode == 'en' ? enLocale : viLocale;
  }

  static String _intlLocaleFor(Locale locale) {
    return locale.languageCode == 'en' ? 'en_US' : 'vi_VN';
  }
}
