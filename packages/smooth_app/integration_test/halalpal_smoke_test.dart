import 'dart:convert';
import 'dart:io';

import 'package:app_store_google_play/app_store_google.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:openfoodfacts/openfoodfacts.dart';
import 'package:provider/provider.dart';
import 'package:scanner_ml_kit/scanner_ml_kit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/cards/product_cards/smooth_product_card_found.dart';
import 'package:smooth_app/cards/product_cards/smooth_product_card_not_found.dart';
import 'package:smooth_app/data_models/product_list.dart';
import 'package:smooth_app/database/dao_product.dart';
import 'package:smooth_app/database/dao_product_list.dart';
import 'package:smooth_app/database/local_database.dart';
import 'package:smooth_app/generic_lib/widgets/smooth_error_card.dart';
import 'package:smooth_app/helpers/entry_points_helper.dart';
import 'package:smooth_app/main.dart' as app;
import 'package:smooth_app/pages/navigator/card_to_page_transition.dart';
import 'package:smooth_app/pages/onboarding/onboarding_flow_navigator.dart';
import 'package:smooth_app/pages/product/common/product_list_page.dart';
import 'package:smooth_app/pages/product/halal_card.dart';
import 'package:smooth_app/pages/scan/scan_product_card.dart';
import 'package:smooth_app/widgets/smooth_close_button.dart';
import 'package:smooth_app/widgets/smooth_navigation_bar.dart';

/// A made-up product, and what the app must say about it.
class _Known {
  const _Known(
    this.barcode,
    this.name,
    this.ingredients,
    this.verdict, {
    this.reason,
    this.halalLabel = false,
  });

  final String barcode;
  final String name;
  final String? ingredients;

  /// The words people read, not the app's inner names.
  final String verdict;

  /// The line on the product page that says why.
  final String? reason;
  final bool halalLabel;

  /// The app reads the name from the list of names by language.
  Product get product => Product(
    barcode: barcode,
    productNameInLanguages: <OpenFoodFactsLanguage, String>{
      OpenFoodFactsLanguage.ENGLISH: name,
    },
    ingredientsText: ingredients,
    labelsTags: halalLabel ? <String>['en:halal'] : null,
  );
}

/// Open Food Facts does not have these barcodes, so nothing on the internet
/// can change what is expected here. They start with 952, the numbers that are
/// kept for examples: no shop sells anything with them. The first one is on the
/// picture that the emulator's camera sees (ci/emulator_camera.png).
const List<_Known> _known = <_Known>[
  _Known(
    '9527340618012',
    'Test strawberry sweets',
    'Sugar, glucose syrup, pork gelatine, citric acid',
    'Haram',
    reason: 'pork: Pork',
  ),
  _Known(
    '9527340618029',
    'Test biscuits',
    'Wheat flour, sugar, sunflower oil, salt',
    'No haram found',
  ),
  _Known(
    '9527340618036',
    'Test crackers',
    'Wheat flour, palm oil, emulsifier: E471, salt',
    'Mushbooh',
    reason: 'E471: Mono/diglycerides: animal or plant source',
  ),
  _Known(
    '9527340618043',
    'Test chicken with a halal label',
    'Chicken, water, salt',
    'Halal',
    halalLabel: true,
  ),
  _Known(
    '9527340618050',
    'Test juice from Poland',
    'woda, cukier, sok jablkowy, kwas cytrynowy',
    "Can't read this list",
  ),
  _Known('9527340618067', 'Test tin without a list', null, 'No data'),
  _Known(
    '9527340618074',
    'Test sweets from France',
    'Sucre, sirop de glucose, gélatine de porc, arôme',
    'Haram',
    reason: 'pork: Pork (named in another language)',
  ),
];

