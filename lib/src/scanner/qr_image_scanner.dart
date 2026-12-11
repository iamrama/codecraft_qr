import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_scan_result.dart';
import '../validator/qr_decoder.dart';
import 'qr_scanner_engine.dart';

/// Scans QR codes in PNG/JPEG images. Everything runs on the device.
///
/// 1. The native decoder (ML Kit / Vision) is tried first; it can return
///    several codes from one image.
/// 2. If it finds nothing or fails, the pure Dart ZXing decoder is used.
class QRImageScanner {
  const QRImageScanner._();

  /// Returns every code found. An empty list means no QR code was found;
  /// unreadable or unsupported files throw a [QRException].
  static Future<List<QRScanResult>> scan(
    QRImageSource source, {
    required QRNativeImageAnalyzer nativeAnalyzer,
  }) async {
    Uint8List bytes;
    String? path = source.path;
    if (path != null) {
      final file = File(path);
      if (!await file.exists()) {
        throw const QRException(QRErrorCode.unsupportedImage, 'The image file does not exist.');
      }
      bytes = await file.readAsBytes();
    } else if (source.bytes != null) {
      bytes = source.bytes!;
    } else {
      throw const QRException(QRErrorCode.unsupportedImage, 'No image was provided.');
    }
    if (!QRImageDecoder.looksLikeSupportedImage(bytes)) {
      throw const QRException(QRErrorCode.unsupportedImage, 'Only PNG and JPEG images are supported.');
    }

    File? temp;
    try {
      if (path == null) {
        final dir = await getTemporaryDirectory();
        temp = File(p.join(dir.path, 'codecraft_scan_${DateTime.now().microsecondsSinceEpoch}.img'));
        await temp.writeAsBytes(bytes, flush: true);
        path = temp.path;
      }
      try {
        final native = await nativeAnalyzer(path);
        if (native.isNotEmpty) return native;
      } catch (_) {
        // fall through to the Dart decoder
      }
      final text = await QRImageDecoder.decodeImageBytes(bytes);
      if (text == null || text.isEmpty) return const [];
      return [QRScanResult(rawValue: text, source: QRScanSource.image)];
    } finally {
      if (temp != null && await temp.exists()) {
        await temp.delete();
      }
    }
  }
}
