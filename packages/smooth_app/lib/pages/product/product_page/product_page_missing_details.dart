import 'package:flutter/material.dart';
import 'package:smooth_app/data_models/fetched_product.dart';
import 'package:smooth_app/generic_lib/buttons/smooth_simple_button.dart';
import 'package:smooth_app/generic_lib/design_constants.dart';
import 'package:smooth_app/l10n/app_localizations.dart';

/// Takes the place of the tabs of the product page while their content is
/// missing. It is not stored for a product that was only seen in a list.
///
/// The verdict above it does not need the tabs, so it never waits for them:
/// it is there without internet, or when Open Food Facts does not answer.
class ProductPageMissingDetails extends StatelessWidget {
  const ProductPageMissingDetails({
    required this.answer,
    required this.onRetry,
    super.key,
  });

  /// What the server answered. Null while it has not answered yet.
  final FetchedProduct? answer;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final FetchedProduct? answer = this.answer;
    final AppLocalizations appLocalizations = AppLocalizations.of(context);

    return SingleChildScrollView(
      // So that people can pull down to refresh.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.all(VERY_LARGE_SPACE),
      child: Center(
        child: switch (answer?.status) {
          null => const CircularProgressIndicator(
            semanticsLabel: 'Loading the other details',
          ),
          FetchedProductStatus.internetError => Column(
            spacing: LARGE_SPACE,
            children: <Widget>[
              Text(
                'The other details could not be loaded.\n'
                '${answer!.getErrorTitle(appLocalizations)}',
                textAlign: TextAlign.center,
              ),
              SmoothSimpleButton(
                onPressed: onRetry,
                child: Text(appLocalizations.try_again),
              ),
            ],
          ),
          _ => const Text(
            'Open Food Facts has no other details about this product.',
            textAlign: TextAlign.center,
          ),
        },
      ),
    );
  }
}
