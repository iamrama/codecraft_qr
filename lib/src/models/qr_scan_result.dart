import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../parser/qr_parser.dart';
import 'enums.dart';
import 'parsed_qr.dart';

/// A decoded code from the camera or an image.
@immutable
class QRScanResult {
  QRScanResult({
    required this.rawValue,
    this.format = 'qrCode',
    this.source = QRScanSource.camera,
    DateTime? timestamp,
    List<Offset> corners = const [],
    ParsedQR? parsed,
  })  : timestamp = timestamp ?? DateTime.now(),
        corners = List.unmodifiable(corners),
        parsed = parsed ?? QRParser.parse(rawValue);

  /// Decoded text.
  final String rawValue;

  /// Barcode symbology name, `qrCode` for QR.
  final String format;
  final QRScanSource source;
  final DateTime timestamp;

  /// Corner points in preview coordinates when available.
  final List<Offset> corners;

  /// Structured interpretation of [rawValue].
  final ParsedQR parsed;

  bool get isQr => format == 'qrCode';

  @override
  String toString() => 'QRScanResult($format, ${parsed.type.name})';
}

/// Input for image scanning.
class QRImageSource {
  /// Image at a file system path (PNG or JPEG).
  const QRImageSource.path(String this.path) : bytes = null;

  /// Encoded PNG/JPEG bytes.
  const QRImageSource.bytes(Uint8List this.bytes) : path = null;

  final String? path;
  final Uint8List? bytes;
}
