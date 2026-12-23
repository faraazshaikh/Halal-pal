import 'package:flutter/widgets.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/helpers/halal_checker.dart';

/// The one halal check for a product, so the History list, the scan card and
/// the product page always show the same verdict (halal labels included).
///
/// It looks at the ingredient list in every language the product has, not just
/// the main one, and at the ingredient names Open Food Facts recognised.
HalalResult checkHalalProduct(Product product, {bool relaxed = false}) {
  final List<HalalIngredient> ingredients = _flatten(product.ingredients)
      .toList(growable: false);
  final Iterable<String> otherTexts =
      product.ingredientsTextInLanguages?.values ?? const <String>[];
  // Everything the verdict depends on, so an edited product is checked again.
  final String key = <String>[
    '$relaxed',
    product.ingredientsText ?? '',
    ...otherTexts,
    ...?product.additives?.names,
    ...?product.labelsTags,
    for (final HalalIngredient i in ingredients) '${i.id}=${i.known}',
  ].join('\n');

  final HalalResult result =
      _cache.remove(key) ??
      checkHalal(
        ingredientsText: product.ingredientsText,
        otherTexts: otherTexts,
        additiveNames: product.additives?.names,
        ingredients: ingredients,
        halalCertified: isHalalCertifiedByLabels(product.labelsTags),
        relaxed: relaxed,
      );
  // Last used goes last; the oldest is dropped.
  _cache[key] = result;
  if (_cache.length > 100) {
    _cache.remove(_cache.keys.first);
  }
  return result;
}

/// The latest results: lists and pages ask for the same product many times.
final Map<String, HalalResult> _cache = <String, HalalResult>{};

/// All ingredients, including those inside others ("sauce (water, wine)").
Iterable<HalalIngredient> _flatten(List<Ingredient>? ingredients) sync* {
  for (final Ingredient ingredient in ingredients ?? const <Ingredient>[]) {
    yield HalalIngredient(
      ingredient.id ?? '',
      known: ingredient.isInTaxonomy ?? false,
    );
    yield* _flatten(ingredient.ingredients);
  }
}

/// [checkHalalProduct] with the user's Strict/Relaxed setting. Call it from a
/// build method: the widget rebuilds when the setting changes.
HalalResult watchHalalProduct(BuildContext context, Product product) =>
    checkHalalProduct(
      product,
      relaxed: context.watch<UserPreferences>().halalRelaxed,
    );
