import 'package:flutter_test/flutter_test.dart';
import 'package:scanner_shared/scanner_shared.dart';
import 'package:smooth_app/helpers/camera_helper.dart';
import 'package:smooth_app/helpers/global_vars.dart';

/// One scanner for all the tests, because the app accepts only one per run.
/// Each test sets what it answers: null means that the question fails.
class _Scanner extends MockedScanner {
  bool? back;
  bool? front;

  @override
  Future<bool> hasCamera({required bool front}) async =>
      (front ? this.front : back) ??
      (throw Exception('camera service unavailable'));
}

void main() {
  final _Scanner scanner = _Scanner();
  GlobalVars.barcodeScanner = scanner;

  test('two cameras are two cameras', () async {
    scanner
      ..back = true
      ..front = true;

    await CameraHelper.init();

    expect(CameraHelper.hasACamera, isTrue);
    expect(CameraHelper.hasMoreThanOneCamera, isTrue);
  });

  test('an empty camera answer still shows the scanner', () async {
    scanner
      ..back = false
      ..front = false;

    await CameraHelper.init();

    expect(CameraHelper.hasACamera, isTrue);
    expect(CameraHelper.hasMoreThanOneCamera, isFalse);
  });

  test('a camera question that fails counts as no camera', () async {
    scanner
      ..back = null
      ..front = true;

    await CameraHelper.init();

    expect(CameraHelper.hasACamera, isTrue);
    expect(CameraHelper.hasMoreThanOneCamera, isFalse);
  });

  test('if every question fails, the scanner is still shown', () async {
    scanner
      ..back = null
      ..front = null;

    await CameraHelper.init();

    expect(CameraHelper.hasACamera, isTrue);
    expect(CameraHelper.hasMoreThanOneCamera, isFalse);
  });
}
