import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import '../encoder/qr_encoder.dart';
import '../exporter/qr_exporter.dart';
import '../parser/qr_parser.dart';
import '../validator/qr_validator.dart';
import 'enums.dart';
import 'parsed_qr.dart';
import 'qr_export_config.dart';
import 'qr_matrix.dart';
import 'qr_style.dart';
import 'qr_validation_result.dart';

/// A generated QR code: encoded matrix + style, ready to display or export.
///
/// Instances are immutable. Create them with `CodeCraftQR.generate`.
@immutable
class QRResult {
  QRResult({
    required this.data,
    required this.matrix,
    required this.style,
    required this.type,
    required this.title,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Encoded text. May contain secrets (Wi-Fi password) – never logged.
  final String data;
  final QRMatrix matrix;
  final QRStyle style;
  final QRContentType type;
  final String title;
  final DateTime createdAt;

  /// QR version (1–40).
  int get version => matrix.version;

  /// Same data with another style. Re-encodes when the error-correction
  /// level changed.
  QRResult withStyle(QRStyle newStyle) {
    final m = newStyle.errorCorrection == matrix.errorCorrection
        ? matrix
        : QREncoder.encode(data, errorCorrection: newStyle.errorCorrection);
    return QRResult(
      data: data,
      matrix: m,
      style: newStyle,
      type: type,
      title: title,
      createdAt: createdAt,
    );
  }

  /// PNG bytes (default 1024 px).
  Future<Uint8List> toPng([QRExportConfig config = const QRExportConfig()]) =>
      QRExporter.toPng(matrix, style, config.copyWith(format: QRExportFormat.png));

  /// Safe, self-contained SVG text.
  Future<String> toSvg([QRExportConfig config = const QRExportConfig()]) =>
      QRExporter.toSvg(matrix, style, config.copyWith(format: QRExportFormat.svg));

  /// Single-page PDF.
  Future<Uint8List> toPdf([QRExportConfig config = const QRExportConfig()]) =>
      QRExporter.toPdf(matrix, style, config.copyWith(format: QRExportFormat.pdf));

  /// Writes the export described by [config] to [path] (file or directory).
  Future<File> saveToFile(String path, [QRExportConfig config = const QRExportConfig()]) =>
      QRExporter.saveToFile(matrix, style, config, path);

  /// Shares the export through the system share sheet.
  Future<void> share({
    QRExportConfig config = const QRExportConfig(),
    String? text,
    Rect? sharePositionOrigin,
  }) =>
      QRExporter.share(matrix, style, config, text: text, sharePositionOrigin: sharePositionOrigin);

  /// Fast checks without rendering.
  QRValidationResult validateQuick({QRValidationOptions options = const QRValidationOptions()}) =>
      QRValidator.validateSync(matrix, style, options);

  /// Full readability validation, including a decode test of the rendered
  /// image by an independent decoder.
  Future<QRValidationResult> validate({QRValidationOptions options = const QRValidationOptions()}) =>
      QRValidator.validate(matrix, style, expectedData: data, options: options);

  /// Parsed view of [data].
  ParsedQR get parsed => QRParser.parse(data);

  /// Never prints [data].
  @override
  String toString() => 'QRResult(${type.name}, v$version ${matrix.errorCorrection.letter})';
}
