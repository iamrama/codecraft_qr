import 'dart:math' as math;
import 'dart:ui';

/// Colour helpers used across the SDK.
extension QRColorX on Color {
  int get a8 => (toARGB32() >> 24) & 0xFF;
  int get r8 => (toARGB32() >> 16) & 0xFF;
  int get g8 => (toARGB32() >> 8) & 0xFF;
  int get b8 => toARGB32() & 0xFF;

  /// `#rrggbb` (alpha is exported separately).
  String get hex => '#${(toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  /// Opacity in the range 0..1.
  double get opacity8 => a8 / 255.0;
}

/// WCAG contrast ratio between two colours (1..21).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// Composites [top] over an opaque [base].
Color flatten(Color top, Color base) {
  final a = top.a8 / 255.0;
  int mix(int t, int b) => (t * a + b * (1 - a)).round().clamp(0, 255);
  return Color.fromARGB(255, mix(top.r8, base.r8), mix(top.g8, base.g8), mix(top.b8, base.b8));
}
