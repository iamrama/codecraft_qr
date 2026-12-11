import 'dart:async';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';
import '../content_builder/content_form_screen.dart';
import '../content_builder/content_types.dart';
import '../generator/generated_screen.dart';
import '../../app/create_flow.dart';
import '../scan_result/scan_result_screen.dart';

/// Screen 1 – Dashboard.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<QRHistoryEntry> _recent = const [];
  int _count = 0;
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _load();
    _sub = CodeCraftQR.history.changes.listen((_) => _load());
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final recent = await CodeCraftQR.getHistory(limit: 3);
    final count = await CodeCraftQR.history.count();
    if (mounted) setState(() {
      _recent = recent;
      _count = count;
    });
  }

  void _openEntry(QRHistoryEntry e) {
    if (e.kind == QRHistoryKind.generated) {
      final flow = CreateFlow(
        payload: e.payload,
        type: e.contentType,
        title: e.title,
        style: e.style ?? AppScope.read(context).defaultStyle,
        summary: {'title': e.title},
        historyId: e.id,
      );
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GeneratedScreen(flow: flow)));
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ScanResultScreen(
          result: QRScanResult(rawValue: e.payload, timestamp: e.createdAt),
          alreadySaved: true,
        ),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final hero = CodeCraftQR.generateSync(
      'https://iamrama.co.in/',
      style: QRStyle.modern.copyWith(backgroundColor: const Color(0xFFFFFFFF)),
    );
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
        children: [
          Row(children: [
            IconButton(
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: () => showAboutDialog(
                context: context,
                applicationName: 'CodeCraft QR Studio',
                applicationVersion: '0.1.0',
                children: const [Text('Create. Scan. Customize. Manage.\nhttps://iamrama.co.in/')],
              ),
            ),
            Expanded(
              child: Center(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: 'CodeCraft ', style: TextStyle(color: context.cText)),
                    const TextSpan(text: 'QR', style: TextStyle(color: AppColors.accent)),
                  ]),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                ),
              ),
            ),
            const SizedBox(width: 48),
          ]),
          const SizedBox(height: 10),
          GlassCard(
            radius: 26,
            padding: const EdgeInsets.all(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF16305F), Color(0xFF1B2250)],
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Create & Scan\nQR Codes',
                      style: TextStyle(fontSize: 24, height: 1.15, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(height: 8),
                  Text('Generate, customize, scan and manage all your QR codes.',
                      style: TextStyle(fontSize: 13, color: Colors.white.op(0.7))),
                ]),
              ),
              const SizedBox(width: 12),
              Transform.rotate(angle: 0.1, child: QRPlate(result: hero, size: 112)),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: GradientButton(
                label: 'Generate QR',
                icon: Icons.qr_code_2_rounded,
                height: 74,
                onPressed: () => app.goTo(1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: 'Scan QR',
                icon: Icons.qr_code_scanner_rounded,
                colors: AppColors.purpleGradient,
                height: 74,
                onPressed: () => app.goTo(2),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            for (final t in const [QRContentType.wifi, QRContentType.contact, QRContentType.upi])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _Shortcut(
                    type: t,
                    label: TypeStyle.of(t).label,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ContentFormScreen(info: infoFor(t))),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _Shortcut(type: QRContentType.deepLink, label: 'More', icon: Icons.apps_rounded, onTap: () => app.goTo(1)),
            ),
          ]),
          SectionTitle(
            'Recent Activity',
            trailing: TextButton(onPressed: () => app.goTo(3), child: const Text('View All')),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Text(
              app.historyEnabled ? '$_count saved QR codes' : 'History is turned off',
              style: context.tt.bodySmall,
            ),
          ),
          if (_recent.isEmpty)
            GlassCard(
              child: Row(children: [
                Icon(Icons.history_rounded, color: context.cSecondary),
                const SizedBox(width: 12),
                Expanded(child: Text('Nothing here yet. Generate or scan a QR code to get started.', style: context.tt.bodySmall)),
              ]),
            )
          else
            for (final e in _recent)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  onTap: () => _openEntry(e),
                  child: Row(children: [
                    TypeIcon(e.contentType, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleMedium),
                        Text('${e.kind == QRHistoryKind.generated ? 'Generated' : 'Scanned'} · ${formatWhen(e.createdAt)}',
                            style: context.tt.bodySmall),
                      ]),
                    ),
                    Icon(Icons.chevron_right_rounded, color: context.cSecondary),
                  ]),
                ),
              ),
        ],
      ),
    );
  }
}

/// "Today, 10:24 AM" / "Yesterday, 6:40 PM" / "Nov 28, 2:18 PM".
String formatWhen(DateTime t) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(t.year, t.month, t.day);
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final time = '$h:${t.minute.toString().padLeft(2, '0')} ${t.hour >= 12 ? 'PM' : 'AM'}';
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today, $time';
  if (diff == 1) return 'Yesterday, $time';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${months[t.month - 1]} ${t.day}, $time';
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.type, required this.label, required this.onTap, this.icon});
  final QRContentType type;
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => GlassCard(
        radius: 18,
        padding: const EdgeInsets.symmetric(vertical: 12),
        onTap: onTap,
        child: Column(children: [
          icon == null
              ? TypeIcon(type, size: 34)
              : Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: context.cSecondary.op(0.2)),
                  child: Icon(icon, size: 20, color: context.cText),
                ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}
