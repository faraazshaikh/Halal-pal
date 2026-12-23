import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smooth_app/helpers/halal_checker.dart';

/// The most important test of the app: no known name of pork, alcohol, gelatin
/// or blood, in any language, may ever come out as fine.
void main() {
  final Map<String, dynamic> groups =
      (jsonDecode(
            File('test/helpers/data/halal_official_names.json')
                .readAsStringSync(),
          ) as Map<String, dynamic>)['groups']
          as Map<String, dynamic>;

  Iterable<(String, String, String)> names() sync* {
    for (final MapEntry<String, dynamic> group in groups.entries) {
      final Map<String, dynamic> byLanguage =
          group.value as Map<String, dynamic>;
      for (final MapEntry<String, dynamic> language in byLanguage.entries) {
        for (final dynamic name in language.value as List<dynamic>) {
          yield (group.key, language.key, name as String);
        }
      }
    }
  }

  test('the list of names is there', () {
    expect(names().length, greaterThan(3000));
  });

  test('no name in any language is shown as fine, Strict or Relaxed', () {
    final List<String> wrong = <String>[
      for (final (String group, String language, String name) in names())
        for (final bool relaxed in <bool>[false, true])
          if (checkHalal(ingredientsText: name, relaxed: relaxed).verdict ==
              HalalVerdict.clear)
            '$group [$language] $name (relaxed: $relaxed)',
    ];
    expect(wrong, isEmpty);
  });

  test('every English name is haram inside an ordinary list', () {
    // Doubtful, not haram: the source or the kind of meat is a real question.
    const Set<String> doubtful = <String>{
      'ethanol',
      'sausage meat',
      'beef gelatin',
      'beef gelatine',
      'bovine gelatin',
      'bovine gelatine',
      'fish gelatin',
      'fish gelatine',
    };
    final List<String> wrong = <String>[
      for (final (String group, String language, String name) in names())
        if (language == 'en')
          if (checkHalal(
                ingredientsText: 'Sugar, salt, $name, water, wheat flour',
              ).verdict !=
              (doubtful.contains(name.toLowerCase())
                  ? HalalVerdict.mushbooh
                  : HalalVerdict.haram))
            '$group $name',
    ];
    expect(wrong, isEmpty);
  });

  test('a recognised foreign list is judged by its official names', () {
    HalalVerdict verdict(List<HalalIngredient> ingredients) => checkHalal(
      ingredientsText: 'xyz abc, qwe',
      ingredients: ingredients,
    ).verdict;

    const HalalIngredient sugar = HalalIngredient('en:sugar', known: true);
    expect(verdict(<HalalIngredient>[sugar]), HalalVerdict.clear);
    expect(
      verdict(const <HalalIngredient>[
        sugar,
        HalalIngredient('en:pork-fat', known: true),
      ]),
      HalalVerdict.haram,
    );
    expect(
      verdict(const <HalalIngredient>[
        sugar,
        HalalIngredient('de:xyz', known: false),
      ]),
      HalalVerdict.unreadable,
    );
  });
}
