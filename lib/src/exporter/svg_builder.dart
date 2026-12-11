import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../core/color_utils.dart';
import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_matrix.dart';
import '../models/qr_style.dart';
import '../renderer/qr_geometry.dart';
import '../renderer/qr_layout.dart';

/// Builds standalone SVG documents for QR codes. Output contains only static
/// shapes, gradients, a text label (escaped) and an optional embedded PNG logo
/// (`data:image/png;base64`). No scripts, no external references.
class QRSvgBuilder {
  const QRSvgBuilder._();

  /// Escapes text for use inside XML and drops characters that XML forbids.
  static String escape(String input) {
    final b = StringBuffer();
    for (final r in input.runes) {
      final ok = r == 0x9 || r == 0xA || r == 0xD || (r >= 0x20 && r <= 0xD7FF) || (r >= 0xE000 && r <= 0xFFFD) || (r >= 0x10000 && r <= 0x10FFFF);
      if (!ok) continue;
      switch (r) {
        case 0x26:
          b.write('&amp;');
        case 0x3C:
          b.write('&lt;');
        case 0x3E:
          b.write('&gt;');
        case 0x22:
          b.write('&quot;');
        case 0x27:
          b.write('&apos;');
        default:
          b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  /// Heuristic safety check used on every generated document.
  static bool isSafe(String svg) {
    // Text nodes are escaped by [escape]; inspect markup only.
    final lower = svg.toLowerCase().replaceAll(RegExp(r'>[^<]*<'), '><');
    if (lower.contains('<script') ||
        lower.contains('<foreignobject') ||
        lower.contains('<iframe') ||
        lower.contains('javascript:') ||
        lower.contains('<!entity') ||
        lower.contains('<!doctype') ||
        RegExp(r'\son[a-z]+\s*=').hasMatch(lower)) {
      return false;
    }
    for (final m in RegExp(r'href\s*=\s*"([^"]*)"').allMatches(lower)) {
      final v = m.group(1)!;
      if (!(v.startsWith('data:image/png;base64,') || v.startsWith('#'))) return false;
    }
    return true;
  }

  static String _n(double v) {
    var s = v.toStringAsFixed(2);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return s == '-0' ? '0' : s;
  }

  static String _primPath(QRPrim p) {
    final r = p.rect;
    if (p.isCircle) {
      final rad = r.width / 2;
      return 'M${_n(r.left)} ${_n(r.center.dy)}a${_n(rad)} ${_n(rad)} 0 1 0 ${_n(r.width)} 0a${_n(rad)} ${_n(rad)} 0 1 0 ${_n(-r.width)} 0z';
    }
    if (p.radius > 0) {
      final k = p.radius;
      final w = r.width - 2 * k;
      final h = r.height - 2 * k;
      return 'M${_n(r.left + k)} ${_n(r.top)}h${_n(w)}a${_n(k)} ${_n(k)} 0 0 1 ${_n(k)} ${_n(k)}v${_n(h)}a${_n(k)} ${_n(k)} 0 0 1 ${_n(-k)} ${_n(k)}h${_n(-w)}a${_n(k)} ${_n(k)} 0 0 1 ${_n(-k)} ${_n(-k)}v${_n(-h)}a${_n(k)} ${_n(k)} 0 0 1 ${_n(k)} ${_n(-k)}z';
    }
    return 'M${_n(r.left)} ${_n(r.top)}h${_n(r.width)}v${_n(r.height)}h${_n(-r.width)}z';
  }

  static String _fill(ui.Color c) => 'fill="${c.hex}"${c.a8 < 255 ? ' fill-opacity="${_n(c.opacity8)}"' : ''}';

  /// Builds the SVG. [size] is both the width and height in user units.
  static Future<String> build(
    QRMatrix matrix,
    QRStyle style, {
    required int size,
    double margin = 0,
    String title = 'QR code',
  }) async {
    final inner = size - 2 * margin;
    final layout = QRLayout.compute(inner, style, matrix.size);
    final geo = QRGeometry(matrix, style, layout);
    final fg = style.foregroundColor;
    final frame = style.frame;
    final frameColor = frame.color ?? fg;
    final out = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8"?>\n')
      ..write('<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 $size $size" role="img">')
      ..write('<title>${escape(title)}</title>');

    // ---- defs: gradient + logo clip -------------------------------------
    final defs = StringBuffer();
    final g = style.gradient;
    if (g != null) {
      final stops = StringBuffer();
      for (var i = 0; i < g.colors.length; i++) {
        final c = g.colors[i];
        final off = g.colors.length == 1 ? 0.0 : i / (g.colors.length - 1);
        stops.write('<stop offset="${_n(off)}" stop-color="${c.hex}"${c.a8 < 255 ? ' stop-opacity="${_n(c.opacity8)}"' : ''}/>');
      }
      final p = layout.panel;
      if (g.type == QRGradientType.radial) {
        defs.write('<radialGradient id="qrg" gradientUnits="userSpaceOnUse" cx="${_n(p.center.dx)}" cy="${_n(p.center.dy)}" r="${_n(p.shortestSide * 0.75)}">$stops</radialGradient>');
      } else {
        final (a, b) = g.linearPoints(p);
        defs.write('<linearGradient id="qrg" gradientUnits="userSpaceOnUse" x1="${_n(a.dx)}" y1="${_n(a.dy)}" x2="${_n(b.dx)}" y2="${_n(b.dy)}">$stops</linearGradient>');
      }
    }
    final logo = style.logo;
    final box = geo.logoRect;
    String? logoData;
    if (logo != null && box != null) {
      final bytes = await logo.image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes != null) {
        logoData = base64Encode(Uint8List.view(bytes.buffer, bytes.offsetInBytes, bytes.lengthInBytes));
        final clip = switch (logo.shape) {
          QRLogoShape.square => _primPath(QRPrim(box)),
          QRLogoShape.roundedSquare => _primPath(QRPrim(box, radius: box.width * 0.22)),
          QRLogoShape.circle => _primPath(QRPrim(box, isCircle: true)),
        };
        defs.write('<clipPath id="qrl"><path d="$clip"/></clipPath>');
      }
    }
    if (defs.isNotEmpty) out.write('<defs>$defs</defs>');

    final gradFill = 'fill="url(#qrg)"';
    String modFill(ui.Color c) => g != null ? gradFill : _fill(c);
    out.write('<g transform="translate(${_n(margin)} ${_n(margin)})">');

    // ---- backgrounds ---------------------------------------------------------
    if (frame.style == QRFrameStyle.brand && layout.frameRect != null) {
      final r = layout.frameRect!;
      out.write('<rect x="${_n(r.left)}" y="${_n(r.top)}" width="${_n(r.width)}" height="${_n(r.height)}" rx="${_n(inner * 0.06)}" ${_fill(frameColor)}/>');
    }
    if (!style.transparentBackground) {
      final p = layout.panel;
      out.write('<rect x="${_n(p.left)}" y="${_n(p.top)}" width="${_n(p.width)}" height="${_n(p.height)}"${layout.panelRadius > 0 ? ' rx="${_n(layout.panelRadius)}"' : ''} ${_fill(style.backgroundColor)}/>');
    }
    if ((frame.style == QRFrameStyle.rounded || frame.style == QRFrameStyle.scanMe) && layout.frameRect != null) {
      final stroke = inner * 0.018;
      final r = layout.frameRect!.deflate(stroke / 2);
      out.write('<rect x="${_n(r.left)}" y="${_n(r.top)}" width="${_n(r.width)}" height="${_n(r.height)}" rx="${_n(inner * 0.06)}" fill="none" stroke="${frameColor.hex}" stroke-width="${_n(stroke)}"/>');
    }

    // ---- modules ---------------------------------------------------------------
    final d = StringBuffer();
    for (final p in geo.modules(svgSafe: true)) {
      d.write(_primPath(p));
    }
    if (d.isNotEmpty) out.write('<path d="$d" ${modFill(fg)}/>');

    // ---- eyes --------------------------------------------------------------------
    final outerFill = style.eyeColor != null ? _fill(style.eyeColor!) : modFill(fg);
    final innerFill = style.eyeInnerColor != null
        ? _fill(style.eyeInnerColor!)
        : outerFill;
    for (final eye in geo.eyes()) {
      out
        ..write('<path fill-rule="evenodd" d="${_primPath(eye.outer)}${_primPath(eye.hole)}" $outerFill/>')
        ..write('<path d="${_primPath(eye.center)}" $innerFill/>');
    }

    // ---- logo -----------------------------------------------------------------
    if (logo != null && box != null && logoData != null) {
      final bg = logo.backgroundColor ?? style.backgroundColor;
      final shapePath = switch (logo.shape) {
        QRLogoShape.square => _primPath(QRPrim(box)),
        QRLogoShape.roundedSquare => _primPath(QRPrim(box, radius: box.width * 0.22)),
        QRLogoShape.circle => _primPath(QRPrim(box, isCircle: true)),
      };
      out.write('<path d="$shapePath" fill="${bg.hex}"/>');
      final inset = box.width * logo.paddingFraction.clamp(0.0, 0.45);
      final inn = box.deflate(inset);
      out.write('<image clip-path="url(#qrl)" x="${_n(inn.left)}" y="${_n(inn.top)}" width="${_n(inn.width)}" height="${_n(inn.height)}" preserveAspectRatio="xMidYMid meet" href="data:image/png;base64,$logoData"/>');
    }

    // ---- label -----------------------------------------------------------------
    if (frame.hasLabel && layout.labelRect != null) {
      final r = layout.labelRect!;
      ui.Color textColor;
      switch (frame.style) {
        case QRFrameStyle.caption:
          textColor = frame.textColor ?? frameColor;
        case QRFrameStyle.scanMe:
          out.write('<rect x="${_n(r.left)}" y="${_n(r.top)}" width="${_n(r.width)}" height="${_n(r.height)}" rx="${_n(r.height / 2)}" ${_fill(frameColor)}/>');
          textColor = frame.textColor ?? _on(frameColor);
        default:
          textColor = frame.textColor ?? _on(frameColor);
      }
      final fs = r.height * 0.46;
      out.write('<text x="${_n(r.center.dx)}" y="${_n(r.center.dy)}" text-anchor="middle" dominant-baseline="central" font-family="Arial, Helvetica, sans-serif" font-weight="800" font-size="${_n(fs)}" letter-spacing="${_n(fs * 0.08)}" ${_fill(textColor)}>${escape(frame.label)}</text>');
    }
    out.write('</g></svg>');

    var svg = out.toString();
    // Margin area for non-transparent backgrounds: insert a full-size rect first.
    if (!style.transparentBackground && margin > 0) {
      final rect = '<rect width="$size" height="$size" ${_fill(style.backgroundColor)}/>';
      final idx = svg.indexOf('<g transform');
      svg = svg.substring(0, idx) + rect + svg.substring(idx);
    }
    if (!isSafe(svg)) {
      throw const QRException(QRErrorCode.exportFailed, 'Generated SVG failed the safety check.');
    }
    return svg;
  }

  static ui.Color _on(ui.Color c) =>
      c.computeLuminance() > 0.5 ? const ui.Color(0xFF0B1220) : const ui.Color(0xFFFFFFFF);
}
