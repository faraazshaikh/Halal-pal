import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_ml_kit/src/mobile_scanner_controller.dart';

/// Stands in for the camera of the phone, which takes its time.
class _SlowCamera extends MobileScannerPlatform {
  static const Duration time = Duration(seconds: 1);

  bool isOn = false;
  int starts = 0;

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    starts++;
    await Future<void>.delayed(time);
    isOn = true;
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      numberOfCameras: 1,
      size: Size(480, 640),
    );
  }

  @override
  Future<void> stop() async {
    await Future<void>.delayed(time);
    isOn = false;
  }

  @override
  Future<void> dispose() async => isOn = false;

  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Widget buildCameraView() => const SizedBox();

  @override
  Stream<BarcodeCapture?> get barcodesStream =>
      const Stream<BarcodeCapture?>.empty();

  @override
  Stream<TorchState> get torchStateStream => const Stream<TorchState>.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream<double>.empty();
}

void main() {
  late _SlowCamera camera;

  setUp(() {
    camera = _SlowCamera();
    MobileScannerPlatform.instance = camera;
    MobileScannerController.resetPlatformSessionOwner();
  });

  // To be called inside the test: its clock does not reach anything that was
  // made before.
  MLKitScannerController newController() {
    final MLKitScannerController controller = MLKitScannerController(
      MobileScannerController(autoStart: false),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  Future<void> openScanScreen(
    WidgetTester tester,
    MLKitScannerController controller,
  ) => tester.pumpWidget(
    MaterialApp(home: MobileScanner(controller: controller.controller)),
  );

  /// Long enough for the camera to start, stop and start again.
  Future<void> waitForTheCamera(WidgetTester tester) async {
    for (int i = 0; i < 8; i++) {
      await tester.pump(_SlowCamera.time);
    }
  }

  testWidgets('the camera starts, and starts once', (
    WidgetTester tester,
  ) async {
    final MLKitScannerController controller = newController();
    await openScanScreen(tester, controller);
    unawaited(controller.start());
    unawaited(controller.start());
    await waitForTheCamera(tester);
    unawaited(controller.start());
    await waitForTheCamera(tester);

    expect(camera.isOn, isTrue);
    expect(controller.isStarted, isTrue);
    expect(camera.starts, 1);
  });

  testWidgets('whoever leaves while it starts leaves it switched off', (
    WidgetTester tester,
  ) async {
    final MLKitScannerController controller = newController();
    await openScanScreen(tester, controller);
    unawaited(controller.start());
    await tester.pump(_SlowCamera.time ~/ 2);
    unawaited(controller.stop());
    await waitForTheCamera(tester);

    expect(camera.starts, 1);
    expect(camera.isOn, isFalse);
    expect(controller.isStarted, isFalse);
  });

  testWidgets('whoever comes back while it stops finds it switched on', (
    WidgetTester tester,
  ) async {
    final MLKitScannerController controller = newController();
    await openScanScreen(tester, controller);
    unawaited(controller.start());
    await waitForTheCamera(tester);
    unawaited(controller.stop());
    await tester.pump(_SlowCamera.time ~/ 2);
    unawaited(controller.start());
    await waitForTheCamera(tester);

    expect(camera.starts, 2);
    expect(camera.isOn, isTrue);
    expect(controller.isStarted, isTrue);
  });

  testWidgets('of two requests at the same moment, the last one counts', (
    WidgetTester tester,
  ) async {
    final MLKitScannerController controller = newController();
    await openScanScreen(tester, controller);
    unawaited(controller.start());
    await waitForTheCamera(tester);
    unawaited(controller.start());
    unawaited(controller.stop());
    await waitForTheCamera(tester);
    expect(camera.isOn, isFalse);

    unawaited(controller.stop());
    unawaited(controller.start());
    await waitForTheCamera(tester);
    expect(camera.isOn, isTrue);
  });

  testWidgets('after a start that failed, the next one works', (
    WidgetTester tester,
  ) async {
    final MLKitScannerController controller = newController();
    // Without a scan screen the camera refuses to start.
    unawaited(controller.start());
    await waitForTheCamera(tester);
    expect(camera.starts, 0);
    expect(controller.isStarted, isFalse);

    await openScanScreen(tester, controller);
    unawaited(controller.start());
    await waitForTheCamera(tester);
    expect(camera.isOn, isTrue);
  });
}
