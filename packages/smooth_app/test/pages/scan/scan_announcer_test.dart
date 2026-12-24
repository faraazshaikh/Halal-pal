import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smooth_app/pages/scan/scan_announcer.dart';

void main() {
  testWidgets('a result is spoken once, and again only when it changes', (
    WidgetTester tester,
  ) async {
    Future<List<String>> show(String? message) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AnnounceOnce(message: message, child: const SizedBox()),
        ),
      );
      await tester.pump();
      return tester
          .takeAnnouncements()
          .map((CapturedAccessibilityAnnouncement a) => a.message)
          .toList();
    }

    expect(await show(null), isEmpty);
    expect(await show('Haram.'), <String>['Haram.']);
    expect(await show('Haram.'), isEmpty);
    // Another card was looked at, then this one again.
    expect(await show(null), isEmpty);
    expect(await show('Haram.'), <String>['Haram.']);
    expect(await show('Mushbooh.'), <String>['Mushbooh.']);
  });
}
