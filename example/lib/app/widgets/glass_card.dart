import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Rounded translucent card with a soft glowing border.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.onTap,
    this.selected = false,
    this.margin,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry? margin;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final borderColor = selected
        ? AppColors.accent
        : (dark ? Colors.white.op(0.09) : const Color(0xFFD8E2F2));
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: gradient ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? [const Color(0xFF1A2740).op(0.92), AppColors.surface.op(0.92)]
                  : [Colors.white, const Color(0xFFF7FAFF)],
            ),
        border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
        boxShadow: [
          BoxShadow(
            color: (selected ? AppColors.accent : Colors.black).op(dark ? 0.28 : 0.06),
            blurRadius: selected ? 22 : 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return margin == null ? card : Padding(padding: margin!, child: card);
  }
}
