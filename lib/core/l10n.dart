import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n_ur.dart';

/// Current UI language: 'en' or 'ur' (Urdu, RTL).
String currentLang = 'en';

const _prefKey = 'lang';

final langProvider = StateProvider<String>((ref) => currentLang);

/// Call before runApp so the first frame is already in the saved language.
Future<void> loadLanguage() async {
  currentLang = (await SharedPreferences.getInstance()).getString(_prefKey) == 'ur' ? 'ur' : 'en';
}

Future<void> setLanguage(WidgetRef ref, String lang) async {
  currentLang = lang;
  ref.read(langProvider.notifier).state = lang;
  await (await SharedPreferences.getInstance()).setString(_prefKey, lang);
}

/// The English text itself is the key; a missing Urdu entry shows English.
extension TrX on WidgetRef {
  String t(String key) => Strings.of(watch(langProvider), key);
}

extension TrString on String {
  String get tr => Strings.of(currentLang, this);

  /// Placeholders are written as {name}.
  String trf(Map<String, Object> args) {
    var out = tr;
    args.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
    return out;
  }
}

class Strings {
  static String of(String lang, String key) => lang == 'ur' ? (urdu[key] ?? key) : key;
}

/// Notification text is written by the database in English. Fixed sentences are
/// looked up directly; sentences with names in them are matched by pattern.
String trNotification(String text) {
  if (currentLang != 'ur') return text;
  final exact = urdu[text];
  if (exact != null) return exact;
  for (final p in urduPatterns.entries) {
    final m = RegExp('^${p.key}\$', dotAll: true).firstMatch(text);
    if (m == null) continue;
    var out = p.value;
    for (var i = 1; i <= m.groupCount; i++) {
      out = out.replaceAll('{$i}', m.group(i) ?? '');
    }
    return out;
  }
  return text;
}
