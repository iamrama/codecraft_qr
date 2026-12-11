import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Options for exporting a QR code.
@immutable
class QRExportConfig {
  const QRExportConfig({
    this.format = QRExportFormat.png,
    this.size = 1024,
    this.margin = 0,
    this.transparentBackground = false,
    this.printReady = false,
    this.printSizeMm = 50,
    this.dpi = 300,
    this.fileName,
  });

  final QRExportFormat format;

  /// Output side in pixels (PNG) or SVG user units. 64–8192.
  final int size;

  /// Extra margin around the artwork in output pixels.
  final double margin;

  /// Keep the background transparent (PNG, SVG, PDF).
  final bool transparentBackground;

  /// When true, the pixel size is derived from [printSizeMm] and [dpi] and the
  /// PDF page is exactly [printSizeMm] wide.
  final bool printReady;

  /// Physical side length for print output.
  final double printSizeMm;
  final int dpi;

  /// File name without extension used by `saveToFile`/`share`.
  final String? fileName;

  /// Effective side in pixels.
  int get pixelSize {
    final px = printReady ? (printSizeMm / 25.4 * dpi).ceil() : size;
    return px.clamp(64, 8192);
  }

  /// Margin clamped so that artwork keeps at least half of the image.
  double get effectiveMargin => math.max(0, math.min(margin, pixelSize / 4));

  QRExportConfig copyWith({
    QRExportFormat? format,
    int? size,
    double? margin,
    bool? transparentBackground,
    bool? printReady,
    double? printSizeMm,
    int? dpi,
    String? fileName,
  }) =>
      QRExportConfig(
        format: format ?? this.format,
        size: size ?? this.size,
        margin: margin ?? this.margin,
        transparentBackground: transparentBackground ?? this.transparentBackground,
        printReady: printReady ?? this.printReady,
        printSizeMm: printSizeMm ?? this.printSizeMm,
        dpi: dpi ?? this.dpi,
        fileName: fileName ?? this.fileName,
      );
}
