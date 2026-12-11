import 'dart:ui' as ui;

import 'package:codecraft_qr/codecraft_qr.dart';

/// Draws a small built-in logo so the logo feature can be tried without
/// picking an image.
Future<QRLogo> makeSampleLogo({double sizeFraction = 0.2}) async {
  const s = 256.0;
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  final bg = ui.Paint()
    ..shader = ui.Gradient.linear(
      const ui.Offset(0, 0),
      const ui.Offset(s, s),
      const [ui.Color(0xFF3488FF), ui.Color(0xFF7B3FF2)],
    );
  c.drawRRect(ui.RRect.fromRectAndRadius(const ui.Rect.fromLTWH(0, 0, s, s), const ui.Radius.circular(56)), bg);
  final w = ui.Paint()
    ..color = const ui.Color(0xFFFFFFFF)
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = 22
    ..strokeCap = ui.StrokeCap.round;
  // Stylised "scan" corners + dot.
  for (final p in [
    [const ui.Offset(64, 100), const ui.Offset(64, 64), const ui.Offset(100, 64)],
    [const ui.Offset(156, 64), const ui.Offset(192, 64), const ui.Offset(192, 100)],
    [const ui.Offset(192, 156), const ui.Offset(192, 192), const ui.Offset(156, 192)],
    [const ui.Offset(100, 192), const ui.Offset(64, 192), const ui.Offset(64, 156)],
  ]) {
    c.drawPath(ui.Path()..moveTo(p[0].dx, p[0].dy)..lineTo(p[1].dx, p[1].dy)..lineTo(p[2].dx, p[2].dy), w);
  }
  c.drawCircle(const ui.Offset(128, 128), 18, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
  final img = await rec.endRecording().toImage(s.toInt(), s.toInt());
  return QRLogo(image: img, sizeFraction: sizeFraction, paddingFraction: 0.0, shape: QRLogoShape.roundedSquare);
}
