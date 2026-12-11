import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../batch/qr_batch_generator.dart';
import '../config/codecraft_config.dart';
import '../content/qr_content.dart';
import '../encoder/qr_encoder.dart';
import '../exceptions/qr_exception.dart';
import '../exporter/qr_exporter.dart';
import '../history/qr_history_manager.dart';
import '../history/sqlite_history_store.dart';
import '../models/enums.dart';
import '../models/qr_batch.dart';
import '../models/qr_export_config.dart';
import '../models/qr_history_entry.dart';
import '../models/qr_result.dart';
import '../models/qr_scan_config.dart';
import '../models/qr_scan_result.dart';
import '../models/qr_style.dart';
import '../parser/qr_parser.dart';
import '../scanner/mobile_scanner_engine.dart';
import '../scanner/qr_image_scanner.dart';
import '../scanner/qr_scanner_controller.dart';
import '../scanner/qr_scanner_view.dart';

/// Entry point of the CodeCraft QR SDK.
///
/// ```dart
/// final result = await CodeCraftQR.generate(
///   'https://iamrama.co.in/',
///   style: const QRStyle(shape: QRShape.rounded, errorCorrection: QRErrorCorrection.high),
/// );
/// final png = await result.toPng();
/// ```
///
/// Everything runs on the device. There is no backend, analytics or telemetry.
class CodeCraftQR {
  const CodeCraftQR._();

  static CodeCraftConfig _config = const CodeCraftConfig();
  static QRHistoryManager? _history;

  /// Optional. Call once at start-up to change defaults or disable history.
  /// The SDK also works without it.
  static Future<void> initialize({CodeCraftConfig config = const CodeCraftConfig()}) async {
    _config = config;
    final old = _history;
    _history = QRHistoryManager(
      config.historyStore ?? SqliteQRHistoryStore(databaseName: config.databaseName),
      enabled: config.historyEnabled,
    );
    await old?.dispose();
  }

  /// Active configuration.
  static CodeCraftConfig get config => _config;

  /// Local history manager.
  static QRHistoryManager get history => _history ??= QRHistoryManager(
        _config.historyStore ?? SqliteQRHistoryStore(databaseName: _config.databaseName),
        enabled: _config.historyEnabled,
      );

  /// Enables or disables history at runtime. Existing data is kept.
  static void setHistoryEnabled(bool enabled) {
    _config = _config.copyWith(historyEnabled: enabled);
    history.enabled = enabled;
  }

  /// Changes the style used when none is passed to [generate].
  static void setDefaultStyle(QRStyle style) => _config = _config.copyWith(defaultStyle: style);

  // ---------------------------------------------------------------- generate

  /// Synchronous variant of [generate]; encoding is fast and does not need I/O.
  /// [content] is a `String` or a [QRContent].
  static QRResult generateSync(Object content, {QRStyle? style, int? version, String? title}) {
    final String data;
    final QRContentType type;
    final String name;
    switch (content) {
      case QRContent c:
        data = c.payload;
        type = c.type;
        name = title ?? c.title;
      case String s:
        data = s;
        type = QRParser.detectType(s);
        name = title ?? (type == QRContentType.text ? 'Text' : QRParser.parse(s).title);
      default:
        throw ArgumentError.value(content, 'content', 'Expected a String or QRContent');
    }
    final st = style ?? _config.defaultStyle;
    final matrix = QREncoder.encode(data, errorCorrection: st.errorCorrection, version: version);
    return QRResult(data: data, matrix: matrix, style: st, type: type, title: name);
  }

  /// Encodes [content] and returns a [QRResult]. When [saveToHistory] is true
  /// and history is enabled, the code is stored locally.
  static Future<QRResult> generate(
    Object content, {
    QRStyle? style,
    int? version,
    String? title,
    bool saveToHistory = false,
  }) async {
    final r = generateSync(content, style: style, version: version, title: title);
    if (saveToHistory) await history.addGenerated(r);
    return r;
  }

  // ------------------------------------------------------------------ scan

  /// Creates a controller for custom scanner UIs (use with [QRScannerView]).
  static QRScannerController createScanner({QRScanConfig config = const QRScanConfig()}) =>
      QRScannerController(config: config, engineFactory: _config.scannerEngineFactory);

  /// Opens a full-screen scanner and completes with the first result, or
  /// `null` if the user closes it.
  static Future<QRScanResult?> scan(
    BuildContext context, {
    QRScanConfig config = const QRScanConfig(),
    bool saveToHistory = false,
  }) async {
    final result = await Navigator.of(context).push<QRScanResult>(
      PageRouteBuilder<QRScanResult>(
        opaque: true,
        pageBuilder: (_, __, ___) => _QuickScanPage(config: config),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
    if (result != null && saveToHistory) await history.addScanned(result);
    return result;
  }

  /// Scans a PNG/JPEG image from a path or bytes. Returns all codes found
  /// (empty when there are none). Throws [QRException] for unreadable input.
  static Future<List<QRScanResult>> scanImage(QRImageSource source, {bool saveToHistory = false}) async {
    final results = await QRImageScanner.scan(
      source,
      nativeAnalyzer: _config.nativeImageAnalyzer ?? (path) => MobileScannerEngine.analyzeFile(path),
    );
    if (saveToHistory) {
      for (final r in results) {
        await history.addScanned(r);
      }
    }
    return results;
  }

  // ---------------------------------------------------------------- export

  /// Exports [result] as bytes in the format given by [config].
  static Future<Uint8List> export(QRResult result, [QRExportConfig config = const QRExportConfig()]) =>
      QRExporter.export(result.matrix, result.style, config);

  // ----------------------------------------------------------------- batch

  /// Starts a batch job writing a ZIP to [zipPath].
  static QRBatchJob batch(
    List<QRBatchItem> items, {
    required String zipPath,
    QRBatchConfig config = const QRBatchConfig(),
    List<QRBatchError> importErrors = const [],
  }) =>
      QRBatchGenerator.start(items, config, zipPath: zipPath, importErrors: importErrors);

  // --------------------------------------------------------------- history

  /// Convenience wrapper around [history].
  static Future<List<QRHistoryEntry>> getHistory({
    QRHistoryKind? kind,
    bool favoritesOnly = false,
    String? search,
    QRContentType? type,
    String? category,
    String? tag,
    int? limit,
  }) =>
      history.list(
        kind: kind,
        favoritesOnly: favoritesOnly,
        search: search,
        type: type,
        category: category,
        tag: tag,
        limit: limit,
      );

  /// Deletes all history, or only one [kind].
  static Future<void> clearHistory({QRHistoryKind? kind}) => history.clear(kind: kind);
}

class _QuickScanPage extends StatefulWidget {
  const _QuickScanPage({required this.config});
  final QRScanConfig config;

  @override
  State<_QuickScanPage> createState() => _QuickScanPageState();
}

class _QuickScanPageState extends State<_QuickScanPage> {
  late final QRScannerController _controller = CodeCraftQR.createScanner(config: widget.config);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTextStyle(
      style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 16, decoration: TextDecoration.none),
      child: ColoredBox(
        color: const Color(0xFF000000),
        child: Stack(fit: StackFit.expand, children: [
          QRScannerView(
            controller: _controller,
            onScan: (r) => Navigator.of(context).pop(r),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('✕', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
