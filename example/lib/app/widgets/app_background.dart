import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Deep navy backdrop with soft blue / purple glows (dark) or a clean tint (light).
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF0E1830), AppColors.bg, Color(0xFF0A0F1C)]
              : const [Color(0xFFEAF1FF), AppColors.lightBg, Color(0xFFF7F9FD)],
        ),
      ),
      child: Stack(children: [
        Positioned(
          top: -120,
          left: -80,
          child: _Glow(color: AppColors.primary.op(dark ? 0.28 : 0.14), size: 320),
        ),
        Positioned(
          bottom: -140,
          right: -100,
          child: _Glow(color: AppColors.purple.op(dark ? 0.22 : 0.10), size: 340),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.op(0)]),
          ),
        ),
      );
}
