import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_scan_config.dart';
import '../models/qr_scan_result.dart';

/// Observable hardware state of a scanner engine.
@immutable
class QRScannerEngineState {
  const QRScannerEngineState({
    this.running = false,
    this.torchOn = false,
    this.facing = QRCameraFacing.back,
    this.zoom = 0,
    this.error,
  });

  final bool running;
  final bool torchOn;
  final QRCameraFacing facing;
  final double zoom;
  final QRException? error;

  QRScannerEngineState copyWith({
    bool? running,
    bool? torchOn,
    QRCameraFacing? facing,
    double? zoom,
    QRException? error,
    bool clearError = false,
  }) =>
      QRScannerEngineState(
        running: running ?? this.running,
        torchOn: torchOn ?? this.torchOn,
        facing: facing ?? this.facing,
        zoom: zoom ?? this.zoom,
        error: clearError ? null : (error ?? this.error),
      );
}

/// Creates an engine for a configuration.
typedef QRScannerEngineFactory = QRScannerEngine Function(QRScanConfig config);

/// Decoder + camera backend. The default implementation uses ML Kit
/// (Android) and AVFoundation / Vision (iOS) through `mobile_scanner`.
/// Implement this class to plug in a different scanner.
abstract class QRScannerEngine {
  /// Raw detections (already converted; may contain the same code repeatedly).
  Stream<List<QRScanResult>> get detections;

  ValueListenable<QRScannerEngineState> get state;

  /// Camera preview widget.
  Widget buildPreview(BuildContext context, {Rect? scanWindow});

  Future<void> start();
  Future<void> stop();
  Future<void> setTorch(bool on);
  Future<void> switchCamera();

  /// [zoom] in 0.0–1.0.
  Future<void> setZoom(double zoom);
  Future<void> dispose();
}

/// Decodes the image at [path] with a native decoder.
typedef QRNativeImageAnalyzer = Future<List<QRScanResult>> Function(String path);
