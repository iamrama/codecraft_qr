import 'package:flutter/foundation.dart';

import '../history/qr_history_store.dart';
import '../models/qr_style.dart';
import '../scanner/qr_scanner_engine.dart';

/// Global SDK configuration passed to `CodeCraftQR.initialize`.
@immutable
class CodeCraftConfig {
  const CodeCraftConfig({
    this.historyEnabled = true,
    this.defaultStyle = const QRStyle(),
    this.minOutputResolution = 512,
    this.historyStore,
    this.databaseName = 'codecraft_qr.db',
    this.scannerEngineFactory,
    this.nativeImageAnalyzer,
  });

  /// Set to false to disable local history entirely (nothing is stored).
  final bool historyEnabled;

  /// Style used when `generate` is called without one.
  final QRStyle defaultStyle;

  /// Output size below which validation warns.
  final int minOutputResolution;

  /// Replace the SQLite store (e.g. [MemoryQRHistoryStore]).
  final QRHistoryStore? historyStore;
  final String databaseName;

  /// Replace the camera/decoder backend.
  final QRScannerEngineFactory? scannerEngineFactory;

  /// Replace the native image decoder used by `scanImage`.
  final QRNativeImageAnalyzer? nativeImageAnalyzer;

  CodeCraftConfig copyWith({
    bool? historyEnabled,
    QRStyle? defaultStyle,
    int? minOutputResolution,
  }) =>
      CodeCraftConfig(
        historyEnabled: historyEnabled ?? this.historyEnabled,
        defaultStyle: defaultStyle ?? this.defaultStyle,
        minOutputResolution: minOutputResolution ?? this.minOutputResolution,
        historyStore: historyStore,
        databaseName: databaseName,
        scannerEngineFactory: scannerEngineFactory,
        nativeImageAnalyzer: nativeImageAnalyzer,
      );
}
