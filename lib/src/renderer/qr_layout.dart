import 'dart:ui';

import '../models/enums.dart';
import '../models/qr_style.dart';

/// Geometry of a QR code inside a square of side [side]: where the QR panel
/// (modules + quiet zone), frame and label are placed.
class QRLayout {
  const QRLayout._({
    required this.side,
    required this.panel,
    required this.modulesRect,
    required this.module,
    required this.panelRadius,
    this.labelRect,
    this.frameRect,
  });

  final double side;

  /// Square holding modules and quiet zone.
  final Rect panel;

  /// Square holding only the modules.
  final Rect modulesRect;

  /// Side of one module.
  final double module;
  final double panelRadius;
  final Rect? labelRect;
  final Rect? frameRect;

  static QRLayout compute(double side, QRStyle style, int matrixSize) {
    Rect panel;
    Rect? label;
    Rect? frame;
    var radius = 0.0;
    switch (style.frame.style) {
      case QRFrameStyle.none:
        panel = Rect.fromLTWH(0, 0, side, side);
      case QRFrameStyle.rounded:
        frame = Rect.fromLTWH(0, 0, side, side);
        panel = frame.deflate(side * 0.045);
        radius = side * 0.03;
      case QRFrameStyle.caption:
        final lh = side * 0.13;
        final ps = side - lh;
        panel = Rect.fromLTWH((side - ps) / 2, 0, ps, ps);
        label = Rect.fromLTWH(0, ps, side, lh);
      case QRFrameStyle.scanMe:
      case QRFrameStyle.brand:
        final pad = side * 0.05;
        final lh = side * 0.13;
        final gap = pad * 0.6;
        final ps = side - 2 * pad - lh - gap;
        frame = Rect.fromLTWH(0, 0, side, side);
        panel = Rect.fromLTWH((side - ps) / 2, pad, ps, ps);
        label = Rect.fromLTWH(pad, panel.bottom + gap, side - 2 * pad, lh);
        radius = side * 0.035;
    }
    final q = style.quietZoneModules.clamp(0, 16);
    final module = panel.width / (matrixSize + 2 * q);
    return QRLayout._(
      side: side,
      panel: panel,
      modulesRect: panel.deflate(q * module),
      module: module,
      panelRadius: radius,
      labelRect: label,
      frameRect: frame,
    );
  }
}
