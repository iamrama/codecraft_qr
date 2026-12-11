import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'qr_frame.dart';
import 'qr_gradient.dart';
import 'qr_logo.dart';

/// Builds the outline of one module for [QRShape.custom]. The returned path
/// must lie inside the given [Rect].
typedef QRModulePathBuilder = Path Function(Rect moduleRect);

/// Immutable visual description of a QR code.
@immutable
class QRStyle {
  const QRStyle({
    this.foregroundColor = const Color(0xFF000000),
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.gradient,
    this.shape = QRShape.square,
    this.eyeShape = QREyeShape.square,
    this.eyeColor,
    this.eyeInnerColor,
    this.errorCorrection = QRErrorCorrection.medium,
    this.quietZoneModules = 4,
    this.logo,
    this.frame = const QRFrame(),
    this.transparentBackground = false,
    this.customModulePath,
  });

  final Color foregroundColor;
  final Color backgroundColor;

  /// When set, replaces [foregroundColor] for data modules.
  final QRGradient? gradient;
  final QRShape shape;
  final QREyeShape eyeShape;

  /// Outer ring colour of the finder patterns (defaults to foreground).
  final Color? eyeColor;

  /// Centre dot colour of the finder patterns (defaults to [eyeColor]).
  final Color? eyeInnerColor;
  final QRErrorCorrection errorCorrection;

  /// Quiet zone width in modules (spec requires 4).
  final int quietZoneModules;
  final QRLogo? logo;
  final QRFrame frame;

  /// Skips painting the background (PNG/PDF keep alpha, SVG omits the rect).
  final bool transparentBackground;

  /// Used when [shape] is [QRShape.custom]. Rendered in PNG/PDF; SVG export
  /// falls back to squares.
  final QRModulePathBuilder? customModulePath;

  QRStyle copyWith({
    Color? foregroundColor,
    Color? backgroundColor,
    QRGradient? gradient,
    bool clearGradient = false,
    QRShape? shape,
    QREyeShape? eyeShape,
    Color? eyeColor,
    bool clearEyeColor = false,
    Color? eyeInnerColor,
    bool clearEyeInnerColor = false,
    QRErrorCorrection? errorCorrection,
    int? quietZoneModules,
    QRLogo? logo,
    bool clearLogo = false,
    QRFrame? frame,
    bool? transparentBackground,
    QRModulePathBuilder? customModulePath,
  }) =>
      QRStyle(
        foregroundColor: foregroundColor ?? this.foregroundColor,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        gradient: clearGradient ? null : (gradient ?? this.gradient),
        shape: shape ?? this.shape,
        eyeShape: eyeShape ?? this.eyeShape,
        eyeColor: clearEyeColor ? null : (eyeColor ?? this.eyeColor),
        eyeInnerColor: clearEyeInnerColor ? null : (eyeInnerColor ?? this.eyeInnerColor),
        errorCorrection: errorCorrection ?? this.errorCorrection,
        quietZoneModules: quietZoneModules ?? this.quietZoneModules,
        logo: clearLogo ? null : (logo ?? this.logo),
        frame: frame ?? this.frame,
        transparentBackground: transparentBackground ?? this.transparentBackground,
        customModulePath: customModulePath ?? this.customModulePath,
      );

  // ---- Presets -----------------------------------------------------------

  static const QRStyle classic = QRStyle();

  static const QRStyle minimal = QRStyle(
    foregroundColor: Color(0xFF111827),
    errorCorrection: QRErrorCorrection.medium,
  );

  static const QRStyle modern = QRStyle(
    foregroundColor: Color(0xFF3488FF),
    gradient: QRGradient.linear(colors: [Color(0xFF3488FF), Color(0xFF7B3FF2)]),
    shape: QRShape.rounded,
    eyeShape: QREyeShape.rounded,
    errorCorrection: QRErrorCorrection.quartile,
  );

  static const QRStyle roundedPreset = QRStyle(
    foregroundColor: Color(0xFF1565C0),
    shape: QRShape.rounded,
    eyeShape: QREyeShape.rounded,
    errorCorrection: QRErrorCorrection.quartile,
  );

