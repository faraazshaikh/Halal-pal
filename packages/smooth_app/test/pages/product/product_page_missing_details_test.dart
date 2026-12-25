import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/fetched_product.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/l10n/app_localizations.dart';
import 'package:smooth_app/pages/product/product_page/product_page_missing_details.dart';
import 'package:smooth_app/themes/theme_provider.dart';

import '../../tests_utils/mocks.dart';

/// What stands under the verdict while the other details are missing. It must
/// always come to an end: a circle that turns forever says nothing.
void main() {
  int retries = 0;

  Future<void> show(WidgetTester tester, FetchedProduct? answer) async {
    retries = 0;
    SharedPreferences.setMockInitialValues(mockSharedPreferences());
    final UserPreferences preferences =
        await UserPreferences.getUserPreferences();
    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>(
        create: (_) => ThemeProvider(preferences),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProductPageMissingDetails(
              answer: answer,
              onRetry: () => retries++,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final Finder circle = find.byType(CircularProgressIndicator);
  final Finder tryAgain = find.text('Try Again');

  testWidgets('no answer yet: a circle turns', (WidgetTester tester) async {
    await show(tester, null);
    expect(circle, findsOneWidget);
    expect(tryAgain, findsNothing);
  });

  testWidgets('no internet: says so, and offers to try again', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      const FetchedProduct.error(
        exceptionString: 'SocketException',
        isConnected: false,
      ),
    );
    expect(circle, findsNothing);
    expect(
      find.textContaining('You are not connected to internet!'),
      findsOneWidget,
    );
    await tester.tap(tryAgain);
    expect(retries, 1);
  });

  testWidgets('a server in trouble: names the problem', (
    WidgetTester tester,
  ) async {
    await show(
      tester,
      const FetchedProduct.error(
        exceptionString: 'HTTP 503',
        isConnected: true,
      ),
    );
    expect(circle, findsNothing);
    expect(find.textContaining('Server error (HTTP 503)'), findsOneWidget);
    expect(tryAgain, findsOneWidget);
  });

  testWidgets('a product the server does not know: nothing to try again', (
    WidgetTester tester,
  ) async {
    await show(tester, const FetchedProduct.internetNotFound());
    expect(circle, findsNothing);
    expect(tryAgain, findsNothing);
    expect(find.textContaining('no other details'), findsOneWidget);
  });
}
