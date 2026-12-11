import 'dart:typed_data';
import 'dart:ui' as ui;

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import 'qr_painter.dart';

/// Rasterises QR codes using the same painter that is shown on screen.
class QRRenderer {
  const QRRenderer._();

  /// Draws the QR into an image of [size]×[size] pixels. [margin] adds extra
  /// space (in pixels) around the artwork, filled with the background colour
  /// unless the style is transparent.
  static Future<ui.Image> toImage(
    QRMatrix matrix,
    QRStyle style, {
    required int size,
    double margin = 0,
  }) async {
    if (size < 16 || size > 16384) {
      throw const QRException(QRErrorCode.exportFailed, 'Image size must be 16–16384 pixels.');
    }
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));
    if (!style.transparentBackground && margin > 0) {
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
        ui.Paint()..color = style.backgroundColor,
      );
    }
    final inner = size - 2 * margin;
    if (inner < 16) {
      throw const QRException(QRErrorCode.exportFailed, 'Margin is too large for this size.');
    }
    canvas.translate(margin, margin);
    QRPainter(matrix: matrix, style: style).paintSquare(canvas, inner);
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(size, size);
    } finally {
      picture.dispose();
    }
  }

  /// PNG bytes.
  static Future<Uint8List> toPng(
    QRMatrix matrix,
    QRStyle style, {
    required int size,
    double margin = 0,
  }) async {
    final image = await toImage(matrix, style, size: size, margin: margin);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw const QRException(QRErrorCode.exportFailed, 'PNG encoding failed.');
      }
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  }

  /// Straight RGBA pixels.
  static Future<Uint8List> toRgba(
    QRMatrix matrix,
    QRStyle style, {
    required int size,
    double margin = 0,
  }) async {
    final image = await toImage(matrix, style, size: size, margin: margin);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw const QRException(QRErrorCode.exportFailed, 'Pixel readback failed.');
      }
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } finally {
      image.dispose();
    }
  }
}
