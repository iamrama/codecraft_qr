import 'dart:ui';

import '../models/enums.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import 'qr_layout.dart';

/// A rectangle, rounded rectangle or circle (when [isCircle]).
class QRPrim {
  const QRPrim(this.rect, {this.radius = 0, this.isCircle = false});
  final Rect rect;
  final double radius;
  final bool isCircle;
}

/// One finder pattern: outer ring (outer minus hole) and centre.
class QREyePrims {
  const QREyePrims(this.outer, this.hole, this.center);
  final QRPrim outer;
  final QRPrim hole;
  final QRPrim center;
}

/// Computes every shape that makes up a QR drawing. Shared by the canvas
/// painter and the SVG exporter so that both outputs match.
class QRGeometry {
  QRGeometry(this.matrix, this.style, this.layout) {
    final logo = style.logo;
    if (logo == null) {
      logoModules = 0;
      logoStart = 0;
    } else {
      final n = matrix.size;
      var k = (logo.sizeFraction.clamp(0.0, 0.6) * n).round().clamp(1, n - 2);
      if ((n - k).isOdd) k += 1;
      logoModules = k.clamp(1, n);
      logoStart = (n - logoModules) ~/ 2;
    }
  }

  final QRMatrix matrix;
  final QRStyle style;
  final QRLayout layout;

  /// Side of the cleared logo box in modules (0 without logo).
  late final int logoModules;
  late final int logoStart;

  /// True when the module belongs to one of the three finder patterns.
  bool isEye(int r, int c) {
    final n = matrix.size;
    return (r < 7 && c < 7) || (r < 7 && c >= n - 7) || (r >= n - 7 && c < 7);
  }

  bool _inLogo(int r, int c) =>
      logoModules > 0 &&
      r >= logoStart &&
      r < logoStart + logoModules &&
      c >= logoStart &&
      c < logoStart + logoModules;

  /// Number of data modules removed to make room for the logo.
  int get clearedModules {
    if (logoModules == 0) return 0;
    var count = 0;
    for (var r = logoStart; r < logoStart + logoModules; r++) {
      for (var c = logoStart; c < logoStart + logoModules; c++) {
        if (matrix.isDark(r, c)) count++;
      }
    }
    return count;
  }

  /// Fraction of the symbol area occupied by the logo box.
  double get logoAreaFraction {
    final n = matrix.size;
    return (logoModules * logoModules) / (n * n);
  }

  /// Logo box rectangle (module aligned) or null.
  Rect? get logoRect {
    if (logoModules == 0) return null;
    final m = layout.module;
    return Rect.fromLTWH(
      layout.modulesRect.left + logoStart * m,
      layout.modulesRect.top + logoStart * m,
      logoModules * m,
      logoModules * m,
    );
  }

  Rect _cell(int r, int c, [int w = 1, int h = 1]) {
    final m = layout.module;
    return Rect.fromLTWH(
      layout.modulesRect.left + c * m,
      layout.modulesRect.top + r * m,
      w * m,
      h * m,
    );
  }

  /// Data modules (finder patterns and logo area excluded).
  List<QRPrim> modules({bool svgSafe = false}) {
    final n = matrix.size;
    final out = <QRPrim>[];
    final m = layout.module;
    final shape = (svgSafe && style.shape == QRShape.custom) ? QRShape.square : style.shape;
    for (var r = 0; r < n; r++) {
      var c = 0;
      while (c < n) {
        if (!matrix.isDark(r, c) || isEye(r, c) || _inLogo(r, c)) {
          c++;
          continue;
        }
        switch (shape) {
          case QRShape.square:
            // Merge horizontal runs into one rectangle.
            var end = c + 1;
            while (end < n &&
                matrix.isDark(r, end) &&
                !isEye(r, end) &&
                !_inLogo(r, end)) {
              end++;
            }
            out.add(QRPrim(_cell(r, c, end - c)));
            c = end;
            continue;
          case QRShape.rounded:
            out.add(QRPrim(_cell(r, c), radius: m * 0.32));
          case QRShape.dots:
            out.add(QRPrim(_cell(r, c).deflate(m * 0.12), isCircle: true));
          case QRShape.circular:
            out.add(QRPrim(_cell(r, c), isCircle: true));
          case QRShape.custom:
            out.add(QRPrim(_cell(r, c)));
        }
        c++;
      }
    }
    return out;
  }

  /// The three finder patterns (top-left, top-right, bottom-left).
  List<QREyePrims> eyes() {
    final n = matrix.size;
    final m = layout.module;
    QREyePrims build(int r0, int c0) {
      final outer = _cell(r0, c0, 7, 7);
      final hole = _cell(r0 + 1, c0 + 1, 5, 5);
      final center = _cell(r0 + 2, c0 + 2, 3, 3);
      switch (style.eyeShape) {
        case QREyeShape.square:
          return QREyePrims(QRPrim(outer), QRPrim(hole), QRPrim(center));
        case QREyeShape.rounded:
          return QREyePrims(
            QRPrim(outer, radius: m * 2.0),
            QRPrim(hole, radius: m * 1.3),
            QRPrim(center, radius: m * 0.9),
          );
        case QREyeShape.circle:
          return QREyePrims(
            QRPrim(outer, isCircle: true),
            QRPrim(hole, isCircle: true),
            QRPrim(center, isCircle: true),
          );
      }
    }

    return [build(0, 0), build(0, n - 7), build(n - 7, 0)];
  }
}
