import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../core/csv.dart';
import '../encoder/qr_encoder.dart';
import '../exceptions/qr_exception.dart';
import '../exporter/qr_exporter.dart';
import '../exporter/zip_writer.dart';
import '../models/enums.dart';
import '../models/qr_batch.dart';
import '../parser/qr_parser.dart';
import '../validator/qr_validator.dart';

/// A running batch. Listen to [progress], await [result] or call [cancel].
class QRBatchJob {
  QRBatchJob._();

  final StreamController<QRBatchProgress> _progress = StreamController.broadcast();
  final Completer<QRBatchResult> _done = Completer();
  bool _cancelled = false;

  /// Real progress, one event per processed item.
  Stream<QRBatchProgress> get progress => _progress.stream;

  /// Completes when the ZIP is finished (also after [cancel]).
  Future<QRBatchResult> get result => _done.future;

  bool get isCancelled => _cancelled;

  /// Stops after the current item. The ZIP written so far stays valid.
  void cancel() => _cancelled = true;
}

/// Generates many QR codes into a ZIP file one image at a time, so memory use
/// stays flat regardless of batch size.
class QRBatchGenerator {
  const QRBatchGenerator._();

  /// Starts generating. [zipPath] is created/overwritten.
  static QRBatchJob start(
    List<QRBatchItem> items,
    QRBatchConfig config, {
    required String zipPath,
    List<QRBatchError> importErrors = const [],
  }) {
    final job = QRBatchJob._();
    unawaited(_run(job, items, config, zipPath, importErrors));
    return job;
  }

  /// Expands a file name template. Exposed for tests.
  static String fileName(String template, {required int index, required int total, String? name, required String payload}) {
    final width = total.toString().length.clamp(3, 8);
    final safeName = QRExporter.sanitizeFileName(name ?? '', fallback: '');
    final payloadPart = QRExporter.sanitizeFileName(
      payload.replaceFirst(RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://'), ''),
      fallback: '',
    );
    var out = template
        .replaceAll('{index}', index.toString().padLeft(width, '0'))
        .replaceAll('{name}', safeName)
        .replaceAll('{payload}', payloadPart.length > 40 ? payloadPart.substring(0, 40) : payloadPart);
    out = QRExporter.sanitizeFileName(out, fallback: 'qr_${index.toString().padLeft(width, '0')}');
    return out;
  }

  static Future<void> _run(
    QRBatchJob job,
    List<QRBatchItem> items,
    QRBatchConfig config,
    String zipPath,
    List<QRBatchError> importErrors,
  ) async {
    final errors = <QRBatchError>[...importErrors];
    var generated = 0;
    IOSink? sink;
    try {
      final file = File(zipPath);
      await file.parent.create(recursive: true);
      sink = file.openWrite();
      final zip = QRZipWriter(sink.add);
      final usedNames = <String>{};
      final ext = config.export.format.extension;
      final total = items.length;

      for (var i = 0; i < items.length; i++) {
        if (job._cancelled) break;
        final item = items[i];
        try {
          final matrix = QREncoder.encode(item.payload, errorCorrection: config.style.errorCorrection);
          if (config.verifyReadable) {
            final v = await QRValidator.validate(matrix, config.style, expectedData: item.payload);
            if (v.decoderVerified == false) {
              throw const QRException(QRErrorCode.batchFailed, 'Rendered code could not be read back by the decoder.');
            }
          }
          final bytes = await QRExporter.export(matrix, config.style, config.export);
          final base = fileName(config.fileNameTemplate, index: i + 1, total: total, name: item.name, payload: item.payload);
          var candidate = base;
          var n = 2;
          while (!usedNames.add('$candidate.$ext')) {
            candidate = '$base-$n';
            n++;
          }
          zip.addFile('$candidate.$ext', bytes);
          generated++;
        } on QRException catch (e) {
          errors.add(QRBatchError(index: i, message: e.message, payload: _redact(item.payload)));
        } catch (_) {
          errors.add(QRBatchError(index: i, message: 'Unexpected error while generating.', payload: _redact(item.payload)));
        }
        job._progress.add(QRBatchProgress(
          completed: generated,
          failed: errors.length - importErrors.length,
          total: total,
          currentName: item.name,
        ));
        // Let the UI breathe between items.
        await Future<void>.delayed(Duration.zero);
      }

      if (errors.isNotEmpty) {
        final report = StringBuffer('row,message,payload\r\n');
        for (final e in errors) {
          report.write('${e.index + 1},${csvField(e.message)},${csvField(e.payload ?? '')}\r\n');
        }
        zip.addFile('errors.csv', utf8.encode(report.toString()));
      }
      zip.finish();
      await sink.flush();
      await sink.close();
      sink = null;
      job._done.complete(QRBatchResult(
        total: items.length + importErrors.length,
        generated: generated,
        errors: errors,
        cancelled: job._cancelled,
        zipPath: zipPath,
      ));
    } catch (e, st) {
      try {
        await sink?.close();
      } catch (_) {}
      job._done.completeError(
        e is QRException ? e : QRException(QRErrorCode.batchFailed, 'Batch generation failed.', cause: e),
        st,
      );
    } finally {
      await job._progress.close();
    }
  }

  /// Only the payload *type* is kept in error reports so that secrets such as
  /// Wi-Fi passwords never end up in logs or files.
  static String _redact(String payload) {
    final t = QRParser.detectType(payload);
    if (t == QRContentType.wifi) return '[wifi payload]';
    return payload.length > 80 ? '${payload.substring(0, 80)}…' : payload;
  }
}
