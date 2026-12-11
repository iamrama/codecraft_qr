import 'dart:ui';

import '../core/color_utils.dart';
import '../models/enums.dart';
import '../models/qr_logo.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import '../models/qr_validation_result.dart';
import '../renderer/qr_geometry.dart';
import '../renderer/qr_layout.dart';
import '../renderer/qr_renderer.dart';
import 'qr_decoder.dart';

/// Options for [QRValidator].
class QRValidationOptions {
  const QRValidationOptions({
    this.outputSize = 1024,
    this.minResolution = 512,
    this.verifyWithDecoder = true,
    this.decodeSize = 900,
  });

  /// Pixel size the code will be exported/displayed at.
  final int outputSize;

  /// Minimum acceptable output resolution (configurable).
  final int minResolution;

  /// Render the code and read it back with the independent decoder.
  final bool verifyWithDecoder;

  /// Pixel size used for the decoder test render.
  final int decodeSize;
}

/// Readability validation engine. A pretty code is not automatically a
/// scannable one: every check here is measured from the real configuration and
/// (optionally) from a decoder run over the actual rendered pixels.
class QRValidator {
  const QRValidator._();

  /// Fast, synchronous checks (no rendering).
  static QRValidationResult validateSync(
    QRMatrix matrix,
    QRStyle style, [
    QRValidationOptions options = const QRValidationOptions(),
  ]) =>
      QRValidationResult(_staticChecks(matrix, style, options));

  /// All checks including the independent decoder run when enabled.
  /// [expectedData] is compared with what the decoder reads.
  static Future<QRValidationResult> validate(
    QRMatrix matrix,
    QRStyle style, {
    String? expectedData,
    QRValidationOptions options = const QRValidationOptions(),
  }) async {
    final checks = _staticChecks(matrix, style, options);
    if (!options.verifyWithDecoder) return QRValidationResult(checks);
    bool? ok;
    String? decoded;
    try {
      final px = await QRRenderer.toRgba(matrix, style, size: options.decodeSize);
      decoded = QRImageDecoder.decodeRgba(px, options.decodeSize, options.decodeSize);
      if (decoded == null) {
        ok = false;
        checks.add(const QRCheck(
          id: 'decoder',
          title: 'Independent decoder',
          status: QRCheckStatus.failed,
          message: 'The rendered image could not be read by the ZXing decoder.',
          suggestion: 'Increase contrast, use a plainer module shape or a lower logo size.',
        ));
      } else if (expectedData != null && decoded != expectedData) {
        ok = false;
        checks.add(const QRCheck(
          id: 'decoder',
          title: 'Independent decoder',
          status: QRCheckStatus.failed,
          message: 'The decoder returned different content than was encoded.',
          suggestion: 'Simplify the design and test again.',
        ));
      } else {
        ok = true;
        checks.add(const QRCheck(
          id: 'decoder',
          title: 'Independent decoder',
          status: QRCheckStatus.passed,
          message: 'The rendered image was read back correctly (ZXing, pure Dart).',
        ));
      }
    } catch (_) {
      checks.add(const QRCheck(
        id: 'decoder',
        title: 'Independent decoder',
        status: QRCheckStatus.warning,
        message: 'The decoder test could not run on this device.',
      ));
    }
    return QRValidationResult(checks, decoderVerified: ok, decodedValue: decoded);
  }

