import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../models/qr_scan_result.dart';
import 'qr_scanner_controller.dart';

/// Look of the scanning frame.
@immutable
class QRScannerOverlayStyle {
  const QRScannerOverlayStyle({
    this.color = const Color(0xFF51D7FF),
    this.dimColor = const Color(0x99000000),
    this.cornerLength = 36,
    this.strokeWidth = 4,
    this.cornerRadius = 18,
    this.showScanLine = true,
  });

  final Color color;
  final Color dimColor;
  final double cornerLength;
  final double strokeWidth;
  final double cornerRadius;
  final bool showScanLine;
}

/// Live camera preview with a scan frame overlay.
///
/// ```dart
/// final controller = CodeCraftQR.createScanner();
/// QRScannerView(controller: controller, onScan: (r) => print(r.parsed.type));
/// ```
class QRScannerView extends StatefulWidget {
  const QRScannerView({
    super.key,
    required this.controller,
    this.onScan,
    this.overlayStyle = const QRScannerOverlayStyle(),
    this.autoStart = true,
    this.errorBuilder,
  });

  final QRScannerController controller;

  /// Called for each accepted result.
  final void Function(QRScanResult result)? onScan;
  final QRScannerOverlayStyle overlayStyle;

  /// Start the camera when the widget is inserted.
  final bool autoStart;

  /// Replaces the default error panel (permission denied, camera missing).
  final Widget Function(BuildContext context, QRScannerValue value, VoidCallback retry)? errorBuilder;

  @override
  State<QRScannerView> createState() => _QRScannerViewState();
}

class _QRScannerViewState extends State<QRScannerView> with SingleTickerProviderStateMixin {
  late final AnimationController _line = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    widget.controller.onResult = widget.onScan;
    if (widget.autoStart) widget.controller.start();
  }

  @override
  void didUpdateWidget(QRScannerView old) {
    super.didUpdateWidget(old);
    widget.controller.onResult = widget.onScan;
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  Rect _window(BoxConstraints c) {
    final side = math.min(c.maxWidth, c.maxHeight) * widget.controller.config.scanAreaFraction;
    return Rect.fromCenter(center: Offset(c.maxWidth / 2, c.maxHeight / 2), width: side, height: side);
  }

  @override
  Widget build(BuildContext context) {
    final ctl = widget.controller;
    return LayoutBuilder(builder: (context, constraints) {
      final window = _window(constraints);
      return ValueListenableBuilder<QRScannerValue>(
        valueListenable: ctl.value,
        builder: (context, value, _) {
          if (value.error != null) {
            final retry = () => ctl.start();
            return widget.errorBuilder?.call(context, value, retry) ??
                _DefaultError(message: value.error!.message, onRetry: retry);
          }
          return Stack(fit: StackFit.expand, children: [
            ctl.buildPreview(context, scanWindow: ctl.config.restrictToScanArea ? window : null),
            AnimatedBuilder(
              animation: _line,
              builder: (_, __) => CustomPaint(
                painter: _OverlayPainter(
                  window: window,
                  style: widget.overlayStyle,
                  lineT: _line.value,
                  paused: value.paused,
                ),
              ),
            ),
            if (value.paused)
              const Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: _Chip('Paused'),
                ),
              ),
          ]);
        },
      );
    });
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xCC0B1220),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Text(
            text,
            style: const TextStyle(
              color: Color(0xFFF8FAFC),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      );
}

class _DefaultError extends StatelessWidget {
  const _DefaultError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF0B1220),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFF8FAFC),
                  fontSize: 15,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: onRetry,
                child: const _Chip('Try again'),
              ),
            ]),
          ),
        ),
      );
}

class _OverlayPainter extends CustomPainter {
  _OverlayPainter({
    required this.window,
    required this.style,
    required this.lineT,
    required this.paused,
  });

  final Rect window;
  final QRScannerOverlayStyle style;
  final double lineT;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(window, Radius.circular(style.cornerRadius));
    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(r);
    canvas.drawPath(dim, Paint()..color = style.dimColor);

    final color = paused ? style.color.withAlpha(110) : style.color;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = style.strokeWidth
      ..strokeCap = StrokeCap.round;
    final l = style.cornerLength;
    final k = style.cornerRadius;
    final w = window;
    void corner(Offset c, double dx, double dy) {
      final path = Path()
        ..moveTo(c.dx, c.dy + dy * l)
        ..lineTo(c.dx, c.dy + dy * k)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + dx * k, c.dy)
        ..lineTo(c.dx + dx * l, c.dy);
      canvas.drawPath(path, p);
    }

    corner(w.topLeft, 1, 1);
    corner(w.topRight, -1, 1);
    corner(w.bottomLeft, 1, -1);
    corner(w.bottomRight, -1, -1);

    if (style.showScanLine && !paused) {
      final y = w.top + 12 + (w.height - 24) * lineT;
      canvas.drawLine(
        Offset(w.left + 16, y),
        Offset(w.right - 16, y),
        Paint()
          ..strokeWidth = 2
          ..shader = ui.Gradient.linear(
            Offset(w.left, y),
            Offset(w.right, y),
            [color.withAlpha(0), color, color.withAlpha(0)],
            const [0, 0.5, 1],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_OverlayPainter old) =>
      old.window != window || old.lineT != lineT || old.paused != paused || old.style != style;
}
