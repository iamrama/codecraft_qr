import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_scan_config.dart';
import '../models/qr_scan_result.dart';
import 'qr_scanner_engine.dart';

/// Default engine: ML Kit on Android, AVFoundation on iOS.
class MobileScannerEngine implements QRScannerEngine {
  MobileScannerEngine(QRScanConfig config) : _config = config {
    _state.value = QRScannerEngineState(facing: config.facing, zoom: config.initialZoom);
    _controller = MobileScannerController(
      facing: config.facing == QRCameraFacing.back ? CameraFacing.back : CameraFacing.front,
      torchEnabled: config.torchOnStart,
      formats: config.detectBarcodes ? const <BarcodeFormat>[] : const [BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.normal,
      autoStart: false,
    );
    _sub = _controller.barcodes.listen(_onCapture);
    _controller.addListener(_onControllerChanged);
  }

  final QRScanConfig _config;
  late final MobileScannerController _controller;
  StreamSubscription<BarcodeCapture>? _sub;
  final StreamController<List<QRScanResult>> _out = StreamController.broadcast();
  final ValueNotifier<QRScannerEngineState> _state = ValueNotifier(const QRScannerEngineState());
  bool _disposed = false;

  @override
  Stream<List<QRScanResult>> get detections => _out.stream;

  @override
  ValueListenable<QRScannerEngineState> get state => _state;

  static QRScanResult? _convert(Barcode b, QRScanSource source) {
    final raw = b.rawValue;
    if (raw == null || raw.isEmpty) return null;
    return QRScanResult(
      rawValue: raw,
      format: b.format.name,
      source: source,
      corners: b.corners,
    );
  }

  void _onCapture(BarcodeCapture capture) {
    if (_disposed) return;
    final list = <QRScanResult>[
      for (final b in capture.barcodes)
        if (_convert(b, QRScanSource.camera) case final r?) r,
    ];
    if (list.isNotEmpty) _out.add(list);
  }

  void _onControllerChanged() {
    if (_disposed) return;
    final e = _controller.value.error;
    if (e != null) {
      _state.value = _state.value.copyWith(running: false, error: _mapError(e));
    }
  }

  static QRException _mapError(MobileScannerException e) {
    switch (e.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return QRException(
          QRErrorCode.cameraPermissionDenied,
          'Camera permission was denied. Allow camera access in system settings.',
          cause: e,
        );
      case MobileScannerErrorCode.unsupported:
        return QRException(QRErrorCode.cameraUnavailable, 'No usable camera on this device.', cause: e);
      default:
        return QRException(QRErrorCode.scannerUnavailable, 'The camera could not be started.', cause: e);
    }
  }

  @override
  Widget buildPreview(BuildContext context, {Rect? scanWindow}) =>
      MobileScanner(controller: _controller, scanWindow: scanWindow, fit: BoxFit.cover);

  @override
  Future<void> start() async {
    if (_disposed) return;
    try {
      _state.value = _state.value.copyWith(clearError: true);
      await _controller.start();
      _state.value = _state.value.copyWith(running: true, clearError: true);
      if (_config.initialZoom > 0) await setZoom(_config.initialZoom);
    } on MobileScannerException catch (e) {
      _state.value = _state.value.copyWith(running: false, error: _mapError(e));
    } catch (e) {
      _state.value = _state.value.copyWith(
        running: false,
        error: QRException(QRErrorCode.scannerUnavailable, 'The camera could not be started.', cause: e),
      );
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _controller.stop();
    } catch (_) {}
    _state.value = _state.value.copyWith(running: false, torchOn: false);
  }

  @override
  Future<void> setTorch(bool on) async {
    if (_disposed || on == _state.value.torchOn) return;
    try {
      await _controller.toggleTorch();
      _state.value = _state.value.copyWith(torchOn: on);
    } catch (_) {
      // Torch not available (e.g. front camera) – keep state unchanged.
    }
  }

  @override
  Future<void> switchCamera() async {
    if (_disposed) return;
    try {
      await _controller.switchCamera();
      final next = _state.value.facing == QRCameraFacing.back ? QRCameraFacing.front : QRCameraFacing.back;
      _state.value = _state.value.copyWith(facing: next, torchOn: false, zoom: 0);
    } catch (_) {}
  }

  @override
  Future<void> setZoom(double zoom) async {
    if (_disposed) return;
    final z = zoom.clamp(0.0, 1.0);
    try {
      await _controller.setZoomScale(z);
      _state.value = _state.value.copyWith(zoom: z);
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _controller.removeListener(_onControllerChanged);
    await _sub?.cancel();
    await _out.close();
    _state.dispose();
    await _controller.dispose();
  }

  /// Native analysis of an image file (ML Kit / Vision). Can return several
  /// codes. Does not need the camera.
  static Future<List<QRScanResult>> analyzeFile(String path, {bool allFormats = false}) async {
    final c = MobileScannerController(
      autoStart: false,
      formats: allFormats ? const <BarcodeFormat>[] : const [BarcodeFormat.qrCode],
    );
    try {
      final capture = await c.analyzeImage(path);
      if (capture == null) return const [];
      return [
        for (final b in capture.barcodes)
          if (_convert(b, QRScanSource.image) case final r?) r,
      ];
    } finally {
      await c.dispose();
    }
  }
}
