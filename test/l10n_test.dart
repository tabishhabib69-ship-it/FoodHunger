import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_waste_app/core/constants.dart';
import 'package:smart_food_waste_app/core/l10n.dart';
import 'package:smart_food_waste_app/core/l10n_ur.dart';

/// Every user-visible key used in lib/ must have an Urdu entry.
void main() {
  const literal = r"'((?:[^'\\\n]|\\.)*)'";

  String unescape(String s) => s.replaceAll(r"\'", "'").replaceAll(r'\n', '\n');

  test('every translated string has Urdu', () {
    final keys = <String>{};
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('l10n_ur.dart')) continue;
      final s = f.readAsStringSync();
      for (final p in ['$literal\\.trf?\\b', 'ref\\.t\\($literal\\)', "Exception\\($literal\\)"]) {
        keys.addAll(RegExp(p).allMatches(s).map((m) => unescape(m.group(1)!)));
      }
    }
    keys.removeWhere((k) => k.contains(r'$') || RegExp(r'^[A-Z_]+$').hasMatch(k) && k.contains('_'));
    expect(keys.length, greaterThan(200));
    expect(keys.where((k) => !urdu.containsKey(k)).toList(), isEmpty);
  });

  test('list values shown to users have Urdu', () {
    final values = [...mealTypes, ...userTypes, ...awarenessCategories, ...awarenessAudiences, ...reportReasons];
    expect(values.where((k) => !urdu.containsKey(k)).toList(), isEmpty);
  });

  test('notification text with names is translated', () {
    currentLang = 'ur';
    addTearDown(() => currentLang = 'en');
    expect(trNotification('Ali requested Biryani'), 'Ali نے Biryani کی درخواست کی');
    expect(trNotification('New food request'), isNot('New food request'));
  });
}
