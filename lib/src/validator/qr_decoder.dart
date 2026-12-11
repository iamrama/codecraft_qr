import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:zxing2/qrcode.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';

/// Independent (pure Dart, ZXing port) QR decoder. It shares no code with the
/// encoder and is used to prove that rendered images can really be read, and
/// as a fallback for gallery scanning.
class QRImageDecoder {
  const QRImageDecoder._();

  /// Decodes straight RGBA pixels. Transparent pixels are composited on white.
  /// Returns null when no QR code is found.
  static String? decodeRgba(Uint8List rgba, int width, int height) {
    if (rgba.length < width * height * 4) return null;
    final pixels = Int32List(width * height);
    for (var i = 0, p = 0; i < pixels.length; i++, p += 4) {
      final a = rgba[p + 3];
      final inv = 255 - a;
      final r = (rgba[p] * a + 255 * inv) ~/ 255;
      final g = (rgba[p + 1] * a + 255 * inv) ~/ 255;
      final b = (rgba[p + 2] * a + 255 * inv) ~/ 255;
      pixels[i] = (0xFF << 24) | (r << 16) | (g << 8) | b;
    }
    try {
      final source = RGBLuminanceSource(width, height, pixels);
      final bitmap = BinaryBitmap(HybridBinarizer(source));
      return QRCodeReader().decode(bitmap).text;
    } catch (_) {
      return null;
    }
  }

  /// Decodes an encoded PNG/JPEG image. Large images are down-scaled to
  /// [maxSide] pixels first.
  static Future<String?> decodeImageBytes(Uint8List bytes, {int maxSide = 1600}) async {
    if (!looksLikeSupportedImage(bytes)) {
      throw const QRException(QRErrorCode.unsupportedImage, 'Only PNG and JPEG images are supported.');
    }
    ui.Image? image;
    try {
      var codec = await ui.instantiateImageCodec(bytes);
      var frame = await codec.getNextFrame();
      image = frame.image;
      final longest = math.max(image.width, image.height);
      if (longest > maxSide) {
        final scale = maxSide / longest;
        final w = (image.width * scale).round();
        final h = (image.height * scale).round();
        image.dispose();
        codec.dispose();
        codec = await ui.instantiateImageCodec(bytes, targetWidth: w, targetHeight: h);
        frame = await codec.getNextFrame();
        image = frame.image;
      }
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw const QRException(QRErrorCode.imageDecodeFailed, 'Could not read image pixels.');
      }
      return decodeRgba(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        image.width,
        image.height,
      );
    } on QRException {
      rethrow;
    } catch (e) {
      throw QRException(QRErrorCode.imageDecodeFailed, 'The image could not be decoded.', cause: e);
    } finally {
      image?.dispose();
    }
  }

  /// PNG or JPEG magic bytes.
  static bool looksLikeSupportedImage(Uint8List b) {
    if (b.length < 4) return false;
    final png = b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;
    final jpg = b[0] == 0xFF && b[1] == 0xD8 && b[2] == 0xFF;
    return png || jpg;
  }
}
