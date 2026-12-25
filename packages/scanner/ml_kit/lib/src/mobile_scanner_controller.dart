import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:scanner_shared/scanner_shared.dart';

class MLKitScannerController implements CustomScannerController {
  MLKitScannerController(this._controller)
    : _torchState = ScannerTorchState(),
      _availableCamerasState = AvailableCamerasState(),
      _cameraFacingState = CameraFacingState();

  final MobileScannerController _controller;
  final ScannerTorchState _torchState;
  final AvailableCamerasState _availableCamerasState;
  final CameraFacingState _cameraFacingState;

  /// What was asked for last. A camera needs up to a few seconds to start, and
  /// people may have left the screen by then.
  bool _wanted = false;
  bool _isStarted = false;

  /// Whether the camera is being started or stopped right now.
  bool _busy = false;

  @override
  Future<void> start() {
    _wanted = true;
    return _catchUp();
  }

  @override
  Future<void> stop() {
    _wanted = false;
    return _catchUp();
  }

  /// Starts or stops the camera until it does what was asked for last. If a
  /// request got lost, a camera that nobody looks at would stay on, and one
  /// that is looked at would stay black.
  Future<void> _catchUp() async {
    if (_busy) {
      // The call that is at it looks at [_wanted] again before it ends.
      return;
    }
    _busy = true;
    try {
      while (_isStarted != _wanted) {
        await (_wanted ? _startCamera() : _stopCamera());
      }
    } catch (_) {
      // The camera did not start. The next request tries again.
    } finally {
      _busy = false;
    }
  }

  Future<void> _startCamera() async {
    _controller.addListener(_onControllerChanged);
    try {
      await _controller.start();
    } catch (_) {
      _controller.removeListener(_onControllerChanged);
      rethrow;
    }
    _isStarted = true;

    if (isTorchOn) {
      // Slight delay, because it doesn't always work if called immediately
      Future<void>.delayed(const Duration(milliseconds: 250), () {
        turnTorchOn();
      });
    }
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } catch (_) {
      // As good as stopped: a start works, and that is what counts.
    }
    _controller.removeListener(_onControllerChanged);
    _isStarted = false;
  }

  @override
  void onPause() {
    _wanted = false;
    _isStarted = false;
  }

  void _onControllerChanged() {
    _availableCamerasState.value = _controller.value.availableCameras ?? 0;
    _cameraFacingState.value = _controller.facing;
    _torchState.value = _controller.value.torchState;
  }

  MobileScannerController get controller => _controller;

  @override
  bool get isStarted => _isStarted;

  @override
  bool get hasTorch => _torchState.value != null;

  @override
  ValueNotifier<TorchState?> get hasTorchState => _torchState;

  // ugly
  @override
  bool get isTorchOn => _torchState.value == TorchState.on;

  @override
  void turnTorchOff() {
    if (isTorchOn) {
      unawaited(_controller.toggleTorch());
    }
  }

  @override
  void turnTorchOn() {
    if (!isTorchOn) {
      unawaited(_controller.toggleTorch());
    }
  }

  void toggleTorch() {
    if (isTorchOn) {
      turnTorchOff();
    } else {
      turnTorchOn();
    }
  }

  ValueNotifier<int> get availableCameras => _availableCamerasState;

  ValueNotifier<CameraFacing> get cameraFacing => _cameraFacingState;

  @override
  void toggleCamera() {
    _controller.switchCamera();
    if (_controller.facing == CameraFacing.front) {
      _torchState.value = null;
      _cameraFacingState.value = CameraFacing.front;
    } else if (_controller.facing == CameraFacing.front) {
      _torchState.value = TorchState.off;
      _cameraFacingState.value = CameraFacing.back;
    }
  }

  Future<void> dispose() => _controller.dispose();

  @override
  Widget buildCameraView({required void Function(String barcode) onScan}) =>
      MobileScanner(
        controller: _controller,
        placeholderBuilder: (_) =>
            const SizedBox.expand(child: ColoredBox(color: Colors.black)),
        onDetect: (BarcodeCapture capture) {
          final String? value = capture.barcodes.firstOrNull?.rawValue;
          if (value != null) {
            onScan(value);
          }
        },
      );
}

class ScannerTorchState extends ValueNotifier<TorchState?> {
  ScannerTorchState({TorchState? value}) : super(value);
}

class AvailableCamerasState extends ValueNotifier<int> {
  AvailableCamerasState() : super(0);
}

class CameraFacingState extends ValueNotifier<CameraFacing> {
  CameraFacingState() : super(CameraFacing.back);
}
