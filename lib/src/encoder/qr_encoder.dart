import 'dart:typed_data';

import 'package:qr/qr.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_matrix.dart';

/// Internal wrapper around the `qr` package (BSD-3-Clause, compatible with
/// Apache-2.0). Mode selection (numeric / alphanumeric / byte) is automatic and
/// non-ASCII text is encoded as UTF-8 bytes.
class QREncoder {
  const QREncoder._();

  static int _level(QRErrorCorrection ec) => switch (ec) {
        QRErrorCorrection.low => QrErrorCorrectLevel.L,
        QRErrorCorrection.medium => QrErrorCorrectLevel.M,
        QRErrorCorrection.quartile => QrErrorCorrectLevel.Q,
        QRErrorCorrection.high => QrErrorCorrectLevel.H,
      };

  /// Encodes [data]. When [version] is null the smallest fitting version is
  /// chosen automatically.
  static QRMatrix encode(
    String data, {
    QRErrorCorrection errorCorrection = QRErrorCorrection.medium,
    int? version,
  }) {
    if (data.isEmpty) {
      throw const QRException(QRErrorCode.emptyPayload, 'Cannot encode an empty payload.');
    }
    if (version != null && (version < 1 || version > 40)) {
      throw const QRException(QRErrorCode.encodingFailed, 'QR version must be 1–40.');
    }
    try {
      final QrCode code;
      if (version == null) {
        code = QrCode.fromData(data: data, errorCorrectLevel: _level(errorCorrection));
      } else {
        code = QrCode(version, _level(errorCorrection))..addData(data);
      }
      final image = QrImage(code);
      final n = image.moduleCount;
      final bytes = Uint8List(n * n);
      for (var r = 0; r < n; r++) {
        for (var c = 0; c < n; c++) {
          bytes[r * n + c] = image.isDark(r, c) ? 1 : 0;
        }
      }
      return QRMatrix.fromFlat(n, bytes, errorCorrection);
    } on InputTooLongException catch (e) {
      throw QRException(
        QRErrorCode.payloadTooLarge,
        'Payload is too large for a QR code at error-correction level '
        '${errorCorrection.letter}. Shorten it or use a lower level.',
        cause: e,
      );
    } on QRException {
      rethrow;
    } catch (e) {
      throw QRException(QRErrorCode.encodingFailed, 'QR encoding failed.', cause: e);
    }
  }
}
