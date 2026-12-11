import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Decorative frame configuration.
@immutable
class QRFrame {
  const QRFrame({this.style = QRFrameStyle.none, this.caption, this.color, this.textColor});

  final QRFrameStyle style;

  /// Text shown for caption/scan-me/brand frames. Defaults to "SCAN ME".
  final String? caption;

  /// Frame/label colour. Defaults to the QR foreground colour.
  final Color? color;

  /// Label text colour. Chosen automatically when null.
  final Color? textColor;

  /// Caption with fallback.
  String get label => (caption == null || caption!.trim().isEmpty) ? 'SCAN ME' : caption!.trim();

  bool get hasLabel =>
      style == QRFrameStyle.caption ||
      style == QRFrameStyle.scanMe ||
      style == QRFrameStyle.brand;

  QRFrame copyWith({QRFrameStyle? style, String? caption, Color? color, Color? textColor}) =>
      QRFrame(
        style: style ?? this.style,
        caption: caption ?? this.caption,
        color: color ?? this.color,
        textColor: textColor ?? this.textColor,
      );

  Map<String, Object?> toJson() => {
        'style': style.name,
        'caption': caption,
        'color': color?.toARGB32(),
        'textColor': textColor?.toARGB32(),
      };

  static QRFrame fromJson(Object? json) {
    if (json is! Map) return const QRFrame();
    return QRFrame(
      style: QRFrameStyle.values.asNameMap()[json['style']] ?? QRFrameStyle.none,
      caption: json['caption'] as String?,
      color: json['color'] == null ? null : Color((json['color'] as num).toInt()),
      textColor: json['textColor'] == null ? null : Color((json['textColor'] as num).toInt()),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QRFrame &&
      other.style == style &&
      other.caption == caption &&
      other.color == color &&
      other.textColor == textColor;

  @override
  int get hashCode => Object.hash(style, caption, color, textColor);
}
