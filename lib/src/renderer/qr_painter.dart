import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../models/enums.dart';
import '../models/qr_logo.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import 'qr_geometry.dart';
import 'qr_layout.dart';

/// Adds [p] to [path].
void addPrimToPath(Path path, QRPrim p) {
  if (p.isCircle) {
    path.addOval(p.rect);
  } else if (p.radius > 0) {
    path.addRRect(RRect.fromRectAndRadius(p.rect, Radius.circular(p.radius)));
  } else {
    path.addRect(p.rect);
  }
}

/// Paints a [QRMatrix] with a [QRStyle] on any canvas. Use it inside a
/// [CustomPaint] or through the higher level `QRView` widget.
class QRPainter extends CustomPainter {
  const QRPainter({required this.matrix, required this.style});

  final QRMatrix matrix;
  final QRStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height);
    if (side <= 0) return;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    paintSquare(canvas, side);
    canvas.restore();
  }

  /// Paints into a square of [side] with the origin at (0,0).
  void paintSquare(Canvas canvas, double side) {
    final layout = QRLayout.compute(side, style, matrix.size);
    final geo = QRGeometry(matrix, style, layout);
    final fg = style.foregroundColor;
    final frame = style.frame;
    final frameColor = frame.color ?? fg;

    // ---- frame background -------------------------------------------------
    if (frame.style == QRFrameStyle.brand && layout.frameRect != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(layout.frameRect!, Radius.circular(side * 0.06)),
        Paint()
          ..isAntiAlias = true
          ..color = frameColor,
      );
    }

    // ---- panel background ---------------------------------------------------
    if (!style.transparentBackground) {
      final bg = Paint()
        ..isAntiAlias = true
        ..color = style.backgroundColor;
      if (layout.panelRadius > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(layout.panel, Radius.circular(layout.panelRadius)),
          bg,
        );
      } else {
        canvas.drawRect(layout.panel, bg);
      }
    }

    // ---- frame outline ----------------------------------------------------
    if ((frame.style == QRFrameStyle.rounded || frame.style == QRFrameStyle.scanMe) &&
        layout.frameRect != null) {
      final stroke = side * 0.018;
      canvas.drawRRect(
        RRect.fromRectAndRadius(layout.frameRect!.deflate(stroke / 2), Radius.circular(side * 0.06)),
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = frameColor,
      );
    }

    // ---- data modules -----------------------------------------------------
    final modulePaint = Paint()..isAntiAlias = true;
    if (style.gradient != null) {
      modulePaint.shader = style.gradient!.createShader(layout.panel);
    } else {
      modulePaint.color = fg;
    }
    final path = Path();
    for (final prim in geo.modules()) {
      if (style.shape == QRShape.custom && style.customModulePath != null) {
        path.addPath(style.customModulePath!(prim.rect), Offset.zero);
      } else {
        addPrimToPath(path, prim);
      }
    }
    canvas.drawPath(path, modulePaint);

    // ---- finder patterns ----------------------------------------------------
    final outerPaint = Paint()..isAntiAlias = true;
    final innerPaint = Paint()..isAntiAlias = true;
    if (style.eyeColor != null) {
      outerPaint.color = style.eyeColor!;
    } else if (style.gradient != null) {
      outerPaint.shader = style.gradient!.createShader(layout.panel);
    } else {
      outerPaint.color = fg;
    }
    if (style.eyeInnerColor != null) {
      innerPaint.color = style.eyeInnerColor!;
    } else {
      innerPaint
        ..color = outerPaint.color
        ..shader = outerPaint.shader;
    }
    for (final eye in geo.eyes()) {
      final ring = Path()..fillType = PathFillType.evenOdd;
      addPrimToPath(ring, eye.outer);
      addPrimToPath(ring, eye.hole);
      canvas.drawPath(ring, outerPaint);
      final center = Path();
      addPrimToPath(center, eye.center);
      canvas.drawPath(center, innerPaint);
    }

    // ---- logo -------------------------------------------------------------
    final logo = style.logo;
    final box = geo.logoRect;
    if (logo != null && box != null) _paintLogo(canvas, logo, box);

    // ---- label ------------------------------------------------------------
    if (frame.hasLabel && layout.labelRect != null) {
      _paintLabel(canvas, layout, frameColor);
    }
  }

  void _paintLogo(Canvas canvas, QRLogo logo, Rect box) {
    final bg = logo.backgroundColor ?? style.backgroundColor;
    final clip = Path();
    switch (logo.shape) {
      case QRLogoShape.square:
        clip.addRect(box);
      case QRLogoShape.roundedSquare:
        clip.addRRect(RRect.fromRectAndRadius(box, Radius.circular(box.width * 0.22)));
      case QRLogoShape.circle:
        clip.addOval(box);
    }
    canvas.drawPath(
      clip,
      Paint()
        ..isAntiAlias = true
        ..color = bg.withAlpha(255),
    );
    final inner = box.deflate(box.width * logo.paddingFraction.clamp(0.0, 0.45));
    final img = logo.image;
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final scale = math.min(inner.width / iw, inner.height / ih);
    final dst = Rect.fromCenter(center: inner.center, width: iw * scale, height: ih * scale);
    canvas.save();
    canvas.clipPath(clip);
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, iw, ih),
      dst,
      Paint()
        ..isAntiAlias = true
        ..filterQuality = FilterQuality.high,
    );
    canvas.restore();
  }

  void _paintLabel(Canvas canvas, QRLayout layout, Color frameColor) {
    final frame = style.frame;
    final rect = layout.labelRect!;
    Color textColor;
    switch (frame.style) {
      case QRFrameStyle.caption:
        textColor = frame.textColor ?? frameColor;
      case QRFrameStyle.scanMe:
        final pill = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
        canvas.drawRRect(
          pill,
          Paint()
            ..isAntiAlias = true
            ..color = frameColor,
        );
        textColor = frame.textColor ?? _on(frameColor);
      default:
        textColor = frame.textColor ?? _on(frameColor);
    }
    var fontSize = rect.height * 0.46;
    TextPainter tp;
    do {
      tp = TextPainter(
        text: TextSpan(
          text: frame.label,
          style: TextStyle(
            color: textColor,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: fontSize * 0.08,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      fontSize *= 0.92;
    } while (tp.width > rect.width * 0.9 && fontSize > 4);
    tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2));
    tp.dispose();
  }

  static Color _on(Color c) =>
      c.computeLuminance() > 0.5 ? const Color(0xFF0B1220) : const Color(0xFFFFFFFF);

  @override
  bool shouldRepaint(QRPainter old) => old.matrix != matrix || old.style != style;
}
