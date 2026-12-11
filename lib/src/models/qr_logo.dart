import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import 'enums.dart';

/// A centred logo drawn on top of the QR code.
///
/// The modules below the logo box are removed (not just covered), so the
/// error-correction budget used equals `sizeFraction²` of the symbol area.
@immutable
class QRLogo {
  const QRLogo({
    required this.image,
    this.sizeFraction = 0.2,
    this.paddingFraction = 0.12,
    this.backgroundColor,
    this.shape = QRLogoShape.roundedSquare,
  });

  /// Decodes [bytes] (PNG/JPEG/WebP) into a logo.
  static Future<QRLogo> fromBytes(
    Uint8List bytes, {
    double sizeFraction = 0.2,
    double paddingFraction = 0.12,
    ui.Color? backgroundColor,
    QRLogoShape shape = QRLogoShape.roundedSquare,
  }) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 512);
    final frame = await codec.getNextFrame();
    return QRLogo(
      image: frame.image,
      sizeFraction: sizeFraction,
      paddingFraction: paddingFraction,
      backgroundColor: backgroundColor,
      shape: shape,
    );
  }

  final ui.Image image;

  /// Side of the logo box relative to the QR side (0.05 – 0.4).
  final double sizeFraction;

  /// Empty margin inside the logo box, relative to the box side.
  final double paddingFraction;

  /// Colour behind the logo. Defaults to the QR background colour.
  final ui.Color? backgroundColor;

  final QRLogoShape shape;

  QRLogo copyWith({
    double? sizeFraction,
    double? paddingFraction,
    ui.Color? backgroundColor,
    QRLogoShape? shape,
  }) =>
      QRLogo(
        image: image,
        sizeFraction: sizeFraction ?? this.sizeFraction,
        paddingFraction: paddingFraction ?? this.paddingFraction,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        shape: shape ?? this.shape,
      );

  @override
  bool operator ==(Object other) =>
      other is QRLogo &&
      identical(other.image, image) &&
      other.sizeFraction == sizeFraction &&
      other.paddingFraction == paddingFraction &&
      other.backgroundColor == backgroundColor &&
      other.shape == shape;

  @override
  int get hashCode =>
      Object.hash(identityHashCode(image), sizeFraction, paddingFraction, backgroundColor, shape);
}

/// Safe-zone advice for logos.
class QRLogoSafeZone {
  const QRLogoSafeZone._();

  /// Largest recommended `sizeFraction` for [ec] (uses ~45% of the
  /// recoverable area as a safety margin).
  static double recommendedMaxFraction(QRErrorCorrection ec) {
    final area = ec.recoverableFraction * 0.45;
    return area <= 0 ? 0 : math.sqrt(area);
  }

  /// Lowest error-correction level that safely supports [sizeFraction].
  static QRErrorCorrection recommendedLevel(double sizeFraction) {
    for (final ec in QRErrorCorrection.values) {
      if (sizeFraction <= recommendedMaxFraction(ec)) return ec;
    }
    return QRErrorCorrection.high;
  }
}
