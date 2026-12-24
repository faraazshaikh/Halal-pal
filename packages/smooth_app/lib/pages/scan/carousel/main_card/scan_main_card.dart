import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:smooth_app/generic_lib/design_constants.dart';
import 'package:smooth_app/pages/scan/carousel/main_card/bottom_cards/news/scan_news_provider.dart';
import 'package:smooth_app/pages/scan/carousel/main_card/bottom_cards/scan_bottom_card.dart';
import 'package:smooth_app/pages/scan/carousel/main_card/top_card/scan_search_card.dart';

class ScanMainCard extends StatelessWidget {
  const ScanMainCard();

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ScanNewsFeedProvider>(
      create: (BuildContext context) => ScanNewsFeedProvider(context),
      child: Consumer<ScanNewsFeedProvider>(
        builder: (BuildContext context, ScanNewsFeedProvider provider, _) {
          final ScanTagLineState state = provider.value;
          if (state is! ScanTagLineStateLoaded) {
            return const ScanSearchCard(expandedMode: true);
          }
          return Semantics(
            explicitChildNodes: true,
            child: LayoutBuilder(
              builder: (_, BoxConstraints constraints) => ListView(
                padding: EdgeInsetsDirectional.zero,
                children: <Widget>[
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        ScanSearchCard.computeMinSize(context),
                        constraints.maxHeight * 0.5,
                      ),
                    ),
                    child: const ScanSearchCard(expandedMode: false),
                  ),
                  const SizedBox(height: SMALL_SPACE),
                  const ScanBottomCard(dense: true),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
