import 'dart:async';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../scan_result/scan_result_screen.dart';

/// Screen 5 (scanner) – camera preview, overlay, flash, camera switch, zoom,
/// gallery scan, multi-scan, pause/resume. Uses the real SDK scanner.
class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  late QRScannerController _controller;
  StreamSubscription<QRScanResult>? _sub;
  late bool _multi;
  final List<QRScanResult> _collected = [];
  bool _busy = false;

  AppState get _app => AppScope.read(context);

  @override
  void initState() {
    super.initState();
    _multi = AppScope.read(context).continuousScan;
    _create();
  }

  void _create() {
    final config = _app.scanConfig.copyWith(mode: _multi ? QRScanMode.continuous : QRScanMode.single);
    _controller = CodeCraftQR.createScanner(config: config);
    _sub = _controller.results.listen(_onResult);
  }

  Future<void> _disposeController() async {
    await _sub?.cancel();
    await _controller.dispose();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  Future<void> _onResult(QRScanResult r) async {
    if (_app.haptics) HapticFeedback.mediumImpact();
    if (_app.autoSaveScans) await CodeCraftQR.history.addScanned(r);
    if (!mounted) return;
    if (_multi) {
      setState(() => _collected.add(r));
      return;
    }
    await _open(r);
    if (mounted) _controller.resume();
  }

  Future<void> _open(QRScanResult r) => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ScanResultScreen(result: r, alreadySaved: _app.autoSaveScans && _app.historyEnabled)),
      );

  Future<void> _toggleMulti() async {
    final next = !_multi;
    await _disposeController();
    if (!mounted) return;
    setState(() {
      _multi = next;
      _collected.clear();
      _create();
    });
  }

  Future<void> _gallery() async {
    if (_busy) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final found = await CodeCraftQR.scanImage(QRImageSource.path(picked.path), saveToHistory: _app.autoSaveScans);
      if (!mounted) return;
      if (found.isEmpty) {
        toast(context, 'No QR code found in that image.');
      } else if (found.length == 1) {
        await _open(found.first);
      } else {
        await _showList(found, title: '${found.length} codes found');
      }
    } on QRException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showList(List<QRScanResult> list, {required String title}) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
              Text(title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 12),
              for (final r in list)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: TypeIcon(r.parsed.type, size: 40),
                  title: Text(r.parsed.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(r.parsed.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _open(r);
                  },
                ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      QRScannerView(key: ObjectKey(_controller), controller: _controller),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ValueListenableBuilder<QRScannerValue>(
            valueListenable: _controller.value,
            builder: (context, v, _) => Row(children: [
              _RoundButton(
                icon: v.torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                active: v.torchOn,
                onTap: _controller.toggleFlash,
              ),
              const Expanded(
                child: Center(
                  child: Text('Scan QR',
                      style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),
              _RoundButton(icon: Icons.cameraswitch_rounded, onTap: _controller.switchCamera),
            ]),
          ),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 84),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ValueListenableBuilder<QRScannerValue>(
              valueListenable: _controller.value,
              builder: (context, v, _) => Row(children: [
                const Icon(Icons.zoom_out_rounded, color: Colors.white70, size: 20),
                Expanded(child: Slider(value: v.zoom.clamp(0.0, 1.0), onChanged: _controller.setZoom)),
                const Icon(Icons.zoom_in_rounded, color: Colors.white70, size: 20),
              ]),
            ),
            Text(
              _multi ? 'Multi scan · ${_collected.length} collected' : 'Scan a QR code',
              style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _BarButton(icon: Icons.photo_library_rounded, label: _busy ? 'Reading…' : 'Gallery', onTap: _gallery)),
              const SizedBox(width: 10),
              Expanded(
                child: _BarButton(
                  icon: Icons.filter_none_rounded,
                  label: 'Multi Scan',
                  active: _multi,
                  onTap: _toggleMulti,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ValueListenableBuilder<QRScannerValue>(
                  valueListenable: _controller.value,
                  builder: (context, v, _) => _BarButton(
                    icon: v.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    label: v.paused ? 'Resume' : 'Pause',
                    onTap: v.paused ? _controller.resume : _controller.pause,
                  ),
                ),
              ),
            ]),
            if (_multi && _collected.isNotEmpty) ...[
              const SizedBox(height: 10),
              GlassCard(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => _showList(_collected, title: '${_collected.length} scanned'),
                child: Row(children: [
                  const Icon(Icons.list_alt_rounded, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text('View ${_collected.length} result(s)')),
                  TextButton(onPressed: () => setState(_collected.clear), child: const Text('Clear')),
                ]),
              ),
            ],
          ]),
        ),
      ),
    ]);
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.accent : Colors.black.op(0.45),
            border: Border.all(color: Colors.white.op(0.25)),
          ),
          child: Icon(icon, color: active ? AppColors.bg : Colors.white),
        ),
      );
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, required this.label, required this.onTap, this.active = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: active ? AppColors.primary.op(0.85) : Colors.black.op(0.5),
            border: Border.all(color: active ? AppColors.accent : Colors.white.op(0.25)),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
      );
}
