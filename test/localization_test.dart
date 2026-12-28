import 'package:carveloom_studio/l10n/lang_bg.dart';
import 'package:carveloom_studio/l10n/lang_en.dart';
import 'package:carveloom_studio/l10n/lang_es.dart';
import 'package:carveloom_studio/l10n/lang_fr.dart';
import 'package:carveloom_studio/l10n/lang_hi.dart';
import 'package:carveloom_studio/l10n/lang_ru.dart';
import 'package:carveloom_studio/l10n/lang_zh.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const maps = <String, Map<String, String>>{
    'en': langEn,
    'bg': langBg,
    'ru': langRu,
    'zh': langZh,
    'hi': langHi,
    'es': langEs,
    'fr': langFr,
  };

  test('all seven languages have identical keys and no empty values', () {
    final expected = langEn.keys.toSet();
    for (final entry in maps.entries) {
      expect(entry.value.keys.toSet(), expected, reason: entry.key);
      expect(
        entry.value.values.where((value) => value.trim().isEmpty),
        isEmpty,
        reason: entry.key,
      );
    }
  });

  test('every language preserves the English placeholders', () {
    final placeholder = RegExp(r'\{[a-z]+\}');
    for (final entry in maps.entries.where((entry) => entry.key != 'en')) {
      for (final key in langEn.keys) {
        final expected = placeholder
            .allMatches(langEn[key]!)
            .map((match) => match.group(0))
            .toList()
          ..sort();
        final actual = placeholder
            .allMatches(entry.value[key]!)
            .map((match) => match.group(0))
            .toList()
          ..sort();
        expect(actual, expected, reason: '${entry.key}/$key');
      }
    }
  });

  test('advertising and privacy promises are present in every language', () {
    for (final entry in maps.entries) {
      expect(entry.value['privacyNoAds'], isNotEmpty);
      expect(entry.value['privacyNoTracking'], isNotEmpty);
      expect(entry.value['privacyNoCollection'], isNotEmpty);
    }
  });
}
