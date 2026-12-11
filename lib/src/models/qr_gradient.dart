import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Immutable gradient description used for QR foreground colouring.
@immutable
class QRGradient {
  /// Linear gradient rotated by [angleDegrees] (0 = left→right, 90 = top→bottom).
  const QRGradient.linear({required this.colors, this.angleDegrees = 45})
      : type = QRGradientType.linear;

  /// Radial gradient from the centre outwards.
  const QRGradient.radial({required this.colors})
      : type = QRGradientType.radial,
        angleDegrees = 0;

  final QRGradientType type;
  final List<Color> colors;
  final double angleDegrees;

  /// Start/end points for a linear gradient across [rect].
  (Offset, Offset) linearPoints(Rect rect) {
    final a = angleDegrees * math.pi / 180.0;
    final dir = Offset(math.cos(a), math.sin(a));
    final half = (rect.width * dir.dx.abs() + rect.height * dir.dy.abs()) / 2;
    return (rect.center - dir * half, rect.center + dir * half);
  }

  /// Creates a shader covering [rect].
  Shader createShader(Rect rect) {
    if (type == QRGradientType.radial) {
      return Gradient.radial(rect.center, rect.shortestSide * 0.75, colors);
    }
    final (from, to) = linearPoints(rect);
    return Gradient.linear(from, to, colors);
  }

  Map<String, Object?> toJson() => {
        'type': type.name,
        'colors': [for (final c in colors) c.toARGB32()],
        'angle': angleDegrees,
      };

  static QRGradient? fromJson(Object? json) {
    if (json is! Map) return null;
    final colors = [
      for (final c in (json['colors'] as List? ?? const [])) Color((c as num).toInt()),
    ];
    if (colors.length < 2) return null;
    if (json['type'] == QRGradientType.radial.name) {
      return QRGradient.radial(colors: colors);
    }
    return QRGradient.linear(
      colors: colors,
      angleDegrees: (json['angle'] as num?)?.toDouble() ?? 45,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QRGradient &&
      other.type == type &&
      other.angleDegrees == angleDegrees &&
      listEquals(other.colors, colors);

  @override
  int get hashCode => Object.hash(type, angleDegrees, Object.hashAll(colors));
}
