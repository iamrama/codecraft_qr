import 'dart:convert';
import 'dart:io';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';

/// Screen 9 – Batch Generator (manual entry, CSV import, JSON import).
class BatchScreen extends StatefulWidget {
  const BatchScreen({super.key});

  @override
  State<BatchScreen> createState() => _BatchScreenState();
}

class _BatchScreenState extends State<BatchScreen> {
  bool _manual = false;
  final _lines = TextEditingController();
  final _baseUrl = TextEditingController(text: 'https://example.com/p/{id}');
  final _fileTemplate = TextEditingController(text: 'qr_{index}_{name}');
  String _template = 'Payload column';
  String? _fileName;
  String? _fileText;
  bool _isJson = false;
  QRBatchImport _import = const QRBatchImport([], []);
  String _preset = 'Classic';

  QRBatchJob? _job;
  QRBatchProgress? _progress;
  QRBatchResult? _result;
  bool _running = false;

  @override
  void dispose() {
    _lines.dispose();
    _baseUrl.dispose();
    _fileTemplate.dispose();
    super.dispose();
  }

  void _reparse() {
    if (_manual) {
      _import = QRBatchImport.fromLines(_lines.text);
    } else if (_fileText != null) {
      _import = _isJson
          ? QRBatchImport.fromJson(_fileText!)
          : QRBatchImport.fromCsv(
              _fileText!,
              payloadTemplate: _template == 'Payload column' ? null : _baseUrl.text,
            );
    } else {
      _import = const QRBatchImport([], []);
    }
    setState(() {});
  }

