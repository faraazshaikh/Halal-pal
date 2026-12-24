import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smooth_app/data_models/product_list.dart';
import 'package:smooth_app/data_models/up_to_date_product_list_provider.dart';
import 'package:smooth_app/database/dao_product_list.dart';
import 'package:smooth_app/helpers/scan_times.dart';

import '../tests_utils/local_database_mock.dart';

class _LocalDatabase extends MockLocalDatabase {
  @override
  late final UpToDateProductListProvider upToDateProductList =
      UpToDateProductListProvider(this);
}

void main() {
  late Directory directory;
  late DaoProductList dao;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('product_lists_test_');
    Hive.init(directory.path);
    dao = DaoProductList(_LocalDatabase());
    dao.registerAdapter();
    await dao.init();
  });

  tearDown(() async {
    await Hive.close();
    Hive.resetAdapters();
    await directory.delete(recursive: true);
  });

  Future<void> populateLists() async {
    final ProductList groceries = ProductList.user('Groceries');
    groceries.set(<String>['123', '456']);
    await dao.put(groceries);
    final ProductList other = ProductList.user('Café :: snacks');
    other.set(<String>['123']);
    await dao.put(other);
    await dao.put(ProductList.user('Empty'));
    await dao.put(ProductList.history());

    // Reproduce the truncated search key from #7788 alongside valid lists.
    await Hive.close();
    final LazyBox<dynamic> box = await Hive.openLazyBox<dynamic>(
      'barcodeLists',
    );
    final dynamic storedList = await box.get(DaoProductList.getKey(groceries));
    for (final dynamic key in <dynamic>[
      'http/searc',
      'unknown::aWdub3JlZA==',
      'user_backup::aWdub3JlZA==',
      42,
    ]) {
      await box.put(key, storedList);
    }
    await box.close();
    await dao.init();
  }

  group('history', () {
    Future<List<String>> read(ProductList list) async {
      await dao.get(list);
      return list.barcodes;
    }

    Future<void> scan(String barcode) async {
      await dao.push(ProductList.scanSession(), barcode);
      await dao.push(ProductList.scanHistory(), barcode);
      await dao.push(ProductList.history(), barcode);
    }

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      ScanTimes.reset();
    });

    test('Clear leaves no barcode behind, but keeps the user lists', () async {
      await scan('111');
      await scan('222');
      final ProductList groceries = ProductList.user('Groceries');
      groceries.set(<String>['222', '333']);
      await dao.put(groceries);

      // 222 is still in a list of the user: its page must not be deleted.
      expect(await dao.eraseHistory(), <String>['111']);

      expect(await read(ProductList.history()), isEmpty);
      expect(await read(ProductList.scanHistory()), isEmpty);
      expect(await read(ProductList.scanSession()), isEmpty);
      expect(await read(ProductList.user('Groceries')), <String>['222', '333']);
      expect(ScanTimes.of('111'), isNull);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('halalpal_scan_times'), isNull);
    });

    test('a product removed from it is forgotten everywhere', () async {
      await scan('111');
      await scan('222');
      await dao.set(ProductList.history(), '111', false);

      expect(await read(ProductList.scanHistory()), <String>['222']);
      expect(await read(ProductList.scanSession()), <String>['222']);
      expect(ScanTimes.of('111'), isNull);
      expect(ScanTimes.of('222'), isNotNull);
    });

    test('a scan in progress is not lost when another one lands', () async {
      await dao.push(ProductList.scanSession(), '222');
      await scan('111');

      expect(await read(ProductList.scanSession()), <String>['222', '111']);
    });

    test('what earlier versions left behind is dropped', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'halalpal_scan_times': '{"111":1000,"222":2000}',
      });
      await dao.push(ProductList.scanHistory(), '111');
      await scan('222');
      await dao.dropForgottenScans();

      expect(await read(ProductList.scanHistory()), <String>['222']);
      expect(ScanTimes.of('111'), isNull);
      expect(ScanTimes.of('222'), isNotNull);
    });
  });

  test('lists user lists without parsing unrelated database keys', () async {
    await populateLists();

    expect(
      dao.getUserLists(),
      unorderedEquals(<String>['Groceries', 'Café :: snacks', 'Empty']),
    );
  });

  test(
    'filters user lists by all requested barcodes despite unrelated keys',
    () async {
      await populateLists();

      expect(
        await dao.getUserListsWithBarcodes(<String>['123']),
        unorderedEquals(<String>['Groceries', 'Café :: snacks']),
      );
      expect(
        await dao.getUserListsWithBarcodes(<String>['123', '456']),
        <String>['Groceries'],
      );
      expect(await dao.getUserListsWithBarcodes(<String>['789']), isEmpty);
    },
  );
}