/// Smoke test for the real app on an Android emulator.
///
/// It starts the app exactly as the Play-style entry point does, then opens
/// every main screen and fails if any of them crashes. A crashed screen is
/// painted as a flat grey box in release builds, which is how the History and
/// camera screens broke before. Here a crash fails the test with its message.
///
/// It also reads the verdicts on the screen: for the products above, in
/// History, on their page, in both modes, and after a scan with the camera.
///
/// Run by CI via ci/emulator_smoke.sh. Screenshots are taken by that script.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final List<String> failures = <String>[];

  void log(String message) => debugPrint('SMOKE ${DateTime.now()} $message');

  Future<void> wait(WidgetTester tester, int seconds) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 250));
    }
  }

  /// Fails the stage if the screen threw or shows the crash message.
  void expectNoCrash(WidgetTester tester, String stage) {
    final Object? thrown = tester.takeException();
    expect(thrown, isNull, reason: '$stage threw: $thrown');
    expect(
      find.textContaining('This screen failed to load'),
      findsNothing,
      reason: '$stage shows the crash screen',
    );
    expect(
      find.byType(ErrorWidget),
      findsNothing,
      reason: '$stage contains an ErrorWidget',
    );
  }

  Future<void> stage(
    WidgetTester tester,
    String name,
    Future<void> Function() body,
  ) async {
    log('STAGE start: $name');
    try {
      await body();
      final List<String> texts = find
          .byType(Text)
          .evaluate()
          .map((Element e) => (e.widget as Text).data ?? '')
          .where((String t) => t.trim().isNotEmpty)
          .take(25)
          .toList();
      log('ON SCREEN after "$name": $texts');
      expectNoCrash(tester, name);
      log('STAGE ok: $name');
    } catch (error) {
      log('STAGE FAILED: $name -> $error');
      failures.add('$name: $error');
      // Drop the recorded exception so the next stage starts clean.
      tester.takeException();
    }
  }

  /// Measures the rectangle that grows out of the card (and shrinks back):
  /// reads its position a few times while the motion runs.
  Future<List<Rect>> sampleMotion(
    WidgetTester tester, {
    required int frames,
    required int everyMs,
  }) async {
    final List<Rect> rects = <Rect>[];
    for (int i = 0; i < frames; i++) {
      await tester.pump(Duration(milliseconds: everyMs));
      final Finder clip = find.byKey(CardToPage.clipKey);
      if (clip.evaluate().isNotEmpty) {
        rects.add(tester.getRect(clip.first));
      }
    }
    return rects;
  }

  /// Waits until [finder] finds something. False if it never does.
  Future<bool> waitFor(WidgetTester tester, Finder finder, int seconds) async {
    final DateTime end = DateTime.now().add(Duration(seconds: seconds));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        return false;
      }
      await tester.pump(const Duration(milliseconds: 250));
    }
    return true;
  }

  /// All the texts that can be read inside [parent].
  List<String> textsIn(Finder parent) => find
      .descendant(of: parent, matching: find.byType(Text))
      .evaluate()
      .map((Element e) => (e.widget as Text).data ?? '')
      .where((String t) => t.trim().isNotEmpty)
      .toList();

  /// Says what is wrong if [texts] do not show [expected] and only that
  /// verdict, with its [reason]. Null if all is well.
  String? verdictProblem(List<String> texts, String expected, String? reason) {
    final Set<String> verdicts = <String>{
      for (final _Known known in _known) known.verdict,
    }.intersection(texts.toSet());
    if (verdicts.length != 1 || verdicts.single != expected) {
      return 'expected "$expected", the screen says $verdicts';
    }
    if (reason != null && !texts.contains(reason)) {
      return 'the reason "$reason" is not on the screen: $texts';
    }
    return null;
  }

  Finder rowOf(_Known known) => find.ancestor(
    of: find.text(known.name),
    matching: find.byType(SmoothProductCardItemFound),
  );

  /// Scrolls the History list until the row of [known] is in the middle.
  Future<void> scrollTo(WidgetTester tester, _Known known) async {
    final Finder list = find.descendant(
      of: find.byType(ProductListPage),
      matching: find.byType(ListView),
    );
    // From the top down: a row that is not on the screen cannot be found.
    tester
        .state<ScrollableState>(
          find.descendant(of: list, matching: find.byType(Scrollable)).first,
        )
        .position
        .jumpTo(0);
    await tester.pump();
    await tester.dragUntilVisible(rowOf(known), list, const Offset(0, -120));
    await Scrollable.ensureVisible(
      tester.element(rowOf(known)),
      alignment: 0.4,
    );
    await wait(tester, 1);
  }

  Finder navIcon(IconData icon) => find
      .descendant(
        of: find.byType(SmoothNavigationBar),
        matching: find.byIcon(icon),
      )
      .first;

  LocalDatabase databaseOf(WidgetTester tester) => Provider.of<LocalDatabase>(
    tester.element(find.byType(SmoothNavigationBar).first),
    listen: false,
  );

  /// Asks the search server without any code of the app. Null if it works,
  /// otherwise what is wrong with it.
  Future<String?> searchServerProblem() async {
    final HttpClient client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final HttpClientRequest request = await client.getUrl(
        Uri.https('world.openfoodfacts.org', '/cgi/search.pl', <String, String>{
          'search_terms': 'nutella',
          'json': '1',
          'page_size': '1',
          'fields': 'code',
        }),
      );
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'HalalPal release test (hello@intelisenselabs.com)',
      );
      final HttpClientResponse response = await request.close().timeout(
        const Duration(seconds: 40),
      );
      if (response.statusCode != 200) {
        return 'HTTP ${response.statusCode}';
      }
      final dynamic json = jsonDecode(
        await response.transform(utf8.decoder).join(),
      );
      final dynamic products = json is Map ? json['products'] : null;
      return products is List && products.isNotEmpty ? null : 'no products';
    } catch (error) {
      return '$error';
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> hasInternet() async {
    try {
      final List<InternetAddress> found = await InternetAddress.lookup(
        'world.openfoodfacts.org',
      ).timeout(const Duration(seconds: 5));
      return found.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Asks the script around this test (ci/emulator_smoke.sh) to switch the
  /// internet off or on, and waits until it is so.
  Future<void> setInternet(WidgetTester tester, {required bool on}) async {
    log('INTERNET ${on ? 'on' : 'off'} please');
    final DateTime end = DateTime.now().add(const Duration(seconds: 90));
    while (await hasInternet() != on) {
      expect(
        DateTime.now().isBefore(end),
        isTrue,
        reason: 'nobody switched the internet ${on ? 'on' : 'off'}',
      );
      await wait(tester, 1);
    }
  }

  /// Presses Back, and checks that it leads to the page with [expected].
  Future<void> backTo(
    WidgetTester tester,
    Finder expected,
    String where,
  ) async {
    await tester.binding.handlePopRoute();
    await wait(tester, 2);
    expect(expected, findsWidgets, reason: 'Back did not lead to $where');
  }

  /// Goes back until the tab bar is there: the search results cover it.
  Future<void> backToTheTabs(WidgetTester tester) async {
    for (
      int i = 0;
      i < 4 && find.byType(SmoothNavigationBar).evaluate().isEmpty;
      i++
    ) {
      await tester.binding.handlePopRoute();
      await wait(tester, 2);
    }
    expect(
      find.byType(SmoothNavigationBar),
      findsWidgets,
      reason: 'Back never reached the tab bar',
    );
  }

  testWidgets('every main screen works and shows the right verdicts', (
    WidgetTester tester,
  ) async {
    // The app installs its own error screen; put the test framework's back at
    // the end, or the framework reports the change as a failure.
    final ErrorWidgetBuilder originalErrorBuilder = ErrorWidget.builder;
    final AppLifecycleListener lifecycle = AppLifecycleListener(
      onStateChange: (AppLifecycleState state) =>
          log('the app is ${state.name}'),
    );
    try {
      // Skip the first-run tour: the test is about the screens, not onboarding.
      SharedPreferences.setMockInitialValues(<String, Object>{
        'lastVisitedOnboardingPage': OnboardingPage.ONBOARDING_COMPLETE.index,
      });

      await app.launchSmoothApp(
        barcodeScanner: const ScannerMLKit(),
        appStore: GooglePlayStore(),
        scannerLabel: ScannerLabel.MLKit,
        storeLabel: StoreLabel.GooglePlayStore,
      );

      // Wait for start-up (database, preferences) until the tab bar is there.
      log('waiting for the app to start');
      final DateTime deadline = DateTime.now().add(
        const Duration(seconds: 120),
      );
      while (DateTime.now().isBefore(deadline) &&
          find.byType(SmoothNavigationBar).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(
        find.byType(SmoothNavigationBar),
        findsOneWidget,
        reason: 'the app never reached the main screen with its tab bar',
      );
      tester.takeException();

      await stage(tester, 'Scan screen (opening tab)', () async {
        await wait(tester, 10);
        expect(
          find.textContaining('Camera problem'),
          findsNothing,
          reason: 'the camera did not start',
        );
      });

      await stage(tester, 'Camera reads a barcode nobody knows', () async {
        expect(
          await waitFor(tester, find.byType(ScanProductCardNotFound), 60),
          isTrue,
          reason: 'the camera did not read the barcode in front of it',
        );
        await wait(tester, 2);
        log(
          'card after the scan: '
          '${textsIn(find.byType(ScanProductCardNotFound))}',
        );
      });

      await stage(tester, 'History screen', () async {
        await tester.tap(navIcon(Icons.history_rounded));
        await wait(tester, 6);
        expect(
          find.byIcon(Icons.settings_outlined),
          findsWidgets,
          reason: 'the Settings gear is missing from the History screen',
        );
      });

      await stage(tester, 'Settings screen (gear on History)', () async {
        await tester.tap(find.byIcon(Icons.settings_outlined).first);
        await wait(tester, 6);
      });

      await stage(tester, 'Back to History', () async {
        await tester.binding.handlePopRoute();
        await wait(tester, 3);
      });

      await stage(tester, 'History menu grows from its button', () async {
        final Finder button = find.byIcon(Icons.more_vert_rounded);
        expect(button, findsWidgets, reason: 'no menu button on History');
        final Rect buttonRect = tester.getRect(button.first);
        await tester.tap(button.first);
        await wait(tester, 1);
        final Finder items = find.byType(PopupMenuItem<int>);
        expect(items, findsWidgets, reason: 'the menu did not open');
        final Rect menu = tester.getRect(items.first);
        log('menu button $buttonRect, first menu item $menu');
        expect(
          menu.top - buttonRect.bottom,
          inInclusiveRange(-8.0, 80.0),
          reason: 'the menu must open right under its button',
        );
        expect(
          (menu.right - buttonRect.right).abs(),
          lessThan(48.0),
          reason: 'the menu must line up with its button',
        );
        await tester.binding.handlePopRoute();
        await wait(tester, 1);
        expect(find.byType(PopupMenuItem<int>), findsNothing);
      });

      await stage(tester, 'Scan screen (after History)', () async {
        await tester.tap(navIcon(Icons.qr_code_scanner_rounded));
        await wait(tester, 10);
      });

      await stage(tester, 'Search screen', () async {
        await tester.tap(navIcon(Icons.search_rounded));
        await wait(tester, 5);
      });

      await stage(tester, 'Search for a product by barcode', () async {
        final Finder field = find.byType(TextField);
        expect(
          field,
          findsWidgets,
          reason: 'no search box on the Search screen',
        );
        await tester.enterText(field.first, '3017620422003');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        // Needs the internet: the result may be slow or missing, which is fine.
        // A crash is not.
        await wait(tester, 20);
        log(
          'search result mentions Nutella: '
          '${find.textContaining('Nutella').evaluate().length}',
        );
      });

      await stage(
        tester,
        'Product page (only if the search found it)',
        () async {
          final Finder result = find.textContaining('Nutella');
          if (result.evaluate().isEmpty) {
            log(
              'no result to open (probably no internet); skipping this stage',
            );
            return;
          }
          await tester.tap(result.first);
          await wait(tester, 15);
        },
      );

      await stage(tester, 'Back from the product page', () async {
        await tester.binding.handlePopRoute();
        await wait(tester, 2);
      });

      await stage(tester, 'Unknown barcode says: check the pack', () async {
        final Finder field = find.byType(TextField);
        expect(field, findsWidgets, reason: 'no search box');
        final TextField box = tester.widget<TextField>(field.first);
        box.controller!.text = '5901982347167';
        box.onSubmitted!('5901982347167');
        await wait(tester, 20);
        expect(find.textContaining('New product found'), findsNothing);
        expect(
          find.textContaining('Open Food Facts has no details'),
          findsWidgets,
          reason: 'an unknown barcode must send people to the pack',
        );
        await tester.binding.handlePopRoute();
        await wait(tester, 2);
      });

      await stage(tester, 'Search results list', () async {
        final Finder field = find.byType(TextField);
        expect(field, findsWidgets, reason: 'no search box');
        final TextField box = tester.widget<TextField>(field.first);
        box.controller!.text = 'nutella';
        box.onSubmitted!('nutella');

        final Finder rows = find.byType(SmoothProductCardItemFound);
        final Finder error = find.byType(SmoothErrorCard);
        final Finder answer = find.byWidgetPredicate(
          (Widget widget) =>
              widget is SmoothProductCardItemFound || widget is SmoothErrorCard,
        );
        await wait(tester, 2);
        await waitFor(tester, answer, 40);
        // The search server is often too busy. Do what people do: try again.
        for (int i = 0; i < 3 && error.evaluate().isNotEmpty; i++) {
          log(
            'the search failed: '
            '${tester.widget<SmoothErrorCard>(error.first).errorMessage}',
          );
          await wait(tester, 20);
          await tester.tap(find.text('Try Again').first);
          await wait(tester, 2);
          await waitFor(tester, answer, 40);
        }
        if (rows.evaluate().isEmpty) {
          final String? problem = await searchServerProblem();
          expect(
            problem,
            isNotNull,
            reason: 'the search server works, but the app shows no results',
          );
          log('WARNING: search not tested, the server itself says: $problem');
        }
      });

      // The list holds only a part of each product. The page must show the
      // verdict from that part at once, and the rest when it has arrived.
      await stage(
        tester,
        'A search result: the verdict, then the rest',
        () async {
          final Finder rows = find.byType(SmoothProductCardItemFound);
          if (rows.evaluate().isEmpty) {
            log('WARNING: not tested, there are no search results');
            return;
          }
          await tester.tap(rows.first);
          final Stopwatch watch = Stopwatch()..start();
          expect(
            await waitFor(tester, find.byType(HalalCard), 10),
            isTrue,
            reason: 'the page waits before it shows the verdict',
          );
          log('the verdict is there after ${watch.elapsedMilliseconds} ms');
          final Finder tabs = find.byType(TabBarView);
          final Finder tryAgain = find.text('Try Again');
          for (int i = 0; i < 3 && !await waitFor(tester, tabs, 20); i++) {
            if (tryAgain.evaluate().isNotEmpty) {
              log('the rest did not load, trying again');
              await tester.tap(tryAgain);
            }
          }
          expect(tabs, findsOneWidget, reason: 'the rest never came');
          log('the rest is there after ${watch.elapsedMilliseconds} ms');
          await wait(tester, 2);
          expect(find.byType(HalalCard), findsOneWidget);
          await backTo(tester, rows, 'the search results');
        },
      );

      final Size screen =
          tester.view.physicalSize / tester.view.devicePixelRatio;

      await stage(tester, 'The right verdict for every product', () async {
        await backToTheTabs(tester);
        final LocalDatabase database = databaseOf(tester);
        for (final _Known known in _known) {
          await DaoProduct(database).put(
            known.product,
            OpenFoodFactsLanguage.ENGLISH,
            productType: ProductType.food,
          );
          await DaoProductList(
            database,
          ).push(ProductList.history(), known.barcode);
        }
        database.notifyListeners();
        await tester.tap(navIcon(Icons.history_rounded));
        await wait(tester, 4);

        final List<String> problems = <String>[];
        // The newest one is at the top of the list.
        for (final _Known known in _known.reversed) {
          await scrollTo(tester, known);
          final List<String> row = textsIn(rowOf(known));
          log('History row: $row');
          final String? inRow = verdictProblem(row, known.verdict, null);
          if (inRow != null) {
            problems.add('"${known.name}" in History: $inRow');
          }

          await tester.tap(rowOf(known));
          final Stopwatch watch = Stopwatch()..start();
          await waitFor(tester, find.byType(HalalCard), 15);
          final int waited = watch.elapsedMilliseconds;
          await wait(tester, 3);
          final List<String> page = textsIn(find.byType(HalalCard));
          log('product page after $waited ms: $page');
          final String? onPage = verdictProblem(
            page,
            known.verdict,
            known.reason,
          );
          if (onPage != null) {
            problems.add('"${known.name}" on its page: $onPage');
          }
          await tester.binding.handlePopRoute();
          await wait(tester, 2);
        }
        expect(problems, isEmpty, reason: problems.join('\n'));
      });

      await stage(tester, 'Card grows into the product page', () async {
        // On History, because that needs no internet.
        await scrollTo(tester, _known.last);
        final Finder row = rowOf(_known.last);
        log('card is ${tester.getRect(row)} on a screen of $screen');
        await tester.tap(row);
        final List<Rect> rects = await sampleMotion(
          tester,
          frames: 14,
          everyMs: 50,
        );
        log(
          'growing rectangle heights: '
          '${rects.map((Rect r) => r.height.round()).toList()}',
        );
        expect(
          rects.length,
          greaterThan(4),
          reason: 'no growing rectangle seen',
        );
        // (The exact start size is proven by the fake-clock widget test; on a
        // slow software-rendered emulator the first frame of a heavy page can
        // swallow the first part of the motion, so it is only logged here.)
        for (int i = 1; i < rects.length; i++) {
          expect(
            rects[i].height,
            greaterThanOrEqualTo(rects[i - 1].height - 2),
            reason: 'the rectangle must only grow while opening',
          );
        }
        await wait(tester, 3);
        expect(
          tester.getRect(find.byKey(CardToPage.clipKey).first).height,
          greaterThan(screen.height * 0.97),
          reason: 'the page must end up filling the screen',
        );
        // The verdict is the point of the app: it must be on the page.
        expect(
          find.byType(HalalCard),
          findsWidgets,
          reason: 'the product page shows no verdict',
        );
      });

      await stage(tester, 'Back shrinks the page into the card', () async {
        await tester.binding.handlePopRoute();
        final List<Rect> rects = await sampleMotion(
          tester,
          frames: 7,
          everyMs: 45,
        );
        log(
          'shrinking rectangle heights: '
          '${rects.map((Rect r) => r.height.round()).toList()}',
        );
        expect(rects.length, greaterThan(1), reason: 'no shrinking seen');
        for (int i = 1; i < rects.length; i++) {
          expect(
            rects[i].height,
            lessThanOrEqualTo(rects[i - 1].height + 2),
            reason: 'the rectangle must only shrink while closing',
          );
        }
        expect(
          rects.last.height,
          lessThan(rects.first.height - 50),
          reason: 'Back must visibly shrink the page',
        );
        await wait(tester, 2);
        expect(
          find.byType(SmoothProductCardItemFound),
          findsWidgets,
          reason: 'the list must be back after Back',
        );
      });

      await stage(tester, 'Relaxed mode, and back to Strict', () async {
        final _Known doubtful = _known.singleWhere(
          (_Known known) => known.verdict == 'Mushbooh',
        );
        for (final String expected in <String>['No haram found', 'Mushbooh']) {
          await tester.tap(find.byIcon(Icons.settings_outlined).first);
          await wait(tester, 3);
          await tester.tap(find.text('App Settings').first);
          await wait(tester, 3);
          await tester.dragUntilVisible(
            find.text('Relaxed mode'),
            find.byType(CustomScrollView).last,
            const Offset(0, -150),
          );
          await wait(tester, 1);
          await tester.tap(find.text('Relaxed mode'));
          await wait(tester, 2);
          await backTo(tester, find.text('Legal information'), 'Settings');
          await backTo(tester, find.byType(ProductListPage), 'History');
          await scrollTo(tester, doubtful);
          final List<String> row = textsIn(rowOf(doubtful));
          log('after the switch: $row');
          expect(verdictProblem(row, expected, null), isNull);
        }
      });

      await stage(tester, 'Without internet the verdict is there', () async {
        final _Known known = _known[2];
        await setInternet(tester, on: false);
        try {
          await scrollTo(tester, known);
          await tester.tap(rowOf(known));
          expect(
            await waitFor(tester, find.byType(HalalCard), 10),
            isTrue,
            reason: 'the product page waits for the internet',
          );
          await wait(tester, 2);
          final List<String> page = textsIn(find.byType(HalalCard));
          log('product page without internet: $page');
          expect(verdictProblem(page, known.verdict, known.reason), isNull);
          expect(
            await waitFor(tester, find.textContaining('not connected'), 30),
            isTrue,
            reason: 'the page does not say that there is no internet',
          );
        } finally {
          await setInternet(tester, on: true);
        }
        await tester.tap(find.text('Try Again'));
        expect(
          await waitFor(tester, find.textContaining('no other details'), 40),
          isTrue,
          reason: 'Try Again did not ask the server again',
        );
        await backTo(tester, find.byType(ProductListPage), 'History');
      });

      await stage(tester, 'Camera reads a product: the verdict', () async {
        final _Known scanned = _known.first;
        await backToTheTabs(tester);
        await tester.tap(navIcon(Icons.qr_code_scanner_rounded));
        // The card of the first scan is still there. When it is closed, the
        // camera reads the barcode again, and now the product is known.
        expect(
          await waitFor(tester, find.byType(ScanProductCardNotFound), 20),
          isTrue,
          reason: 'the card of the first scan is gone',
        );
        await wait(tester, 2);
        await tester.tap(
          find.descendant(
            of: find.byType(ScanProductCardNotFound),
            matching: find.byType(SmoothCloseButton),
          ),
        );
        expect(
          await waitFor(tester, find.byType(ScanProductCardFound), 60),
          isTrue,
          reason: 'no product card after the scan',
        );
        await wait(tester, 3);
        final List<String> card = textsIn(find.byType(ScanProductCardFound));
        log('scan card: $card');
        expect(verdictProblem(card, scanned.verdict, scanned.reason), isNull);
      });

      await stage(tester, 'Clear erases the history everywhere', () async {
        await backToTheTabs(tester);
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        final LocalDatabase database = databaseOf(tester);
        final DaoProductList lists = DaoProductList(database);
        final DaoProduct products = DaoProduct(database);
        final ProductList history = ProductList.history();
        await lists.get(history);
        final List<String> before = List<String>.from(history.barcodes);
        log('history holds ${before.length} product(s) before Clear');
        expect(before, isNotEmpty, reason: 'the opened products are not there');
        expect(await products.get(before.last), isNotNull);

        await tester.tap(navIcon(Icons.history_rounded));
        await wait(tester, 4);
        await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
        await wait(tester, 1);
        final Finder clear = find.text('Empty the list');
        expect(
          clear,
          findsWidgets,
          reason: 'no Empty the list in the History menu',
        );
        await tester.tap(clear.first);
        await wait(tester, 2);
        final Finder yes = find.textContaining(
          RegExp(r'^yes$', caseSensitive: false),
        );
        expect(yes, findsWidgets, reason: 'Clear did not ask for confirmation');
        await tester.tap(yes.last);
        await wait(tester, 4);

        for (final ProductList list in <ProductList>[
          ProductList.history(),
          ProductList.scanHistory(),
          ProductList.scanSession(),
        ]) {
          await lists.get(list);
          expect(
            list.barcodes,
            isEmpty,
            reason: '${list.listType} is not empty',
          );
        }
        expect(prefs.getString('halalpal_scan_times'), isNull);
        // A product that is also in the saved search results may stay.
        log(
          'erased product still stored: '
          '${await products.get(before.last) != null}',
        );
      });

      log('FINISHED with ${failures.length} failed stage(s)');
      expect(
        failures,
        isEmpty,
        reason: 'these screens failed:\n${failures.join('\n')}',
      );
    } finally {
      lifecycle.dispose();
      ErrorWidget.builder = originalErrorBuilder;
    }
  });
}
