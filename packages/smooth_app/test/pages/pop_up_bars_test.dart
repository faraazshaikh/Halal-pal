import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smooth_app/generic_lib/widgets/smooth_snackbar.dart';
import 'package:smooth_app/pages/page_manager.dart';

/// Flutter keeps a bar that has a button on the screen until it is closed. It
/// would cover the bottom of every page, so ours must go away by themselves.
void main() {
  final Map<String, SnackBar Function(BuildContext)> bars =
      <String, SnackBar Function(BuildContext)>{
        'the update message': (BuildContext context) =>
            updateMessage(context, '9.9.9 (build 9999)'),
        'the bar with Undo': (BuildContext context) => SmoothFloatingSnackbar(
          content: const Text('Removed'),
          persist: barStays(context),
          action: SnackBarAction(label: 'Undo', onPressed: () {}),
        ),
      };

  Future<void> show(
    WidgetTester tester,
    SnackBar Function(BuildContext) bar, {
    required bool screenReader,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(accessibleNavigation: screenReader),
              child: Builder(
                builder: (BuildContext context) => TextButton(
                  onPressed: () =>
                      ScaffoldMessenger.of(context).showSnackBar(bar(context)),
                  child: const Text('Show'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
  }

  for (final String name in bars.keys) {
    testWidgets('$name goes away by itself', (WidgetTester tester) async {
      await show(tester, bars[name]!, screenReader: false);
      expect(find.bySubtype<SnackBar>(), findsOneWidget);

      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.bySubtype<SnackBar>(), findsOneWidget, reason: 'too short');

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.bySubtype<SnackBar>(), findsNothing);
    });

    testWidgets('$name waits for people who use a screen reader', (
      WidgetTester tester,
    ) async {
      await show(tester, bars[name]!, screenReader: true);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.bySubtype<SnackBar>(), findsOneWidget);
    });
  }
}
