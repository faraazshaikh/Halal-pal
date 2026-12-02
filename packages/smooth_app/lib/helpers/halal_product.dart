import 'package:flutter/widgets.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/helpers/halal_checker.dart';

/// The one halal check for a product, so the History list, the scan card and
/// the product page always show the same verdict (halal labels included).
HalalResult checkHalalProduct(Product product, {bool relaxed = false}) =>
    checkHalal(
      ingredientsText: product.ingredientsText,
      additiveNames: product.additives?.names,
      halalCertified: isHalalCertifiedByLabels(product.labelsTags),
      relaxed: relaxed,
    );

/// [checkHalalProduct] with the user's Strict/Relaxed setting. Call it from a
/// build method: the widget rebuilds when the setting changes.
HalalResult watchHalalProduct(BuildContext context, Product product) =>
    checkHalalProduct(
      product,
      relaxed: context.watch<UserPreferences>().halalRelaxed,
    );
