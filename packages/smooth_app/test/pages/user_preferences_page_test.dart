import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/data_models/product_preferences.dart';
import 'package:smooth_app/data_models/user_management_provider.dart';
import 'package:smooth_app/l10n/app_localizations.dart';
import 'package:smooth_app/pages/preferences_v2/preferences_page.dart';
import 'package:smooth_app/themes/color_provider.dart';
import 'package:smooth_app/themes/contrast_provider.dart';
import 'package:smooth_app/themes/theme_provider.dart';

import '../tests_utils/goldens.dart';
import '../tests_utils/local_database_mock.dart';
import '../tests_utils/mocks.dart';

void main() {
  group('UserPreferencesPage looks as expected', () {
    for (final String theme in <String>['Light', 'Dark', 'AMOLED']) {
      testWidgets(theme, (WidgetTester tester) async {
        // Override & mock out HTTP Requests
        final HttpOverrides? priorOverrides = HttpOverrides.current;
        HttpOverrides.global = MockHttpOverrides();

        late UserPreferences userPreferences;
        late ProductPreferences productPreferences;
        late ThemeProvider themeProvider;
        late ColorProvider colorProvider;
        late TextContrastProvider textContrastProvider;

        SharedPreferences.setMockInitialValues(mockSharedPreferences());

        userPreferences = await UserPreferences.getUserPreferences();
        userPreferences.setTheme(theme);

        productPreferences = ProductPreferences(
          ProductPreferencesSelection(
            setImportance: userPreferences.setImportance,
            getImportance: userPreferences.getImportance,
            notify: () => productPreferences.notifyListeners(),
          ),
        );
        await productPreferences.init(PlatformAssetBundle());
        await userPreferences.init(productPreferences);
        themeProvider = ThemeProvider(userPreferences);
        colorProvider = ColorProvider(userPreferences);
        textContrastProvider = TextContrastProvider(userPreferences);

        await tester.pumpWidget(
          MockSmoothApp(
            userPreferences,
            UserManagementProvider(),
            productPreferences,
            themeProvider,
            textContrastProvider,
            colorProvider,
            PreferencesPage(),
            localDatabase: MockLocalDatabase(),
          ),
        );
        await tester.pump();

        // We need to lowercase the theme, as on some platforms
        // the name is always lowercase
        await expectGoldenMatches(
          find.byType(PreferencesPage),
          'user_preferences_page-${theme.toLowerCase()}.png',
        );
        expect(tester, meetsGuideline(textContrastGuideline));
        expect(tester, meetsGuideline(labeledTapTargetGuideline));
        // Temporary disabled (cfhttps://github.com/openfoodfacts/smooth-app/actions/runs/19269686497/job/55094407289?pr=7205)
        //expect(tester, meetsGuideline(iOSTapTargetGuideline));
        //expect(tester, meetsGuideline(androidTapTargetGuideline));

        // Restore prior overrides
        HttpOverrides.global = priorOverrides;
      });
    }
  });

  testWidgets('the settings show only what Halal Pal has', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(mockSharedPreferences());
    final UserPreferences userPreferences =
        await UserPreferences.getUserPreferences();
    late ProductPreferences productPreferences;
    productPreferences = ProductPreferences(
      ProductPreferencesSelection(
        setImportance: userPreferences.setImportance,
        getImportance: userPreferences.getImportance,
        notify: () => productPreferences.notifyListeners(),
      ),
    );
    await productPreferences.init(PlatformAssetBundle());
    await userPreferences.init(productPreferences);

    await tester.pumpWidget(
      MockSmoothApp(
        userPreferences,
        UserManagementProvider(),
        productPreferences,
        ThemeProvider(userPreferences),
        TextContrastProvider(userPreferences),
        ColorProvider(userPreferences),
        PreferencesPage(),
        localDatabase: MockLocalDatabase(),
      ),
    );
    await tester.pump();

    final AppLocalizations texts = AppLocalizations.of(
      tester.element(find.byType(PreferencesPage)),
    );
    expect(find.text('Halal Pal'), findsWidgets);
    expect(find.text('Version'), findsOneWidget);
    expect(find.text(texts.myPreferences_settings_title), findsOneWidget);
    expect(
      find.text(texts.preferences_legal_information_title),
      findsOneWidget,
    );
    for (final String removed in <String>[
      texts.preferences_prices_title,
      texts.preferences_support_title,
      texts.preferences_contribute_title,
      texts.preferences_page_contribute_project_title,
      texts.preferences_faq_title,
      texts.preferences_connect_title,
      texts.preferences_about_app_title,
    ]) {
      expect(find.text(removed), findsNothing, reason: removed);
    }
  });
}
