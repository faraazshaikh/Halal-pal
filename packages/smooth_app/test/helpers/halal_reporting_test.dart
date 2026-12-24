import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smooth_app/helpers/halal_reporting.dart';

void main() {
  late List<http.Request> sent;

  void setUpReporting({required bool crash, required bool usage}) {
    sent = <http.Request>[];
    HalalReporting.configure(
      crash: crash,
      usage: usage,
      version: '1.1.0+9',
      url: Uri.parse('https://example.test/hook'),
      sendInDebug: true,
      clientFactory: () => MockClient((http.Request request) async {
        sent.add(request);
        return http.Response('ok', 200);
      }),
    );
  }

  group('crash reports', () {
    test(
      'are sent when the switch is on, with no email address in them',
      () async {
        setUpReporting(crash: true, usage: false);
        await HalalReporting.reportCrash(
          StateError('boom'),
          StackTrace.fromString('#0 main'),
        );
        expect(sent, hasLength(1));
        expect(sent.single.url.toString(), 'https://example.test/hook');
        expect(sent.single.headers['x-halalpal-key'], HalalReporting.appKey);
        final Map<String, dynamic> body =
            jsonDecode(sent.single.body) as Map<String, dynamic>;
        expect(body['kind'], 'crash');
        expect(body['app'], '1.1.0+9');
        expect(body['error'], contains('boom'));
        expect(sent.single.body, isNot(contains('@')));
      },
    );

    test('are not sent when the switch is off', () async {
      setUpReporting(crash: false, usage: true);
      await HalalReporting.reportCrash(StateError('boom'), null);
      expect(sent, isEmpty);
    });

    test('the same error is sent once and at most five are sent', () async {
      setUpReporting(crash: true, usage: false);
      await HalalReporting.reportCrash(StateError('same'), null);
      await HalalReporting.reportCrash(StateError('same'), null);
      expect(sent, hasLength(1));
      for (int i = 0; i < 10; i++) {
        await HalalReporting.reportCrash(StateError('different $i'), null);
      }
      expect(sent, hasLength(5));
    });

    test('carry no barcode, web address path or email', () async {
      setUpReporting(crash: true, usage: false);
      await HalalReporting.reportCrash(
        StateError(
          'no product for code3017620422003 at '
          'https://world.openfoodfacts.org/api/v3/product/3017620422003.json'
          '?search_terms=pork+pie, picture '
          '/images/products/301/762/042/2003/front.jpg, '
          'text 01030176204220031719112510AB, user someone@example.com, line 42',
        ),
        StackTrace.fromString(
          '#0 load (package:smooth_app/a.dart:12:34) 3017620422003',
        ),
      );
      final String body = sent.single.body;
      expect(body, isNot(contains('3017620422003')));
      expect(body, isNot(contains('30176204220031')));
      expect(body, isNot(contains('2003')));
      expect(body, isNot(contains('pork')));
      expect(body, isNot(contains('someone')));
      // What is needed to fix the problem is still there.
      expect(body, contains('https://world.openfoodfacts.org/...'));
      expect(body, contains('line 42'));
      expect(body, contains('package:smooth_app/a.dart:12:34'));
    });

    test('keep the addresses of a release stack trace', () {
      const String frame =
          '#00 abs 0000007a12345678 virt 00000000003b2f11 '
          '_kDartIsolateSnapshotInstructions+0x1234567';
      expect(HalalReporting.scrub(frame), frame);
    });

    test('do not repeat the data that could not be read', () async {
      setUpReporting(crash: true, usage: false);
      await HalalReporting.reportCrash(
        const FormatException('Unexpected character', 'secret page text', 3),
        null,
      );
      expect(sent.single.body, contains('Unexpected character'));
      expect(sent.single.body, isNot(contains('secret')));
    });

    test('are not sent for a lost connection', () async {
      setUpReporting(crash: true, usage: false);
      for (final Object error in <Object>[
        const SocketException('Failed host lookup'),
        const HttpException('closed'),
        const HandshakeException('bad'),
        TimeoutException('slow'),
        http.ClientException('gone'),
        NetworkImageLoadException(
          statusCode: 404,
          uri: Uri.parse('https://images.example/3017620422003.jpg'),
        ),
      ]) {
        await HalalReporting.reportCrash(error, null);
      }
      expect(sent, isEmpty);
      // A problem with a file on the phone is a real one.
      await HalalReporting.reportCrash(
        const FileSystemException('disk full'),
        null,
      );
      expect(sent, hasLength(1));
    });

    test('a failing server never throws', () async {
      HalalReporting.configure(
        crash: true,
        usage: false,
        sendInDebug: true,
        clientFactory: () =>
            MockClient((http.Request request) async => throw Exception('down')),
      );
      await HalalReporting.reportCrash(StateError('boom'), null);
    });
  });

  group('usage', () {
    test('is queued and sent on flush when the switch is on', () async {
      setUpReporting(crash: false, usage: true);
      HalalReporting.trackUsage('tab', <String, String>{'name': 'history'});
      HalalReporting.trackVerdict('123', 'mushbooh');
      HalalReporting.trackVerdict('123', 'mushbooh');
      await HalalReporting.flush();
      expect(sent, hasLength(1));
      final Map<String, dynamic> body =
          jsonDecode(sent.single.body) as Map<String, dynamic>;
      expect(body['kind'], 'usage');
      expect(body['events'] as List<dynamic>, hasLength(2));
      expect(sent.single.body, isNot(contains('123')));
    });

    test('is dropped when the switch is off', () async {
      setUpReporting(crash: true, usage: false);
      HalalReporting.trackUsage('tab');
      await HalalReporting.flush();
      expect(sent, isEmpty);
    });
  });
}
