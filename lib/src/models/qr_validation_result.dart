import 'package:flutter/foundation.dart';

import 'enums.dart';

/// One readability check.
@immutable
class QRCheck {
  const QRCheck({
    required this.id,
    required this.title,
    required this.status,
    required this.message,
    this.suggestion,
  });

  final String id;
  final String title;
  final QRCheckStatus status;
  final String message;
  final String? suggestion;
}

/// Outcome of the readability validation engine.
@immutable
class QRValidationResult {
  QRValidationResult(
    List<QRCheck> checks, {
    this.decoderVerified,
    this.decodedValue,
  }) : checks = List.unmodifiable(checks);

  final List<QRCheck> checks;

  /// `true` / `false` when an independent decoder (ZXing, pure Dart) tried to
  /// read the rendered image, `null` when that step was skipped.
  final bool? decoderVerified;

  /// Text returned by the independent decoder.
  final String? decodedValue;

  List<QRCheck> get passed => [for (final c in checks) if (c.status == QRCheckStatus.passed) c];
  List<QRCheck> get warnings => [for (final c in checks) if (c.status == QRCheckStatus.warning) c];
  List<QRCheck> get failures => [for (final c in checks) if (c.status == QRCheckStatus.failed) c];

  /// Distinct improvement suggestions from warnings and failures.
  List<String> get suggestions => {
        for (final c in checks)
          if (c.status != QRCheckStatus.passed && c.suggestion != null) c.suggestion!,
      }.toList();

  /// No failed checks (and the decoder, if run, read the code).
  bool get isScannable => failures.isEmpty && decoderVerified != false;

  QRCheckStatus get overall => failures.isNotEmpty
      ? QRCheckStatus.failed
      : (warnings.isNotEmpty ? QRCheckStatus.warning : QRCheckStatus.passed);
}
