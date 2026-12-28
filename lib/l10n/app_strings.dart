import 'package:flutter/widgets.dart';

import 'lang_bg.dart';
import 'lang_en.dart';
import 'lang_es.dart';
import 'lang_fr.dart';
import 'lang_hi.dart';
import 'lang_ru.dart';
import 'lang_zh.dart';

class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('bg'),
    Locale('ru'),
    Locale('zh'),
    Locale('hi'),
    Locale('es'),
    Locale('fr'),
  ];

  static const Map<String, String> languageNames = {
    'en': 'English',
    'bg': 'Български',
    'ru': 'Русский',
    'zh': '中文',
    'hi': 'हिन्दी',
    'es': 'Español',
    'fr': 'Français',
  };

  static const Map<String, Map<String, String>> _maps = {
    'en': langEn,
    'bg': langBg,
    'ru': langRu,
    'zh': langZh,
    'hi': langHi,
    'es': langEs,
    'fr': langFr,
  };

  String t(String key, {Map<String, Object?> args = const {}}) {
    var value =
        _maps[locale.languageCode]?[key] ?? langEn[key] ?? key;
    for (final entry in args.entries) {
      value = value.replaceAll('{${entry.key}}', '${entry.value}');
    }
    return value;
  }
}

extension AppStringsContext on BuildContext {
  AppStrings get s => AppStrings(Localizations.localeOf(this));
}
