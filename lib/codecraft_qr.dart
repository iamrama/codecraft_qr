/// CodeCraft QR — Create. Scan. Customize. Manage.
///
/// A complete offline Flutter QR toolkit: generation, styling, scanning,
/// parsing, validation, export, batch generation and local history.
///
/// ```dart
/// import 'package:codecraft_qr/codecraft_qr.dart';
///
/// final result = await CodeCraftQR.generate('https://iamrama.co.in/');
/// final png = await result.toPng();
/// ```
library;

// Facade
export 'src/api/codecraft_qr_api.dart' show CodeCraftQR;
export 'src/config/codecraft_config.dart';
export 'src/exceptions/qr_exception.dart';

// Models
export 'src/models/enums.dart';
export 'src/models/parsed_qr.dart';
export 'src/models/qr_batch.dart';
export 'src/models/qr_export_config.dart';
export 'src/models/qr_frame.dart';
export 'src/models/qr_gradient.dart';
export 'src/models/qr_history_entry.dart';
export 'src/models/qr_logo.dart';
export 'src/models/qr_matrix.dart';
export 'src/models/qr_result.dart';
export 'src/models/qr_scan_config.dart';
export 'src/models/qr_scan_result.dart';
export 'src/models/qr_style.dart';
export 'src/models/qr_validation_result.dart';

// Content & parsing
export 'src/content/qr_content.dart';
export 'src/parser/qr_parser.dart';

// Rendering
export 'src/renderer/qr_painter.dart' show QRPainter;
export 'src/renderer/qr_view.dart';

// Validation
export 'src/validator/qr_validator.dart' show QRValidator, QRValidationOptions;

// Batch
export 'src/batch/qr_batch_generator.dart' show QRBatchJob, QRBatchGenerator;
export 'src/batch/qr_batch_import.dart';

// History
export 'src/history/qr_history_manager.dart';
export 'src/history/qr_history_store.dart' show QRHistoryStore, MemoryQRHistoryStore;

// Scanner
export 'src/scanner/qr_scanner_controller.dart';
export 'src/scanner/qr_scanner_engine.dart';
export 'src/scanner/qr_scanner_view.dart';
