import 'package:flutter/foundation.dart';

import 'qr_export_config.dart';
import 'qr_style.dart';

/// One input row for batch generation.
@immutable
class QRBatchItem {
  const QRBatchItem({required this.payload, this.name});
  final String payload;
  final String? name;
}

/// An input row that could not be imported or generated.
@immutable
class QRBatchError {
  const QRBatchError({required this.index, required this.message, this.payload});

  /// Zero based row index in the input.
  final int index;
  final String message;
  final String? payload;
}

/// Batch options.
@immutable
class QRBatchConfig {
  const QRBatchConfig({
    this.style = const QRStyle(),
    this.export = const QRExportConfig(size: 768),
    this.fileNameTemplate = 'qr_{index}_{name}',
    this.verifyReadable = false,
  });

  final QRStyle style;
  final QRExportConfig export;

  /// Placeholders: `{index}` (1-based, zero padded), `{name}`, `{payload}`.
  final String fileNameTemplate;

  /// Run the independent decoder on every generated image (slower).
  final bool verifyReadable;
}

/// Progress snapshot streamed by a batch job.
@immutable
class QRBatchProgress {
  const QRBatchProgress({
    required this.completed,
    required this.failed,
    required this.total,
    this.currentName,
  });

  final int completed;
  final int failed;
  final int total;
  final String? currentName;

  int get processed => completed + failed;
  double get fraction => total == 0 ? 1 : processed / total;
}

/// Final outcome of a batch job.
@immutable
class QRBatchResult {
  QRBatchResult({
    required this.total,
    required this.generated,
    required List<QRBatchError> errors,
    required this.cancelled,
    this.zipPath,
  }) : errors = List.unmodifiable(errors);

  final int total;
  final int generated;
  final List<QRBatchError> errors;
  final bool cancelled;

  /// Path of the ZIP archive written to disk.
  final String? zipPath;

  bool get hasErrors => errors.isNotEmpty;
}
