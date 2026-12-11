import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_export_config.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import '../renderer/qr_renderer.dart';
import 'svg_builder.dart';

/// Offline export engine for PNG, SVG and PDF.
class QRExporter {
  const QRExporter._();

  static QRStyle _style(QRStyle s, QRExportConfig c) =>
      c.transparentBackground ? s.copyWith(transparentBackground: true) : s;

  /// PNG bytes.
  static Future<Uint8List> toPng(QRMatrix m, QRStyle s, QRExportConfig c) =>
      QRRenderer.toPng(m, _style(s, c), size: c.pixelSize, margin: c.effectiveMargin);

  /// SVG text.
  static Future<String> toSvg(QRMatrix m, QRStyle s, QRExportConfig c) =>
      QRSvgBuilder.build(m, _style(s, c), size: c.pixelSize, margin: c.effectiveMargin);

  /// PDF bytes: one square page, [QRExportConfig.printSizeMm] wide when
  /// [QRExportConfig.printReady], else 60 mm.
  static Future<Uint8List> toPdf(QRMatrix m, QRStyle s, QRExportConfig c) async {
    final png = await toPng(m, s, c);
    final side = (c.printReady ? c.printSizeMm : 60.0) * PdfPageFormat.mm;
    final doc = pw.Document(title: 'QR code', creator: 'CodeCraft QR');
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(side, side),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ),
    );
    return doc.save();
  }

  /// Bytes for [c.format].
  static Future<Uint8List> export(QRMatrix m, QRStyle s, QRExportConfig c) async {
    try {
      switch (c.format) {
        case QRExportFormat.png:
          return await toPng(m, s, c);
        case QRExportFormat.svg:
          return Uint8List.fromList(utf8.encode(await toSvg(m, s, c)));
        case QRExportFormat.pdf:
          return await toPdf(m, s, c);
      }
    } on QRException {
      rethrow;
    } catch (e) {
      throw QRException(QRErrorCode.exportFailed, 'Export failed.', cause: e);
    }
  }

  /// Removes characters that are unsafe in file names.
  static String sanitizeFileName(String name, {String fallback = 'qr'}) {
    final cleaned = name
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^[._]+|[._]+$'), '');
    final cut = cleaned.length > 80 ? cleaned.substring(0, 80) : cleaned;
    return cut.isEmpty ? fallback : cut;
  }

  /// Writes the export to [path]. If [path] is an existing directory the file
  /// name is derived from the config. Returns the written file.
  static Future<File> saveToFile(
    QRMatrix m,
    QRStyle s,
    QRExportConfig c,
    String path,
  ) async {
    final bytes = await export(m, s, c);
    var target = path;
    if (await FileSystemEntity.isDirectory(path)) {
      target = p.join(path, '${sanitizeFileName(c.fileName ?? 'qr_code')}.${c.format.extension}');
    } else if (p.extension(path).isEmpty) {
      target = '$path.${c.format.extension}';
    }
    try {
      final f = File(target);
      await f.parent.create(recursive: true);
      return await f.writeAsBytes(bytes, flush: true);
    } on FileSystemException catch (e) {
      throw QRException(QRErrorCode.exportFailed, 'Could not write the file.', cause: e);
    }
  }

  /// Opens the system share sheet with the exported file.
  static Future<void> share(
    QRMatrix m,
    QRStyle s,
    QRExportConfig c, {
    String? text,
    String? subject,
    Rect? sharePositionOrigin,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = await saveToFile(m, s, c, dir.path);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: c.format.mimeType)],
        text: text,
        subject: subject,
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }
}