  static List<QRCheck> _staticChecks(QRMatrix matrix, QRStyle style, QRValidationOptions o) {
    final checks = <QRCheck>[];
    final n = matrix.size;
    final layout = QRLayout.compute(o.outputSize.toDouble(), style, n);
    final geo = QRGeometry(matrix, style, layout);

    // 1. contrast ---------------------------------------------------------
    final bg = flatten(style.backgroundColor, const Color(0xFFFFFFFF));
    final fgColors = <Color>[
      if (style.gradient != null) ...style.gradient!.colors else style.foregroundColor,
      if (style.eyeColor != null) style.eyeColor!,
      if (style.eyeInnerColor != null) style.eyeInnerColor!,
    ].map((c) => flatten(c, bg)).toList();
    var minContrast = 21.0;
    var lighterThanBg = false;
    for (final c in fgColors) {
      final cr = contrastRatio(c, bg);
      if (cr < minContrast) minContrast = cr;
      if (c.computeLuminance() > bg.computeLuminance()) lighterThanBg = true;
    }
    final contrastText = 'Lowest contrast ratio is ${minContrast.toStringAsFixed(1)}:1.';
    if (minContrast < 2.5) {
      checks.add(QRCheck(
        id: 'contrast',
        title: 'Foreground/background contrast',
        status: QRCheckStatus.failed,
        message: '$contrastText Scanners will struggle to separate the modules.',
        suggestion: 'Use a much darker foreground or a lighter background (aim for 4:1 or more).',
      ));
    } else if (minContrast < 4) {
      checks.add(QRCheck(
        id: 'contrast',
        title: 'Foreground/background contrast',
        status: QRCheckStatus.warning,
        message: contrastText,
        suggestion: 'Increase contrast to at least 4:1 for reliable scanning in poor light.',
      ));
    } else {
      checks.add(QRCheck(
        id: 'contrast',
        title: 'Foreground/background contrast',
        status: QRCheckStatus.passed,
        message: contrastText,
      ));
    }

    // 2. colour configuration ---------------------------------------------
    final colorIssues = <String>[];
    if (lighterThanBg) colorIssues.add('Light modules on a dark background (inverted) are not read by every scanner.');
    if (style.foregroundColor.a8 < 255 && style.gradient == null) {
      colorIssues.add('Semi-transparent foreground colour.');
    }
    if (style.transparentBackground) {
      colorIssues.add('Transparent background: readability depends on what is placed behind the code.');
    }
    checks.add(colorIssues.isEmpty
        ? const QRCheck(
            id: 'colors',
            title: 'Colour configuration',
            status: QRCheckStatus.passed,
            message: 'Dark modules on a light opaque background.',
          )
        : QRCheck(
            id: 'colors',
            title: 'Colour configuration',
            status: QRCheckStatus.warning,
            message: colorIssues.join(' '),
            suggestion: 'Use dark modules on a light, opaque background.',
          ));

    // 3. quiet zone ----------------------------------------------------------
    final q = style.quietZoneModules;
    checks.add(q >= 4
        ? QRCheck(
            id: 'quietZone',
            title: 'Quiet zone',
            status: QRCheckStatus.passed,
            message: '$q modules of empty border (spec minimum is 4).',
          )
        : QRCheck(
            id: 'quietZone',
            title: 'Quiet zone',
            status: q >= 2 ? QRCheckStatus.warning : QRCheckStatus.failed,
            message: 'Only $q modules of empty border; the spec requires 4.',
            suggestion: 'Set quietZoneModules to 4 or more.',
          ));

    // 4. module size -------------------------------------------------------------
    final mpx = layout.module;
    final mtext = 'Each module is ${mpx.toStringAsFixed(1)} px at ${o.outputSize} px output.';
    checks.add(mpx < 2
        ? QRCheck(
            id: 'moduleSize',
            title: 'Module size',
            status: QRCheckStatus.failed,
            message: '$mtext Too small to be resolved by cameras.',
            suggestion: 'Export at a larger size or shorten the content (lower QR version).',
          )
        : mpx < 4
            ? QRCheck(
                id: 'moduleSize',
                title: 'Module size',
                status: QRCheckStatus.warning,
                message: mtext,
                suggestion: 'Use at least 4 px per module (larger export or shorter content).',
              )
            : QRCheck(id: 'moduleSize', title: 'Module size', status: QRCheckStatus.passed, message: mtext));

    // 5. output resolution -------------------------------------------------------
    final res = 'Output is ${o.outputSize} px (minimum ${o.minResolution} px).';
    checks.add(o.outputSize >= o.minResolution
        ? QRCheck(id: 'resolution', title: 'Output resolution', status: QRCheckStatus.passed, message: res)
        : QRCheck(
            id: 'resolution',
            title: 'Output resolution',
            status: o.outputSize * 2 < o.minResolution ? QRCheckStatus.failed : QRCheckStatus.warning,
            message: res,
            suggestion: 'Export at ${o.minResolution} px or larger.',
          ));

    // 6. logo ----------------------------------------------------------------------
    final logo = style.logo;
    if (logo != null) {
      final area = geo.logoAreaFraction;
      final cap = matrix.errorCorrection.recoverableFraction;
      final pct = (area * 100).toStringAsFixed(1);
      final overlapsEyes = geo.logoModules > n - 16;
      final rec = QRLogoSafeZone.recommendedLevel(logo.sizeFraction);
      if (overlapsEyes) {
        checks.add(const QRCheck(
          id: 'logo',
          title: 'Logo coverage',
          status: QRCheckStatus.failed,
          message: 'The logo reaches the finder patterns.',
          suggestion: 'Make the logo smaller or use a longer payload (higher version).',
        ));
      } else if (area > cap * 0.7) {
        checks.add(QRCheck(
          id: 'logo',
          title: 'Logo coverage',
          status: QRCheckStatus.failed,
          message: 'Logo hides $pct% of the symbol; level ${matrix.errorCorrection.letter} restores at most ${(cap * 100).round()}%.',
          suggestion: 'Reduce the logo to ${(QRLogoSafeZone.recommendedMaxFraction(matrix.errorCorrection) * 100).floor()}% of the width or use error correction ${rec.letter}.',
        ));
      } else if (area > cap * 0.4) {
        checks.add(QRCheck(
          id: 'logo',
          title: 'Logo coverage',
          status: QRCheckStatus.warning,
          message: 'Logo hides $pct% of the symbol, close to the recoverable limit.',
          suggestion: 'Use error correction ${rec.letter} or a smaller logo for a safety margin.',
        ));
      } else {
        checks.add(QRCheck(
          id: 'logo',
          title: 'Logo coverage',
          status: QRCheckStatus.passed,
          message: 'Logo hides $pct% of the symbol (limit ${(cap * 100).round()}%).',
        ));
      }
    } else {
      checks.add(const QRCheck(
        id: 'logo',
        title: 'Logo coverage',
        status: QRCheckStatus.passed,
        message: 'No logo.',
      ));
    }

    // 7. error correction ---------------------------------------------------------
    final fancy = style.shape != QRShape.square || style.gradient != null || style.frame.style != QRFrameStyle.none;
    if (logo != null && matrix.errorCorrection.index < QRLogoSafeZone.recommendedLevel(logo.sizeFraction).index) {
      final rec = QRLogoSafeZone.recommendedLevel(logo.sizeFraction);
      checks.add(QRCheck(
        id: 'errorCorrection',
        title: 'Error correction',
        status: QRCheckStatus.warning,
        message: 'Level ${matrix.errorCorrection.letter} is low for this logo size.',
        suggestion: 'Switch to level ${rec.letter}.',
      ));
    } else if (matrix.errorCorrection == QRErrorCorrection.low && fancy) {
      checks.add(const QRCheck(
        id: 'errorCorrection',
        title: 'Error correction',
        status: QRCheckStatus.warning,
        message: 'Level L leaves no margin for decorative styling.',
        suggestion: 'Use level M or higher with custom shapes, gradients or frames.',
      ));
    } else {
      checks.add(QRCheck(
        id: 'errorCorrection',
        title: 'Error correction',
        status: QRCheckStatus.passed,
        message: 'Level ${matrix.errorCorrection.letter} (version ${matrix.version}).',
      ));
    }

    // 8. module / eye shape ------------------------------------------------------
    final shapeIssues = <String>[];
    if (style.shape == QRShape.custom) shapeIssues.add('Custom module shapes cannot be guaranteed for all scanners.');
    if ((style.shape == QRShape.dots || style.shape == QRShape.circular) && mpx < 6) {
      shapeIssues.add('Round modules need at least 6 px per module.');
    }
    if (style.eyeShape == QREyeShape.circle && mpx < 6) {
      shapeIssues.add('Circular finder patterns need larger modules.');
    }
    checks.add(shapeIssues.isEmpty
        ? const QRCheck(id: 'shape', title: 'Module shape', status: QRCheckStatus.passed, message: 'Shape is scanner friendly at this size.')
        : QRCheck(
            id: 'shape',
            title: 'Module shape',
            status: QRCheckStatus.warning,
            message: shapeIssues.join(' '),
            suggestion: 'Prefer square or rounded modules, or export larger.',
          ));
    return checks;
  }
}
