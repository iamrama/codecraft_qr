import 'dart:convert';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';

/// Screen 8 – Export: format, resolution, background, margin, share, save.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key, required this.result});
  final QRResult result;

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  QRExportFormat _format = QRExportFormat.png;
  int _size = 1024;
  bool _transparent = false;
  double _marginPct = 0;
  bool _printReady = false;
  double _printMm = 50;
  bool _busy = false;
  String? _info;

  QRExportConfig get _config => QRExportConfig(
        format: _format,
        size: _size,
        margin: _marginPct / 100 * _size,
        transparentBackground: _transparent,
        printReady: _printReady,
        printSizeMm: _printMm,
        fileName: 'qr_code',
      );

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
    } on QRException catch (e) {
      if (mounted) toast(context, e.message);
    } catch (_) {
      if (mounted) toast(context, 'Export failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _run(() async {
        final bytes = await CodeCraftQR.export(widget.result, _config);
        final path = await FilePicker.platform.saveFile(
          dialogTitle: 'Save export',
          fileName: 'qr_code.${_format.extension}',
          bytes: bytes,
          type: FileType.custom,
          allowedExtensions: [_format.extension],
        );
        if (!mounted) return;
        setState(() => _info = '${_kb(bytes.length)} · ${_config.pixelSize}px');
        if (path != null) toast(context, 'Saved ${_format.extension.toUpperCase()}');
      });

  Future<void> _share() => _run(() async {
        final box = context.findRenderObject() as RenderBox?;
        await widget.result.share(
          config: _config,
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        );
      });

  Future<void> _preview() => _run(() async {
        final bytes = await CodeCraftQR.export(widget.result, _config);
        if (!mounted) return;
        var text = '${_format.extension.toUpperCase()} · ${_kb(bytes.length)} · ${_config.pixelSize}px';
        if (_format == QRExportFormat.svg) {
          final head = utf8.decode(bytes.take(60).toList(), allowMalformed: true);
          text += '\n${head.replaceAll('\n', ' ')}…';
        }
        setState(() => _info = text);
      });

  String _kb(int b) => b > 1048576 ? '${(b / 1048576).toStringAsFixed(1)} MB' : '${(b / 1024).toStringAsFixed(0)} KB';

  @override
  Widget build(BuildContext context) {
    final previewStyle = _transparent ? widget.result.style.copyWith(transparentBackground: true) : widget.result.style;
    return AppPage(
      title: 'Export',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _transparent ? null : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
                border: _transparent ? Border.all(color: context.cSecondary.op(0.4)) : null,
              ),
              child: QRPlate(
                result: QRResult(
                  data: widget.result.data,
                  matrix: widget.result.matrix,
                  style: previewStyle,
                  type: widget.result.type,
                  title: widget.result.title,
                ),
                size: 200,
                glow: false,
              ),
            ),
          ),
          const SectionTitle('Format'),
          SegmentedButton<QRExportFormat>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: QRExportFormat.png, label: Text('PNG')),
              ButtonSegment(value: QRExportFormat.svg, label: Text('SVG')),
              ButtonSegment(value: QRExportFormat.pdf, label: Text('PDF')),
            ],
            selected: {_format},
            onSelectionChanged: (s) => setState(() => _format = s.first),
          ),
          const SectionTitle('Image resolution'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in const [512, 1024, 2048, 4096])
              ChoiceChip(
                label: Text('$s px'),
                selected: _size == s && !_printReady,
                onSelected: _printReady ? null : (_) => setState(() => _size = s),
              ),
          ]),
          const SectionTitle('Background'),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Solid')),
              ButtonSegment(value: true, label: Text('Transparent')),
            ],
            selected: {_transparent},
            onSelectionChanged: (s) => setState(() => _transparent = s.first),
          ),
          SectionTitle('Margin  ${_marginPct.round()}%'),
          Slider(min: 0, max: 15, divisions: 15, value: _marginPct, onChanged: (v) => setState(() => _marginPct = v)),
          GlassCard(
            radius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Print-ready'),
                subtitle: Text(_printReady ? '${_printMm.round()} mm at 300 dpi → ${_config.pixelSize}px' : 'Size from physical dimensions'),
                value: _printReady,
                onChanged: (v) => setState(() => _printReady = v),
              ),
              if (_printReady)
                Slider(min: 20, max: 200, divisions: 18, label: '${_printMm.round()} mm', value: _printMm, onChanged: (v) => setState(() => _printMm = v)),
            ]),
          ),
          if (_info != null)
            Padding(padding: const EdgeInsets.only(top: 12), child: Text(_info!, style: context.tt.bodySmall)),
          const SizedBox(height: 18),
          Row(children: [
            Expanded(child: OutlineAction(label: 'Preview size', icon: Icons.info_outline_rounded, onPressed: _busy ? null : _preview)),
            const SizedBox(width: 12),
            Expanded(child: OutlineAction(label: 'Save', icon: Icons.download_rounded, onPressed: _busy ? null : _save)),
          ]),
          const SizedBox(height: 12),
          GradientButton(label: 'Share', icon: Icons.share_rounded, loading: _busy, onPressed: _share),
        ],
      ),
    );
  }
}
