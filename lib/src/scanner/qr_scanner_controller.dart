import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_scan_config.dart';
import '../models/qr_scan_result.dart';
import 'mobile_scanner_engine.dart';
import 'qr_scanner_engine.dart';

/// Immutable snapshot of the scanner.
@immutable
class QRScannerValue {
  const QRScannerValue({
    this.running = false,
    this.paused = false,
    this.torchOn = false,
    this.facing = QRCameraFacing.back,
    this.zoom = 0,
    this.error,
    this.scanCount = 0,
  });

  final bool running;
  final bool paused;
  final bool torchOn;
  final QRCameraFacing facing;
  final double zoom;
  final QRException? error;

  /// Number of accepted (non-duplicate) results since creation.
  final int scanCount;

  QRScannerValue copyWith({
    bool? running,
    bool? paused,
    bool? torchOn,
    QRCameraFacing? facing,
    double? zoom,
    QRException? error,
    bool clearError = false,
    int? scanCount,
  }) =>
      QRScannerValue(
        running: running ?? this.running,
        paused: paused ?? this.paused,
        torchOn: torchOn ?? this.torchOn,
        facing: facing ?? this.facing,
        zoom: zoom ?? this.zoom,
        error: clearError ? null : (error ?? this.error),
        scanCount: scanCount ?? this.scanCount,
      );
}

/// Controls a camera scanner: start/stop, pause/resume, flash, camera switch,
/// zoom, duplicate prevention, single or continuous scanning.
///
/// Show the preview with `QRScannerView(controller: controller)`.
class QRScannerController {
  QRScannerController({
    this.config = const QRScanConfig(),
    QRScannerEngineFactory? engineFactory,
    this.onResult,
  }) : _engine = (engineFactory ?? MobileScannerEngine.new)(config) {
    _value.value = QRScannerValue(facing: config.facing, zoom: config.initialZoom);
    _detections = _engine.detections.listen(_onDetections);
    _engine.state.addListener(_syncEngineState);
  }

  final QRScanConfig config;
  final QRScannerEngine _engine;

  /// Called for every accepted result (in addition to [results]).
  void Function(QRScanResult result)? onResult;

  final ValueNotifier<QRScannerValue> _value = ValueNotifier(const QRScannerValue());
  final StreamController<QRScanResult> _results = StreamController.broadcast();
  final Map<String, DateTime> _recent = {};
  StreamSubscription<List<QRScanResult>>? _detections;
  bool _disposed = false;

  /// Observable state.
  ValueListenable<QRScannerValue> get value => _value;

  /// Accepted scan results.
  Stream<QRScanResult> get results => _results.stream;

  /// Camera preview widget (used by `QRScannerView`).
  Widget buildPreview(BuildContext context, {Rect? scanWindow}) =>
      _engine.buildPreview(context, scanWindow: scanWindow);

  void _syncEngineState() {
    if (_disposed) return;
    final s = _engine.state.value;
    _value.value = _value.value.copyWith(
      running: s.running,
      torchOn: s.torchOn,
      facing: s.facing,
      zoom: s.zoom,
      error: s.error,
      clearError: s.error == null,
    );
  }

  void _onDetections(List<QRScanResult> list) {
    if (_disposed || _value.value.paused) return;
    final now = DateTime.now();
    _recent.removeWhere((_, t) => now.difference(t) > config.duplicateInterval * 4);
    for (final r in list) {
      if (!config.detectBarcodes && !r.isQr) continue;
      final last = _recent[r.rawValue];
      if (last != null && now.difference(last) < config.duplicateInterval) continue;
      _recent[r.rawValue] = now;
      _value.value = _value.value.copyWith(scanCount: _value.value.scanCount + 1);
      _results.add(r);
      onResult?.call(r);
      if (config.mode == QRScanMode.single) {
        if (config.pauseAfterScan) pause();
        break;
      }
    }
  }

  /// Starts the camera. Permission is requested by the platform on first use;
  /// a denial is reported through [value] (`error.code ==
  /// QRErrorCode.cameraPermissionDenied`).
  Future<void> start() async {
    if (_disposed) return;
    _value.value = _value.value.copyWith(paused: false);
    await _engine.start();
  }

  Future<void> stop() => _engine.stop();

  /// Ignores detections while keeping the preview alive.
  void pause() {
    if (_disposed) return;
    _value.value = _value.value.copyWith(paused: true);
  }

  /// Resumes detection and forgets recently seen codes.
  void resume() {
    if (_disposed) return;
    _recent.clear();
    _value.value = _value.value.copyWith(paused: false);
  }

  Future<void> toggleFlash() => _engine.setTorch(!_value.value.torchOn);
  Future<void> setFlash(bool on) => _engine.setTorch(on);
  Future<void> switchCamera() => _engine.switchCamera();

  /// Zoom from 0.0 to 1.0.
  Future<void> setZoom(double zoom) => _engine.setZoom(zoom);

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _engine.state.removeListener(_syncEngineState);
    await _detections?.cancel();
    await _results.close();
    await _engine.dispose();
    _value.dispose();
  }
}
