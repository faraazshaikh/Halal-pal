import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/helpers/halal_checker.dart';
import 'package:smooth_app/pages/product/halal_card.dart';

import '../../tests_utils/mocks.dart';

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance() + 0.05;
  final double lb = b.computeLuminance() + 0.05;
  return la > lb ? la / lb : lb / la;
}

void main() {
  // The page colours of the light and the dark theme.
  const Color cream = Color(0xFFF6F1E4);
  const Color dark = Color(0xFF1C1C1E);

  test('every verdict colour can be read (contrast of 4.5 to 1)', () {
    for (final HalalVerdict verdict in HalalVerdict.values) {
      final HalalStyle style = HalalStyle.ofVerdict(verdict);
      expect(
        _contrast(Colors.white, style.color),
        greaterThanOrEqualTo(4.5),
        reason: 'white on the $verdict banner',
      );
      expect(
        _contrast(style.textColor(Brightness.light), cream),
        greaterThanOrEqualTo(4.5),
        reason: '$verdict text on a light page',
      );
      expect(
        _contrast(style.textColor(Brightness.dark), dark),
        greaterThanOrEqualTo(4.5),
        reason: '$verdict text on a dark page',
      );
    }
  });

  // Nine things to flag, the worst one at the end of the list.
  final Product product = Product(
    barcode: '123',
    ingredientsText:
        'gelatin, whey, rennet, glycerin, mono- and diglycerides, enzymes, '
        'shellac, natural flavouring, chicken, pork',
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    double textScale = 1,
  }) async {
    SharedPreferences.setMockInitialValues(mockSharedPreferences());
    final UserPreferences preferences =
        await UserPreferences.getUserPreferences();
    await tester.pumpWidget(
      ChangeNotifierProvider<UserPreferences>.value(
        value: preferences,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
  }

  testWidgets('the scan card never cuts off a long result', (
    WidgetTester tester,
  ) async {
    expect(
      checkHalal(ingredientsText: product.ingredientsText).findings.length,
      greaterThan(5),
    );
    for (final double height in <double>[260, 320, 400]) {
      for (final double textScale in <double>[1, 1.3, 2]) {
        await pump(
          tester,
          Center(
            child: SizedBox(
              width: 340,
              height: height,
              child: HalalScanCardBody(
                product: product,
                child: const Text('the rest'),
              ),
            ),
          ),
          textScale: textScale,
        );
        expect(tester.takeException(), isNull);
        // The worst finding comes first, and the hidden ones are counted.
        expect(find.textContaining('pork:'), findsOneWidget);
        expect(find.textContaining('more. Tap to see all.'), findsOneWidget);
        expect(find.text('the rest'), findsOneWidget);
      }
    }
  });

  testWidgets('the product page lists everything', (
    WidgetTester tester,
  ) async {
    await pump(tester, SingleChildScrollView(child: HalalCard(product)));
    expect(find.textContaining('more. Tap to see all.'), findsNothing);
    expect(find.textContaining('shellac'), findsOneWidget);
  });

  testWidgets('a screen reader gets the verdict and its meaning together', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle handle = tester.ensureSemantics();
    await pump(tester, SingleChildScrollView(child: HalalCard(product)));
    expect(
      find.bySemanticsLabel(
        RegExp(r'Haram\s+Contains haram ingredients', multiLine: true),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