  Future<void> _pick() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'json', 'txt'],
      withData: true,
    );
    final f = r?.files.single;
    if (f == null) return;
    final bytes = f.bytes ?? (f.path == null ? null : await File(f.path!).readAsBytes());
    if (bytes == null) return;
    if (bytes.length > 20 * 1024 * 1024) {
      if (mounted) toast(context, 'File is larger than 20 MB.');
      return;
    }
    _fileName = f.name;
    _isJson = f.name.toLowerCase().endsWith('.json');
    _fileText = utf8.decode(bytes, allowMalformed: true);
    _reparse();
  }

  QRStyle get _style {
    final base = QRStyle.presets[_preset] ?? QRStyle.classic;
    return base.copyWith(errorCorrection: AppScope.read(context).errorCorrection);
  }

  Future<void> _start() async {
    final dir = await getTemporaryDirectory();
    final zip = p.join(dir.path, 'codecraft_batch_${DateTime.now().millisecondsSinceEpoch}.zip');
    final job = CodeCraftQR.batch(
      _import.items,
      zipPath: zip,
      importErrors: _import.errors,
      config: QRBatchConfig(
        style: _style,
        export: const QRExportConfig(size: 768),
        fileNameTemplate: _fileTemplate.text.trim().isEmpty ? 'qr_{index}' : _fileTemplate.text.trim(),
      ),
    );
    setState(() {
      _job = job;
      _running = true;
      _result = null;
      _progress = QRBatchProgress(completed: 0, failed: 0, total: _import.items.length);
    });
    job.progress.listen((pr) {
      if (mounted) setState(() => _progress = pr);
    });
    try {
      final res = await job.result;
      if (mounted) setState(() => _result = res);
    } on QRException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _shareZip() async {
    final path = _result?.zipPath;
    if (path == null) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      files: [XFile(path, mimeType: 'application/zip')],
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }

  Future<void> _saveZip() async {
    final path = _result?.zipPath;
    if (path == null) return;
    final bytes = await File(path).readAsBytes();
    final saved = await FilePicker.platform.saveFile(
      dialogTitle: 'Save ZIP',
      fileName: 'qr_codes.zip',
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: const ['zip'],
    );
    if (mounted && saved != null) toast(context, 'Saved ZIP');
  }

  @override
  Widget build(BuildContext context) {
    final n = _import.items.length;
    return AppPage(
      title: 'Batch Generator',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: context.cSurface.op(0.8), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              for (final (manual, label) in const [(true, 'Manual Entry'), (false, 'Import (CSV/JSON)')])
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _manual = manual;
                      _reparse();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: _manual == manual ? const LinearGradient(colors: AppColors.blueGradient) : null,
                      ),
                      child: Center(
                        child: Text(label,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: _manual == manual ? Colors.white : context.cSecondary)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
          if (_manual)
            TextField(
              controller: _lines,
              minLines: 6,
              maxLines: 10,
              onChanged: (_) => _reparse(),
              decoration: const InputDecoration(
                hintText: 'One payload per line.\nOptional name: name|https://example.com',
              ),
            )
          else ...[
            GlassCard(
              radius: 18,
              onTap: _running ? null : _pick,
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: AppColors.success.op(0.18), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.table_chart_rounded, color: AppColors.success),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_fileName ?? 'Choose a CSV or JSON file', style: context.tt.titleMedium),
                    Text(
                      _fileName == null ? 'Columns: payload (+ optional name)' : '$n valid · ${_import.errors.length} invalid',
                      style: context.tt.bodySmall,
                    ),
                  ]),
                ),
                const Icon(Icons.upload_file_rounded),
              ]),
            ),
            if (!_isJson) ...[
              const SectionTitle('Template'),
              DropdownButtonFormField<String>(
                initialValue: _template,
                dropdownColor: context.cSurface,
                items: const [
                  DropdownMenuItem(value: 'Payload column', child: Text('Use payload column as-is')),
                  DropdownMenuItem(value: 'Product QR', child: Text('Product QR (URL + ID)')),
                ],
                onChanged: (v) {
                  _template = v ?? _template;
                  _reparse();
                },
              ),
              if (_template == 'Product QR')
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _baseUrl,
                    onChanged: (_) => _reparse(),
                    decoration: const InputDecoration(
                      labelText: 'URL template (use CSV column names)',
                      hintText: 'https://shop.example/p/{id}',
                    ),
                  ),
                ),
            ],
          ],
          if (n > 0 || _import.errors.isNotEmpty) ...[
            const SectionTitle('Input preview'),
            GlassCard(
              radius: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final it in _import.items.take(5))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(
                      '${it.name == null ? '' : '${it.name}  →  '}${it.payload}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                if (n > 5) Text('… and ${n - 5} more', style: context.tt.bodySmall),
                for (final e in _import.errors.take(3))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(e.message, style: const TextStyle(fontSize: 12.5, color: AppColors.error)),
                  ),
              ]),
            ),
          ],
          const SectionTitle('File name template'),
          TextField(
            controller: _fileTemplate,
            decoration: const InputDecoration(helperText: 'Placeholders: {index}  {name}  {payload}'),
          ),
          const SectionTitle('Design preset'),
          Row(children: [
            for (final name in const ['Classic', 'Modern', 'Colorful', 'Premium'])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => setState(() => _preset = name),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _preset == name ? AppColors.accent : Colors.transparent, width: 2),
                        ),
                        child: QRView.result(
                          CodeCraftQR.generateSync('CodeCraft', style: QRStyle.presets[name]!),
                          size: 66,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(name, style: TextStyle(fontSize: 11.5, color: _preset == name ? context.cText : context.cSecondary)),
                    ]),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 20),
          if (_running || _progress != null) _ProgressCard(progress: _progress, running: _running, onCancel: () => _job?.cancel()),
          if (_result != null) ...[
            const SizedBox(height: 12),
            _ResultCard(result: _result!, onShare: _shareZip, onSave: _saveZip),
          ],
          const SizedBox(height: 16),
          GradientButton(
            label: n == 0 ? 'Generate QR Codes' : 'Generate $n QR Codes',
            icon: Icons.layers_rounded,
            colors: AppColors.purpleGradient,
            loading: _running,
            onPressed: n == 0 ? null : _start,
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.progress, required this.running, required this.onCancel});
  final QRBatchProgress? progress;
  final bool running;
  final VoidCallback onCancel;
  @override
  Widget build(BuildContext context) {
    final pr = progress;
    if (pr == null) return const SizedBox.shrink();
    return GlassCard(
      radius: 18,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(running ? 'Generating…' : 'Finished', style: context.tt.titleMedium)),
          Text('${pr.processed} / ${pr.total}', style: context.tt.bodySmall),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: pr.fraction, minHeight: 8, color: AppColors.accent),
        ),
        const SizedBox(height: 8),
        Text('${pr.completed} created · ${pr.failed} failed', style: context.tt.bodySmall),
        if (running) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onCancel, child: const Text('Cancel'))),
      ]),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onShare, required this.onSave});
  final QRBatchResult result;
  final VoidCallback onShare;
  final VoidCallback onSave;
  @override
  Widget build(BuildContext context) => GlassCard(
        radius: 18,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(result.cancelled ? Icons.cancel_outlined : Icons.check_circle_rounded,
                color: result.cancelled ? AppColors.warning : AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                result.cancelled
                    ? 'Cancelled – ${result.generated} QR codes in ZIP'
                    : '${result.generated} of ${result.total} QR codes created',
                style: context.tt.titleMedium,
              ),
            ),
          ]),
          if (result.hasErrors) ...[
            const SizedBox(height: 8),
            Text('${result.errors.length} entries had problems (listed in errors.csv inside the ZIP):', style: context.tt.bodySmall),
            for (final e in result.errors.take(4))
              Text('• Row ${e.index + 1}: ${e.message}', style: const TextStyle(fontSize: 12.5, color: AppColors.warning)),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlineAction(label: 'Save ZIP', icon: Icons.download_rounded, onPressed: onSave)),
            const SizedBox(width: 10),
            Expanded(child: OutlineAction(label: 'Share ZIP', icon: Icons.share_rounded, onPressed: onShare)),
          ]),
        ]),
      );
}
