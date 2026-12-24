import 'package:flutter_test/flutter_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:smooth_app/helpers/halal_checker.dart';
import 'package:smooth_app/helpers/halal_product.dart';
import 'package:smooth_app/pages/product/halal_card.dart';

void main() {
  HalalVerdict verdictOf(String? text, {List<String>? additives}) =>
      checkHalal(ingredientsText: text, additiveNames: additives).verdict;

  group('checkHalal', () {
    test('no ingredient information is unknown', () {
      expect(verdictOf(null), HalalVerdict.unknown);
      expect(verdictOf('   '), HalalVerdict.unknown);
    });

    test('plain vegetarian ingredients are clear', () {
      expect(
        verdictOf('Wheat flour, sugar, palm oil, salt, citric acid'),
        HalalVerdict.clear,
      );
    });

    test('pork derivatives are haram', () {
      expect(verdictOf('Wheat flour, pork fat, salt'), HalalVerdict.haram);
      expect(verdictOf('Gelatin (pork)'), HalalVerdict.haram);
      expect(verdictOf('Water, ham, spices'), HalalVerdict.haram);
    });

    test('keywords match whole words only', () {
      expect(
        verdictOf('Wheat crumbs, pigment, ginger, portobello mushrooms'),
        HalalVerdict.clear,
      );
    });

    test('alcohol is haram, but alcohol-free and wine vinegar are not', () {
      expect(verdictOf('Water, alcohol, sugar'), HalalVerdict.haram);
      expect(
        verdictOf('Water, sugar, alcohol free flavour'),
        HalalVerdict.clear,
      );
      expect(verdictOf('Salad, white wine vinegar'), HalalVerdict.clear);
    });

    test('carmine and E120 are haram', () {
      expect(verdictOf('Sugar, colour (carmine)'), HalalVerdict.haram);
      expect(verdictOf('Sugar, colour (E120)'), HalalVerdict.haram);
      expect(
        verdictOf('Sugar', additives: <String>['E120 - Carmine']),
        HalalVerdict.haram,
      );
    });

    test('gelatin with no source is haram, with a source is mushbooh', () {
      expect(verdictOf('Sugar, gelatin'), HalalVerdict.haram);
      expect(verdictOf('Sugar, gelatine (bovine)'), HalalVerdict.mushbooh);
      expect(verdictOf('Sugar, fish gelatin'), HalalVerdict.mushbooh);
    });

    test('source-dependent E-numbers are mushbooh', () {
      expect(verdictOf('Flour, emulsifier (E471)'), HalalVerdict.mushbooh);
      expect(verdictOf('Flour, emulsifier (e 472a)'), HalalVerdict.mushbooh);
      expect(
        verdictOf('Flour', additives: <String>['E631 - Disodium inosinate']),
        HalalVerdict.mushbooh,
      );
    });

    test('haram always wins over mushbooh', () {
      final HalalResult result = checkHalal(
        ingredientsText: 'Flour, E471, pork fat',
      );
      expect(result.verdict, HalalVerdict.haram);
      expect(result.findings.first.verdict, HalalVerdict.haram);
    });
  });

  group('stronger checks', () {
    test('plain flavouring is mushbooh (the Snackrite bag)', () {
      expect(
        verdictOf('Potato, vegetable oil, salt, flavouring'),
        HalalVerdict.mushbooh,
      );
      expect(verdictOf('Sugar, flavourings'), HalalVerdict.mushbooh);
      expect(verdictOf('Sugar, flavor'), HalalVerdict.mushbooh);
    });

    test('natural flavouring is listed once', () {
      final HalalResult result = checkHalal(
        ingredientsText: 'Sugar, natural flavouring',
      );
      expect(result.verdict, HalalVerdict.mushbooh);
      expect(result.findings, hasLength(1));
    });

    test('alcohol-free or halal flavouring is not flagged', () {
      expect(verdictOf('Sugar, alcohol-free flavouring'), HalalVerdict.clear);
      expect(verdictOf('Sugar, halal flavouring'), HalalVerdict.clear);
      expect(verdictOf('Sugar, flavour enhancer (E621)'), HalalVerdict.clear);
    });

    test('blood and hog products are haram', () {
      expect(verdictOf('Water, blood plasma'), HalalVerdict.haram);
      expect(verdictOf('Hog casings, salt'), HalalVerdict.haram);
      expect(verdictOf('Porcine gelatin'), HalalVerdict.haram);
      expect(verdictOf('Sugar, blood orange juice'), HalalVerdict.clear);
    });

    test('meat is mushbooh unless halal is stated', () {
      expect(verdictOf('Chicken, salt'), HalalVerdict.mushbooh);
      expect(verdictOf('Halal chicken, salt'), HalalVerdict.clear);
      expect(verdictOf('Beef (halal), water'), HalalVerdict.clear);
      expect(verdictOf('Goat milk, sugar'), HalalVerdict.clear);
      // "chicken flavour" holds no chicken: only the flavouring is flagged.
      final HalalResult flavoured = checkHalal(
        ingredientsText: 'Potato, chicken flavour',
      );
      expect(
        flavoured.findings.any((HalalFinding f) => f.term == 'chicken'),
        isFalse,
      );
    });

    test('plant source next to a doubtful ingredient clears it', () {
      expect(verdictOf('Flour, microbial rennet'), HalalVerdict.clear);
      expect(verdictOf('Flour, soya lecithin'), HalalVerdict.clear);
      expect(verdictOf('Flour, lecithin (sunflower)'), HalalVerdict.clear);
      expect(verdictOf('Flour, vegetable glycerine'), HalalVerdict.clear);
    });

    test('a nearby unrelated word does not clear it', () {
      expect(verdictOf('Glycerin, palm oil'), HalalVerdict.mushbooh);
      expect(verdictOf('Lecithin, soy sauce'), HalalVerdict.mushbooh);
      expect(verdictOf('Rennet, vegetable oil'), HalalVerdict.mushbooh);
    });

    test('new wine and bone-char E-numbers are mushbooh', () {
      expect(verdictOf('Sugar (E153)'), HalalVerdict.mushbooh);
      expect(verdictOf('Acid (E334)'), HalalVerdict.mushbooh);
    });

    test('halal certified skips source checks but never haram ones', () {
      expect(
        checkHalal(
          ingredientsText: 'Sugar, flavouring, gelatin',
          halalCertified: true,
        ).verdict,
        HalalVerdict.clear,
      );
      expect(
        checkHalal(
          ingredientsText: 'Sugar, pork fat',
          halalCertified: true,
        ).verdict,
        HalalVerdict.haram,
      );
    });

    test('halal labels are recognised', () {
      expect(isHalalCertifiedByLabels(<String>['en:halal']), isTrue);
      expect(isHalalCertifiedByLabels(<String>['en:non-halal']), isFalse);
      expect(isHalalCertifiedByLabels(<String>['en:organic']), isFalse);
      expect(isHalalCertifiedByLabels(null), isFalse);
    });
  });

  group('relaxed mode', () {
    HalalResult relaxed(String text) =>
        checkHalal(ingredientsText: text, relaxed: true);

    test('low-concern doubtful items stop counting but are still listed', () {
      final HalalResult r = relaxed('Sugar, emulsifier (E471), soya lecithin');
      expect(r.verdict, HalalVerdict.clear);
      expect(r.findings.map((HalalFinding f) => f.term), contains('E471'));
      expect(r.findings.every((HalalFinding f) => !f.counted), isTrue);
      expect(
        checkHalal(ingredientsText: 'Sugar, emulsifier (E471)').verdict,
        HalalVerdict.mushbooh,
      );
    });

    test('wine tartrates, shellac and whey are relaxed', () {
      expect(relaxed('Acid (E334)').verdict, HalalVerdict.clear);
      expect(relaxed('Sugar, glaze (E904)').verdict, HalalVerdict.clear);
      expect(relaxed('Milk, whey powder').verdict, HalalVerdict.clear);
    });

    test('meat, gelatin, enzymes, flavouring and alcohol still count', () {
      expect(relaxed('Chicken, salt').verdict, HalalVerdict.mushbooh);
      expect(relaxed('Sugar, flavouring').verdict, HalalVerdict.mushbooh);
      expect(relaxed('Cheese (rennet)').verdict, HalalVerdict.mushbooh);
      expect(relaxed('Bread (L-cysteine)').verdict, HalalVerdict.mushbooh);
      expect(relaxed('Vanilla extract').verdict, HalalVerdict.mushbooh);
      expect(relaxed('Sugar, gelatin').verdict, HalalVerdict.haram);
    });

    test('haram is never relaxed', () {
      expect(relaxed('Pork fat, E471').verdict, HalalVerdict.haram);
      expect(relaxed('Sugar, wine').verdict, HalalVerdict.haram);
    });

    test('counted findings come before ones not counted', () {
      final HalalResult r = relaxed('E471, chicken');
      expect(r.verdict, HalalVerdict.mushbooh);
      expect(r.findings.first.counted, isTrue);
      expect(r.findings.last.counted, isFalse);
    });
  });

  group('checkHalalProduct', () {
    test('uses the halal label, so every screen shows the same verdict', () {
      final Product product = Product(
        barcode: '123',
        ingredientsText: 'Sugar, flavouring, gelatin',
        labelsTags: <String>['en:halal'],
      );
      expect(checkHalalProduct(product).verdict, HalalVerdict.clear);
      expect(
        checkHalalProduct(Product(barcode: '1', ingredientsText: 'E471'))
            .verdict,
        HalalVerdict.mushbooh,
      );
      expect(
        checkHalalProduct(
          Product(barcode: '1', ingredientsText: 'E471'),
          relaxed: true,
        ).verdict,
        HalalVerdict.clear,
      );
    });
  });

  // Findings of the audit of 23 December 2026.
  group('lists the app cannot read are never fine', () {
    test('other languages', () {
      for (final String text in <String>[
        'Schweinefleisch, Speck, Salz, Gewürze',
        'Viande de porc (85%), eau, sel, dextrose',
        'Mięso wieprzowe 90%, sól, przyprawy',
        'Carne de cerdo, sal',
        'Zucker, Glukosesirup, Speisegelatine',
        'لحم خنزير، ملح',
        'सूअर का मांस, नमक',
      ]) {
        expect(verdictOf(text), HalalVerdict.haram, reason: text);
      }
      for (final String text in <String>[
        'Zucker, Weizenmehl, Salz',
        'Lactosérum en poudre, sucre',
        'carbonate de calcium',
        'Woda, cukier, sól',
      ]) {
        expect(verdictOf(text), HalalVerdict.unreadable, reason: text);
      }
    });

    test('text that is not an ingredient list', () {
      for (final String text in <String>['see pack', 'unknown']) {
        expect(verdictOf(text), HalalVerdict.unreadable, reason: text);
      }
      for (final String text in <String>['.', '-', '12345', 'N/A']) {
        expect(verdictOf(text), HalalVerdict.unknown, reason: text);
      }
      // Additives alone do not make a list.
      expect(
        verdictOf(null, additives: <String>['E330']),
        HalalVerdict.unknown,
      );
    });

    test('Relaxed does not turn an unread list green', () {
      final HalalResult r = checkHalal(
        ingredientsText: 'Zucker, Weizenmehl, E471',
        relaxed: true,
      );
      expect(r.verdict, HalalVerdict.unreadable);
      expect(r.fullyRead, isFalse);
    });

    test('an English text decides when there is one', () {
      expect(
        checkHalal(
          ingredientsText: 'Zucker, Salz',
          otherTexts: <String>['Sugar, salt'],
        ).verdict,
        HalalVerdict.clear,
      );
      expect(
        checkHalal(
          ingredientsText: 'Sugar, salt',
          otherTexts: <String>['Sucre, porc'],
        ).verdict,
        HalalVerdict.haram,
      );
    });

    test('ordinary English lists are read', () {
      for (final String text in <String>[
        'Water',
        'Quinoa',
        'Medjool dates',
        'Whole Grain Oats (100%)',
        // ignore: no_adjacent_strings_in_list
        'Tomatoes (34%), Water, Sugar, Spirit Vinegar, Modified Cornflour, '
            'Salt, Spice Extracts, Herb Extract',
        'Chickpeas, water, salt, tahini, garlic, lemon juice',
        'Basmati rice, turmeric, cumin seeds, green chillies',
      ]) {
        expect(verdictOf(text), HalalVerdict.clear, reason: text);
      }
    });
  });

  group('context of a word', () {
    test('plurals and more names', () {
      for (final String text in <String>[
        'Colour: carmines, sugar',
        'Red wines, sugar',
        'Cooked hams, water',
        'Black pudding, salt',
        'Gin, sugar',
        'Port, sugar',
        'Dry cider, sugar',
        'Prosecco, sugar',
        'Mortadella, salt',
        'Gelatins, sugar',
      ]) {
        expect(verdictOf(text), HalalVerdict.haram, reason: text);
      }
      for (final String text in <String>[
        'Mono- and di-glycerides of fatty acids, flour',
        'Milk, salt, enzymes',
        'Parmesan, salt',
        'Sausages, salt',
        'Goose fat, salt',
        'Emulsifiers: lecithins, sugar',
      ]) {
        expect(verdictOf(text), HalalVerdict.mushbooh, reason: text);
      }
    });

    test('"not halal" is not "halal"', () {
      expect(verdictOf('Chicken (not halal), salt'), HalalVerdict.haram);
      expect(verdictOf('Beef (non-halal), salt'), HalalVerdict.haram);
      expect(verdictOf('Beef 50%, halal chicken 50%'), HalalVerdict.mushbooh);
      expect(verdictOf('Halal meat (beef, lamb), salt'), HalalVerdict.clear);
    });

    test('only the same ingredient can state the source', () {
      expect(
        verdictOf('Sugar, vegetable oil, gelatin, citric acid'),
        HalalVerdict.haram,
      );
      expect(
        verdictOf('Gelatin, plant concentrates, sugar'),
        HalalVerdict.haram,
      );
      expect(verdictOf('Collagen, fish oil'), HalalVerdict.mushbooh);
    });

    test('things that are not there are not flagged', () {
      for (final String text in <String>[
        'Sherry vinegar, salt',
        'Champagne vinegar, salt',
        'Sugar, contains no pork',
        'Sugar, no alcohol',
        'Sugar, alcohol: 0%',
        'Sugar, gelatin free',
        'Sugar alcohol (xylitol), water',
        'Vegetarian bacon bits (soya), salt',
        'Apricots from Turkey',
        'Wheat flour, salt. e 120 g',
      ]) {
        expect(verdictOf(text), HalalVerdict.clear, reason: text);
      }
      expect(verdictOf('Turkey ham, salt'), HalalVerdict.mushbooh);
      expect(verdictOf('White wine and vinegar'), HalalVerdict.haram);
    });

    test('cheese is doubtful unless the rennet is stated', () {
      expect(verdictOf('Cheese (milk), salt'), HalalVerdict.mushbooh);
      expect(
        verdictOf('Cheese (milk, microbial rennet), salt'),
        HalalVerdict.clear,
      );
    });
  });

  group('E-numbers', () {
    test('are read in all the usual spellings', () {
      expect(verdictOf('Sugar, E428'), HalalVerdict.haram);
      expect(verdictOf('Sugar, colour INS 120'), HalalVerdict.haram);
      expect(verdictOf('Sugar, colour (120)'), HalalVerdict.haram);
      expect(verdictOf('Sugar, E120(ii)'), HalalVerdict.haram);
      expect(verdictOf('Flour, emulsifiers (322, 471)'), HalalVerdict.mushbooh);
      expect(verdictOf('Flour, E472(e)'), HalalVerdict.mushbooh);
      expect(verdictOf('Flour, E472'), HalalVerdict.mushbooh);
    });

    test('added by the database do not overrule the label', () {
      expect(
        verdictOf('Sugar, soya lecithin', additives: <String>['E322', 'E322i']),
        HalalVerdict.clear,
      );
      expect(
        verdictOf('Sugar, salt', additives: <String>['E322']),
        HalalVerdict.mushbooh,
      );
    });
  });

  test('soya lecithin is fine in other languages too (Nutella)', () {
    final HalalResult r = checkHalal(
      ingredientsText:
          'Sucre, huile de palme, lait écrémé en poudre, cacao maigre, '
          'émulsifiants: lécithines [SOJA], vanilline',
      additiveNames: <String>['E322', 'E322i'],
      ingredients: const <HalalIngredient>[
        HalalIngredient('en:sugar', known: true),
        HalalIngredient('en:emulsifier', known: true),
        HalalIngredient('en:e322', known: true),
        HalalIngredient('en:soya-lecithin', known: true),
      ],
    );
    expect(r.verdict, HalalVerdict.clear);
    expect(
      checkHalal(
        ingredientsText: 'Zucker, Emulgator: Lecithine',
        additiveNames: <String>['E322'],
      ).verdict,
      HalalVerdict.mushbooh,
    );
    expect(verdictOf('Sugar, E322 (soya lecithin)'), HalalVerdict.clear);
  });

  group('labels and wording', () {
    test('a label that denies halal never counts', () {
      for (final String tag in <String>[
        'fr:pas-halal',
        'de:nicht-halal',
        'fr:sans-halal',
        'en:not-suitable-for-halal-diets',
        'en:halal-not-certified',
      ]) {
        expect(isHalalCertifiedByLabels(<String>[tag]), isFalse, reason: tag);
        expect(
          isHalalCertifiedByLabels(<String>['en:halal', tag]),
          isFalse,
          reason: tag,
        );
      }
    });

    test('"Halal" is only shown for a halal label', () {
      final HalalResult plain = checkHalal(ingredientsText: 'Sugar, salt');
      final HalalResult certified = checkHalal(
        ingredientsText: 'Sugar, salt',
        halalCertified: true,
      );
      final HalalResult unread = checkHalal(ingredientsText: 'Zucker, Salz');
      expect(HalalStyle.of(plain).label, 'No haram found');
      expect(HalalStyle.of(certified).label, 'Halal');
      expect(HalalStyle.of(unread).label, "Can't read this list");
      expect(
        HalalStyle.of(unread).color,
        HalalStyle.ofVerdict(HalalVerdict.unknown).color,
      );
    });

    test('Relaxed covers every spelling of its items', () {
      for (final String text in <String>[
        'Flour, mono- and diglycerides of fatty acids',
        'Flour, mono and di-glycerides',
        "Sugar, confectioner's glaze",
        'Cheese, salt',
      ]) {
        final HalalResult r = checkHalal(ingredientsText: text, relaxed: true);
        expect(r.verdict, HalalVerdict.clear, reason: text);
      }
    });
  });
}
