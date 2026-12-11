import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../app/app_state.dart';
import '../../app/create_flow.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';
import '../export/export_screen.dart';

/// Screen 5 – Generated QR with Save / Share / Export / Print.
class GeneratedScreen extends StatefulWidget {
  const GeneratedScreen({super.key, required this.flow});
  final CreateFlow flow;

  @override
  State<GeneratedScreen> createState() => _GeneratedScreenState();
}

class _GeneratedScreenState extends State<GeneratedScreen> {
  late final QRResult _result = widget.flow.build();

  @override
  void initState() {
    super.initState();
    _store();
  }

  Future<void> _store() async {
    // Stored locally only. Skipped automatically when history is disabled.
    final id = widget.flow.historyId;
    if (id != null) {
      await CodeCraftQR.history.updateStyle(id, _result.style);
    } else {
      await CodeCraftQR.history.addGenerated(_result, title: widget.flow.title);
    }
  }

  Future<void> _save() async {
    try {
      final bytes = await _result.toPng(const QRExportConfig(size: 2048));
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save QR code',
        fileName: 'qr_code.png',
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['png'],
      );
      if (mounted && path != null) toast(context, 'Saved');
    } catch (_) {
      if (mounted) toast(context, 'Could not save the file.');
    }
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    try {
      await _result.share(
        config: const QRExportConfig(size: 1024, fileName: 'qr_code'),
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (_) {
      if (mounted) toast(context, 'Could not share the file.');
    }
  }

  Future<void> _print() async {
    try {
      await Printing.layoutPdf(
        onLayout: (_) => _result.toPdf(const QRExportConfig(printReady: true, printSizeMm: 80)),
        name: 'qr_code',
      );
    } catch (_) {
      if (mounted) toast(context, 'Printing is not available.');
    }
  }

  List<(IconData, String, String)> _rows() {
    final f = widget.flow;
    final rows = <(IconData, String, String)>[
      (Icons.article_outlined, 'Type', TypeStyle.of(f.type).label),
    ];
    const icons = {
      'ssid': Icons.wifi_rounded,
      'security': Icons.shield_outlined,
      'password': Icons.lock_outline_rounded,
      'url': Icons.link_rounded,
      'name': Icons.person_outline_rounded,
    };
    var n = 0;
    for (final e in f.summary.entries) {
      if (n >= 3) break;
      if (e.value.isEmpty || e.key == 'hidden') continue;
      final value = e.key == 'password' ? '••••••••' : e.value;
      rows.add((icons[e.key] ?? Icons.label_outline_rounded, _pretty(e.key), value));
      n++;
    }
    return rows;
  }

  String _pretty(String key) => switch (key) {
        'ssid' => 'Network',
        'upiId' => 'UPI ID',
        _ => key.isEmpty ? key : key[0].toUpperCase() + key.substring(1),
      };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return AppPage(
      title: 'Generated QR',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const StepIndicator(current: 2),
          const SizedBox(height: 8),
          Center(child: QRPlate(result: _result, size: (width - 110).clamp(200.0, 300.0))),
          const SizedBox(height: 16),
          const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.check_circle_rounded, color: AppColors.success, size: 24),
            SizedBox(width: 8),
            Text('QR Code Generated', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 16),
          InfoCard(children: [
            for (final r in _rows()) InfoRow(icon: r.$1, label: r.$2, value: r.$3),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _Action(icon: Icons.download_rounded, label: 'Save', onTap: _save)),
            const SizedBox(width: 10),
            Expanded(child: _Action(icon: Icons.share_rounded, label: 'Share', onTap: _share)),
            const SizedBox(width: 10),
            Expanded(
              child: _Action(
                icon: Icons.ios_share_rounded,
                label: 'Export',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ExportScreen(result: _result)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _Action(icon: Icons.print_rounded, label: 'Print', onTap: _print)),
          ]),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Done',
            icon: Icons.home_rounded,
            onPressed: () {
              AppScope.read(context).goTo(0);
              Navigator.of(context).popUntil((r) => r.isFirst);
            },
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        radius: 16,
        onTap: onTap,
        child: Column(children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ]),
      );
}
