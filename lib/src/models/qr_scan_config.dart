import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Scanner configuration.
@immutable
class QRScanConfig {
  const QRScanConfig({
    this.mode = QRScanMode.single,
    this.facing = QRCameraFacing.back,
    this.torchOnStart = false,
    this.initialZoom = 0,
    this.duplicateInterval = const Duration(seconds: 2),
    this.pauseAfterScan = true,
    this.detectBarcodes = false,
    this.scanAreaFraction = 0.7,
    this.restrictToScanArea = false,
  });

  /// [QRScanMode.single] stops after the first accepted result.
  final QRScanMode mode;
  final QRCameraFacing facing;
  final bool torchOnStart;

  /// Zoom 0.0 (none) – 1.0 (maximum).
  final double initialZoom;

  /// The same payload is ignored again for this long (continuous mode).
  final Duration duplicateInterval;

  /// Pause detection after a result in single mode.
  final bool pauseAfterScan;

  /// Also detect 1D/2D barcodes (EAN, Code128, PDF417 …). Optional extension.
  final bool detectBarcodes;

  /// Side of the scan frame relative to the preview's short side.
  final double scanAreaFraction;

  /// Only decode codes inside the scan frame.
  final bool restrictToScanArea;

  QRScanConfig copyWith({
    QRScanMode? mode,
    QRCameraFacing? facing,
    bool? torchOnStart,
    double? initialZoom,
    Duration? duplicateInterval,
    bool? pauseAfterScan,
    bool? detectBarcodes,
    double? scanAreaFraction,
    bool? restrictToScanArea,
  }) =>
      QRScanConfig(
        mode: mode ?? this.mode,
        facing: facing ?? this.facing,
        torchOnStart: torchOnStart ?? this.torchOnStart,
        initialZoom: initialZoom ?? this.initialZoom,
        duplicateInterval: duplicateInterval ?? this.duplicateInterval,
        pauseAfterScan: pauseAfterScan ?? this.pauseAfterScan,
        detectBarcodes: detectBarcodes ?? this.detectBarcodes,
        scanAreaFraction: scanAreaFraction ?? this.scanAreaFraction,
        restrictToScanArea: restrictToScanArea ?? this.restrictToScanArea,
      );
}
