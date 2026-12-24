import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/cards/product_cards/smooth_product_base_card.dart';
import 'package:smooth_app/generic_lib/design_constants.dart';
import 'package:smooth_app/helpers/unknown_product.dart';
import 'package:smooth_app/pages/navigator/app_navigator.dart';
import 'package:smooth_app/pages/scan/carousel/scan_carousel.dart';
import 'package:smooth_app/resources/app_animations.dart';
import 'package:smooth_app/themes/smooth_theme_colors.dart';
import 'package:smooth_app/pages/scan/scan_announcer.dart';

class ScanProductCardNotFound extends StatelessWidget {
  ScanProductCardNotFound({
    required this.barcode,
    this.onAddProduct,
    this.onRemoveProduct,
  }) : assert(barcode.isNotEmpty);

  final String barcode;
  final Future<void> Function()? onAddProduct;
  final OnRemoveCallback? onRemoveProduct;

  @override
  Widget build(BuildContext context) {
    final SmoothColorsThemeExtension theme = context
        .extension<SmoothColorsThemeExtension>();
    final bool dense = context.read<ScanCardDensity>() == ScanCardDensity.DENSE;

    return ScanAnnouncer(
      barcode: barcode,
      message: '${UnknownProduct.title}. ${UnknownProduct.advice}.',
      child: ScanProductBaseCard(
        headerLabel: UnknownProduct.title,
        headerIndicatorColor: theme.error,
        onRemove: onRemoveProduct,
        backgroundChild: const PositionedDirectional(
          top: 0.0,
          end: 5.0,
          child: OrangeErrorAnimation(),
        ),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Widget spacer;

            if (dense) {
              spacer = const SizedBox(height: MEDIUM_SPACE);
            } else {
              spacer = const Spacer();
            }

            final Widget child = Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ScanProductBaseCardTitle(
                  title: UnknownProduct.advice,
                  padding: EdgeInsetsDirectional.only(
                    top: dense ? 0.0 : 5.0,
                    end: 25.0,
                  ),
                ),
                SizedBox(height: dense ? BALANCED_SPACE : LARGE_SPACE),
                ScanProductBaseCardText(
                  text: const Text(UnknownProduct.text),
                ),
                ScanProductBaseCardBarcode(
                  barcode: barcode,
                  height: 75.0,
                  padding: const EdgeInsetsDirectional.only(top: MEDIUM_SPACE),
                ),
                spacer,
                ScanProductBaseCardButton(
                  text: UnknownProduct.addButton,
                  onTap: () => _onTap(context),
                ),
              ],
            );

            if (dense) {
              return SingleChildScrollView(child: child);
            } else {
              return CustomScrollView(
                slivers: <Widget>[
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: child,
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context) async {
    await AppNavigator.of(context).push(AppRoutes.PRODUCT_CREATOR(barcode));
    await onAddProduct?.call();
  }
}