  static const QRStyle corporate = QRStyle(
    foregroundColor: Color(0xFF0B3D91),
    eyeColor: Color(0xFF0B3D91),
    eyeInnerColor: Color(0xFF3488FF),
    shape: QRShape.square,
    eyeShape: QREyeShape.rounded,
    errorCorrection: QRErrorCorrection.quartile,
  );

  static const QRStyle colorful = QRStyle(
    foregroundColor: Color(0xFF7B3FF2),
    gradient: QRGradient.linear(
      colors: [Color(0xFF3488FF), Color(0xFF7B3FF2), Color(0xFFFF4DA6)],
      angleDegrees: 35,
    ),
    shape: QRShape.dots,
    eyeShape: QREyeShape.circle,
    errorCorrection: QRErrorCorrection.quartile,
  );

  static const QRStyle premium = QRStyle(
    foregroundColor: Color(0xFF1A1A2E),
    backgroundColor: Color(0xFFFFF8E7),
    gradient: QRGradient.linear(colors: [Color(0xFF1A1A2E), Color(0xFF3A2C5A)]),
    eyeColor: Color(0xFFB8860B),
    eyeInnerColor: Color(0xFF1A1A2E),
    shape: QRShape.rounded,
    eyeShape: QREyeShape.rounded,
    errorCorrection: QRErrorCorrection.high,
  );

  /// Named presets: Classic, Minimal, Modern, Rounded, Corporate, Colorful, Premium.
  static const Map<String, QRStyle> presets = {
    'Classic': classic,
    'Minimal': minimal,
    'Modern': modern,
    'Rounded': roundedPreset,
    'Corporate': corporate,
    'Colorful': colorful,
    'Premium': premium,
  };

  // ---- Serialisation (logo and custom shapes are not persisted) -----------

  Map<String, Object?> toJson() => {
        'fg': foregroundColor.toARGB32(),
        'bg': backgroundColor.toARGB32(),
        'gradient': gradient?.toJson(),
        'shape': shape == QRShape.custom ? QRShape.square.name : shape.name,
        'eyeShape': eyeShape.name,
        'eyeColor': eyeColor?.toARGB32(),
        'eyeInnerColor': eyeInnerColor?.toARGB32(),
        'ec': errorCorrection.name,
        'quiet': quietZoneModules,
        'frame': frame.toJson(),
        'transparent': transparentBackground,
      };

  static QRStyle fromJson(Map<String, Object?> json) {
    Color? c(Object? v) => v == null ? null : Color((v as num).toInt());
    return QRStyle(
      foregroundColor: c(json['fg']) ?? const Color(0xFF000000),
      backgroundColor: c(json['bg']) ?? const Color(0xFFFFFFFF),
      gradient: QRGradient.fromJson(json['gradient']),
      shape: QRShape.values.asNameMap()[json['shape']] ?? QRShape.square,
      eyeShape: QREyeShape.values.asNameMap()[json['eyeShape']] ?? QREyeShape.square,
      eyeColor: c(json['eyeColor']),
      eyeInnerColor: c(json['eyeInnerColor']),
      errorCorrection:
          QRErrorCorrection.values.asNameMap()[json['ec']] ?? QRErrorCorrection.medium,
      quietZoneModules: (json['quiet'] as num?)?.toInt() ?? 4,
      frame: QRFrame.fromJson(json['frame']),
      transparentBackground: json['transparent'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is QRStyle &&
      other.foregroundColor == foregroundColor &&
      other.backgroundColor == backgroundColor &&
      other.gradient == gradient &&
      other.shape == shape &&
      other.eyeShape == eyeShape &&
      other.eyeColor == eyeColor &&
      other.eyeInnerColor == eyeInnerColor &&
      other.errorCorrection == errorCorrection &&
      other.quietZoneModules == quietZoneModules &&
      other.logo == logo &&
      other.frame == frame &&
      other.transparentBackground == transparentBackground &&
      other.customModulePath == customModulePath;

  @override
  int get hashCode => Object.hash(
        foregroundColor,
        backgroundColor,
        gradient,
        shape,
        eyeShape,
        eyeColor,
        eyeInnerColor,
        errorCorrection,
        quietZoneModules,
        logo,
        frame,
        transparentBackground,
        customModulePath,
      );
}
