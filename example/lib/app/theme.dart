import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Brand palette from the CodeCraft QR design.
class AppColors {
  const AppColors._();
  static const bg = Color(0xFF0B1220);
  static const surface = Color(0xFF151F30);
  static const surfaceHigh = Color(0xFF1B2840);
  static const primary = Color(0xFF3488FF);
  static const accent = Color(0xFF51D7FF);
  static const purple = Color(0xFF7B3FF2);
  static const success = Color(0xFF22C98A);
  static const warning = Color(0xFFFFB547);
  static const error = Color(0xFFF05263);
  static const text = Color(0xFFF8FAFC);
  static const secondary = Color(0xFF9AA9BC);

  static const lightBg = Color(0xFFF3F6FC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightText = Color(0xFF0B1220);
  static const lightSecondary = Color(0xFF5B6B80);

  static const blueGradient = [Color(0xFF3B93FF), Color(0xFF1F6BFF)];
  static const purpleGradient = [Color(0xFF8A5BFF), Color(0xFF5B3BE0)];
}

extension ColorOpacity on Color {
  Color op(double opacity) => withValues(alpha: opacity);
}

/// Convenience accessors that adapt to the active theme.
extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get cText => isDark ? AppColors.text : AppColors.lightText;
  Color get cSecondary => isDark ? AppColors.secondary : AppColors.lightSecondary;
  Color get cSurface => isDark ? AppColors.surface : AppColors.lightSurface;
  Color get cBg => isDark ? AppColors.bg : AppColors.lightBg;
  TextTheme get tt => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final text = dark ? AppColors.text : AppColors.lightText;
  final sec = dark ? AppColors.secondary : AppColors.lightSecondary;
  final scheme = ColorScheme(
    brightness: b,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.accent,
    onSecondary: AppColors.bg,
    error: AppColors.error,
    onError: Colors.white,
    surface: dark ? AppColors.surface : AppColors.lightSurface,
    onSurface: text,
    surfaceContainerHighest: dark ? AppColors.surfaceHigh : const Color(0xFFE8EEF8),
    outline: dark ? const Color(0xFF2A3A55) : const Color(0xFFD3DCEA),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    textTheme: base.textTheme.apply(bodyColor: text, displayColor: text).copyWith(
          headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: text, letterSpacing: -0.3),
          titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: text, letterSpacing: -0.2),
          titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: text),
          bodyMedium: TextStyle(fontSize: 14, color: text, height: 1.35),
          bodySmall: TextStyle(fontSize: 12, color: sec, height: 1.3),
          labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: text),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: text,
      systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF0F1A2D) : const Color(0xFFF0F4FA),
      hintStyle: TextStyle(color: sec.op(0.7)),
      labelStyle: TextStyle(color: sec),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(scheme.outline),
      enabledBorder: border(scheme.outline.op(0.7)),
      focusedBorder: border(AppColors.accent, 1.6),
      errorBorder: border(AppColors.error),
      focusedErrorBorder: border(AppColors.error, 1.6),
    ),
    dividerColor: scheme.outline.op(0.5),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : sec),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.primary : scheme.outline,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.accent,
      inactiveTrackColor: scheme.outline,
      thumbColor: AppColors.accent,
      overlayColor: AppColors.accent.op(0.15),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.surfaceHigh,
      contentTextStyle: const TextStyle(color: AppColors.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? AppColors.surface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? AppColors.surface : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
  );
}
