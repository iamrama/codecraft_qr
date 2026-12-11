import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'glass_card.dart';

/// Page frame with a transparent app bar over [AppBackground].
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.showBack = true,
    this.bottom,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final bool showBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(title),
          leading: showBack && Navigator.of(context).canPop()
              ? IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : null,
          automaticallyImplyLeading: false,
          actions: actions,
          bottom: bottom == null ? null : PreferredSize(preferredSize: const Size.fromHeight(64), child: bottom!),
        ),
        body: SafeArea(top: false, child: child),
      );
}

/// 3-step progress: Content → Design → Generate.
class StepIndicator extends StatelessWidget {
  const StepIndicator({super.key, required this.current});
  final int current; // 0,1,2

  @override
  Widget build(BuildContext context) {
    const labels = ['Content', 'Design', 'Generate'];
    Widget dot(int i) {
      final done = i < current;
      final active = i == current;
      return Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? AppColors.success : (active ? AppColors.primary : Colors.transparent),
          border: Border.all(
            color: done ? AppColors.success : (active ? AppColors.accent : context.cSecondary.op(0.5)),
            width: 1.5,
          ),
          boxShadow: active ? [BoxShadow(color: AppColors.accent.op(0.5), blurRadius: 10)] : null,
        ),
        child: Center(
          child: done
              ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
              : Text('${i + 1}',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : context.cSecondary)),
        ),
      );
    }

    Widget line(int i) => Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.only(bottom: 18),
            color: i < current ? AppColors.success : context.cSecondary.op(0.3),
          ),
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < 3; i++) ...[
          Column(children: [
            dot(i),
            const SizedBox(height: 4),
            Text(labels[i],
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: i == current ? FontWeight.w700 : FontWeight.w500,
                    color: i == current ? context.cText : context.cSecondary)),
          ]),
          if (i < 2) line(i),
        ],
      ]),
    );
  }
}

/// Icon + gradient metadata for content types.
class TypeStyle {
  const TypeStyle(this.icon, this.colors, this.label);
  final IconData icon;
  final List<Color> colors;
  final String label;

  static TypeStyle of(QRContentType t) => switch (t) {
        QRContentType.url => const TypeStyle(Icons.link_rounded, [Color(0xFF4C9BFF), Color(0xFF2B6BFF)], 'Website'),
        QRContentType.wifi => const TypeStyle(Icons.wifi_rounded, [Color(0xFF2FE0A0), Color(0xFF18B87A)], 'Wi-Fi'),
        QRContentType.contact => const TypeStyle(Icons.person_rounded, [Color(0xFF35D0D8), Color(0xFF1B93B5)], 'Contact'),
        QRContentType.email => const TypeStyle(Icons.mail_rounded, [Color(0xFF6C8CFF), Color(0xFF4562E8)], 'Email'),
        QRContentType.phone => const TypeStyle(Icons.call_rounded, [Color(0xFF4CD18A), Color(0xFF2DA66A)], 'Phone'),
        QRContentType.sms => const TypeStyle(Icons.sms_rounded, [Color(0xFFFFB547), Color(0xFFF08A1C)], 'SMS'),
        QRContentType.location => const TypeStyle(Icons.location_on_rounded, [Color(0xFFFF6B8B), Color(0xFFE23B66)], 'Location'),
        QRContentType.event => const TypeStyle(Icons.event_rounded, [Color(0xFFA06BFF), Color(0xFF6D3FE0)], 'Event'),
        QRContentType.upi => const TypeStyle(Icons.account_balance_wallet_rounded, [Color(0xFFFF9A3C), Color(0xFFE5671A)], 'UPI'),
        QRContentType.whatsapp => const TypeStyle(Icons.chat_rounded, [Color(0xFF3CDB6E), Color(0xFF1FA84C)], 'WhatsApp'),
        QRContentType.deepLink => const TypeStyle(Icons.apps_rounded, [Color(0xFF8E9BB5), Color(0xFF5E6C88)], 'App link'),
        QRContentType.text => const TypeStyle(Icons.text_fields_rounded, [Color(0xFF8E9BB5), Color(0xFF5E6C88)], 'Text'),
        QRContentType.unknown => const TypeStyle(Icons.help_outline_rounded, [Color(0xFF8E9BB5), Color(0xFF5E6C88)], 'Unknown'),
      };
}

/// Rounded gradient icon tile.
class TypeIcon extends StatelessWidget {
  const TypeIcon(this.type, {super.key, this.size = 44});
  final QRContentType type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = TypeStyle.of(type);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: LinearGradient(colors: s.colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: s.colors.last.op(0.4), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Icon(s.icon, color: Colors.white, size: size * 0.52),
    );
  }
}

/// White rounded plate holding a QR code (always white so it scans on dark UI).
class QRPlate extends StatelessWidget {
  const QRPlate({super.key, required this.result, this.size = 220, this.glow = true});
  final QRResult result;
  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: result.style.transparentBackground ? const Color(0xFFEFEFEF) : result.style.backgroundColor,
          borderRadius: BorderRadius.circular(22),
          boxShadow: glow ? [BoxShadow(color: AppColors.accent.op(0.35), blurRadius: 30, spreadRadius: 1)] : null,
        ),
        child: QRView.result(result, size: size - 12),
      );
}

/// Status chip for validation results.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.op(0.14),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.op(0.5)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 5)],
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
        ]),
      );
}

/// Section title row.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 10),
        child: Row(children: [
          Expanded(child: Text(title, style: context.tt.titleMedium)),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Label / value line used in info cards.
class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.label, required this.value, this.trailing});
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
          Icon(icon, size: 20, color: context.cSecondary),
          const SizedBox(width: 14),
          SizedBox(width: 96, child: Text(label, style: TextStyle(color: context.cSecondary, fontSize: 14))),
          Expanded(
            child: Text(value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: TextStyle(fontWeight: FontWeight.w600, color: context.cText, fontSize: 14)),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ]),
      );
}

/// Shows a snackbar.
void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Card wrapping a list of [InfoRow]s with dividers.
class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: 1, color: Theme.of(context).dividerColor),
          ],
        ]),
      );
}
