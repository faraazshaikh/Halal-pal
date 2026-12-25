import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matomo_tracker/matomo_tracker.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/news_feed/newsfeed_model.dart';
import 'package:smooth_app/data_models/news_feed/newsfeed_provider.dart';
import 'package:smooth_app/data_models/preferences/user_preferences.dart';
import 'package:smooth_app/data_models/product_preferences.dart';
import 'package:smooth_app/data_models/user_management_provider.dart';
import 'package:smooth_app/pages/donation/donation_reminder_scope.dart';
import 'package:smooth_app/pages/donation/donation_reminder_sheet.dart';
import 'package:smooth_app/query/product_query.dart';
import 'package:smooth_app/themes/color_provider.dart';
import 'package:smooth_app/themes/contrast_provider.dart';
import 'package:smooth_app/themes/theme_provider.dart';

import '../../tests_utils/local_database_mock.dart';
import '../../tests_utils/mocks.dart';

const String _tagMutedUntil = 'donationAsksMutedUntil';
const String _tagProductsLookedUp = 'productsLookedUpSinceAsk';
const String _tagLastCountedBarcode = 'lastCountedBarcode';
const String _tagLastReminderShownAt = 'lastReminderShownAt';
const String _tagAppLaunches = 'appLaunches';
const String _tagStripHiddenUntil = 'donationStripHiddenUntil';

const AppNewsItem _donationItem = AppNewsItem(
  id: 'donation_campaign_2026',
  title: 'title',
  message: 'message',
  url: 'https://world.openfoodfacts.org/',
  donationAbNewPercent: 100,
);

/// Serves one donation news item, mirroring `donation_page_test.dart`'s
/// `_FeedNewsProvider`; the real fetch never starts under the test harness.
class _FeedNewsProvider extends AppNewsProvider {
  _FeedNewsProvider(super.preferences, this._donation);

  final AppNewsItem _donation;

  @override
  AppNewsState get state => AppNewsStateLoaded(
    AppNews(
      news: const AppNewsList(<String, AppNewsItem>{}),
      feed: AppNewsFeed(<AppNewsFeedItem>[AppNewsFeedItem(news: _donation)]),
    ),
    DateTime(2026),
  );
}

class _Marker extends StatelessWidget {
  const _Marker(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text(label)));
  }
}

Future<(UserPreferences, ProductPreferences)> _preparePreferences() async {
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
  await ProductQuery.initCountry(userPreferences);

  final SharedPreferences sharedPreferences =
      await SharedPreferences.getInstance();
  await sharedPreferences.setInt(_tagAppLaunches, 2);

  return (userPreferences, productPreferences);
}

/// Pumps `[home, filler]` already on the stack; the product route is pushed
/// separately so a test can assert on the state right before it.
Future<NavigatorState> _pumpHomeAndFiller(
  WidgetTester tester, {
  required UserPreferences userPreferences,
  required ProductPreferences productPreferences,
  required AppNewsItem donation,
}) async {
  tester.view.physicalSize = const Size(1080, 2424);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);

  Widget app = MockSmoothApp(
    userPreferences,
    UserManagementProvider(),
    productPreferences,
    ThemeProvider(userPreferences),
    TextContrastProvider(userPreferences),
    ColorProvider(userPreferences),
    const _Marker('HOME'),
    localDatabase: MockLocalDatabase(),
  );

  // Above `MockSmoothApp`, not below it: every route later pushed on its
  // single Navigator is a sibling subtree of `home`, not a descendant, so the
  // feed has to sit above the Navigator to reach them all.
  final AppNewsProvider news = _FeedNewsProvider(userPreferences, donation);
  addTearDown(news.dispose);
  app = ChangeNotifierProvider<AppNewsProvider?>.value(value: news, child: app);

  await tester.pumpWidget(app);
  await tester.pump();

  final NavigatorState navigator = Navigator.of(
    tester.element(find.text('HOME')),
  );
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => const _Marker('FILLER')),
  );
  await tester.pumpAndSettle();
  return navigator;
}

Future<void> _pushProductPage(
  WidgetTester tester,
  NavigatorState navigator, {
  required String barcode,
  Widget child = const _Marker('PRODUCT'),
}) async {
  navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => DonationReminderScope(barcode: barcode, child: child),
    ),
  );
  await tester.pumpAndSettle();
}

/// Simulates leaving the product page (system back, app-bar back or a swipe
/// all reach `PopScope` the same way) without depending on any one gesture.
Future<void> _leaveProductPage(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Meets every condition of the original app's reminder: the 10th product
/// page, a live campaign, the 2nd launch, never shown before.
Future<void> _reachTheOriginalAppsReminder(WidgetTester tester) async {
  final (
    UserPreferences userPreferences,
    ProductPreferences productPreferences,
  ) = await _preparePreferences();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setInt(_tagProductsLookedUp, 9);

  final NavigatorState navigator = await _pumpHomeAndFiller(
    tester,
    userPreferences: userPreferences,
    productPreferences: productPreferences,
    donation: _donationItem,
  );
  await _pushProductPage(tester, navigator, barcode: 'barcode_10');
  await _leaveProductPage(tester);
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(mockSharedPreferences());
    await mockMatomo();
  });

  setUp(() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tagMutedUntil);
    await prefs.remove(_tagProductsLookedUp);
    await prefs.remove(_tagLastCountedBarcode);
    await prefs.remove(_tagLastReminderShownAt);
    await prefs.remove(_tagAppLaunches);
    await prefs.remove(_tagStripHiddenUntil);
    MatomoTracker.instance.dropActions();
  });

  // The original app asks for a donation when someone leaves their tenth
  // product page. Halal Pal never does, whatever the feed and the counters say.
  testWidgets('leaving the tenth product page asks for nothing', (
    WidgetTester tester,
  ) async {
    await _reachTheOriginalAppsReminder(tester);

    expect(find.byType(DonationReminderSheet), findsNothing);
    expect(find.text('PRODUCT'), findsNothing);
    expect(find.text('FILLER'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
    expect(
      MatomoTracker.instance.queue.where(
        (Map<String, String> event) => event['e_n'] == 'donationReminderShown',
      ),
      isEmpty,
    );
  });
}
