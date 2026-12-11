import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/create_flow.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';
import '../generator/generated_screen.dart';
import 'sample_logo.dart';

const _fgColors = [
  Color(0xFF000000),
  Color(0xFF0B1F4B),
  Color(0xFF1565C0),
  Color(0xFF3488FF),
  Color(0xFF5B3BE0),
  Color(0xFF0E7C7B),
  Color(0xFF1B7F4B),
  Color(0xFFB3261E),
];
const _bgColors = [
  Color(0xFFFFFFFF),
  Color(0xFFF8FAFC),
  Color(0xFFFFF8E7),
  Color(0xFFE8F1FF),
  Color(0xFFE6F7EE),
  Color(0xFFFFEFEF),
];
const _gradients = <String, QRGradient?>{
  'None': null,
  'Ocean': QRGradient.linear(colors: [Color(0xFF0B3D91), Color(0xFF3488FF)]),
  'Violet': QRGradient.linear(colors: [Color(0xFF3488FF), Color(0xFF7B3FF2)]),
  'Sunset': QRGradient.linear(colors: [Color(0xFFB3261E), Color(0xFFFF7A18)]),
  'Aurora': QRGradient.linear(colors: [Color(0xFF0E7C7B), Color(0xFF3488FF), Color(0xFF5B3BE0)], angleDegrees: 30),
  'Radial': QRGradient.radial(colors: [Color(0xFF3488FF), Color(0xFF0B1F4B)]),
};

enum _Tab { style, colors, logo, frame }

/// Screen 4 – QR Designer with live preview.
class DesignerScreen extends StatefulWidget {
  const DesignerScreen({super.key, required this.flow});
  final CreateFlow flow;

  @override
  State<DesignerScreen> createState() => _DesignerScreenState();
}

class _DesignerScreenState extends State<DesignerScreen> {
  _Tab _tab = _Tab.style;
  QRValidationResult? _full;
  bool _testing = false;
  final _caption = TextEditingController();

  CreateFlow get flow => widget.flow;
  QRStyle get style => flow.style;

  @override
  void initState() {
    super.initState();
    _caption.text = style.frame.caption ?? '';
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _set(QRStyle s) {
    setState(() {
      flow.style = s;
      _full = null;
    });
  }

  Future<void> _pickLogo() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024);
      if (x == null) return;
      final logo = await QRLogo.fromBytes(await x.readAsBytes(), sizeFraction: style.logo?.sizeFraction ?? 0.2);
      if (!mounted) return;
      _set(style.copyWith(logo: logo, errorCorrection: _atLeast(QRErrorCorrection.quartile)));
    } catch (_) {
      if (mounted) toast(context, 'Could not load that image.');
    }
  }

  QRErrorCorrection _atLeast(QRErrorCorrection min) =>
      style.errorCorrection.index >= min.index ? style.errorCorrection : min;

  Future<void> _runFullTest(QRResult result) async {
    setState(() => _testing = true);
    final v = await result.validate(options: const QRValidationOptions(outputSize: 1024));
    if (!mounted) return;
    setState(() {
      _full = v;
      _testing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    late final QRResult result;
    try {
      result = flow.build();
    } on QRException catch (e) {
      return AppPage(title: 'Design QR', child: Center(child: Text(e.message)));
    }
    final quick = result.validateQuick();
    final width = MediaQuery.of(context).size.width;
    final plate = (width - 100).clamp(180.0, 280.0);
    return AppPage(
      title: 'Design QR',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const StepIndicator(current: 1),
          const SizedBox(height: 10),
          Center(
            child: Stack(children: [
              QRPlate(result: result, size: plate),
              Positioned(
                right: 8,
                bottom: 8,
                child: GestureDetector(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: QRPlate(result: result, size: (width - 48).clamp(200.0, 420.0)),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: AppColors.bg.op(0.75), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.open_in_full_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          Row(children: [
            for (final t in _Tab.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _TabTile(
                    icon: switch (t) {
                      _Tab.style => Icons.grid_view_rounded,
                      _Tab.colors => Icons.palette_rounded,
                      _Tab.logo => Icons.image_rounded,
                      _Tab.frame => Icons.crop_free_rounded,
                    },
                    label: switch (t) {
                      _Tab.style => 'Style',
                      _Tab.colors => 'Colors',
                      _Tab.logo => 'Logo',
                      _Tab.frame => 'Frame',
                    },
                    selected: t == _tab,
                    onTap: () => setState(() => _tab = t),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          GlassCard(
            radius: 22,
            child: AnimatedSize(
              duration: const Duration(milliseconds: 220),
              alignment: Alignment.topCenter,
              child: switch (_tab) {
                _Tab.style => _stylePanel(),
                _Tab.colors => _colorsPanel(),
                _Tab.logo => _logoPanel(),
                _Tab.frame => _framePanel(),
              },
            ),
          ),
          const SizedBox(height: 14),
          _ValidationCard(
            quick: quick,
            full: _full,
            testing: _testing,
            onTest: () => _runFullTest(result),
          ),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: OutlineAction(
                label: 'Reset',
                icon: Icons.restart_alt_rounded,
                onPressed: () {
                  _caption.clear();
                  _set(AppScope.read(context).defaultStyle);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: GradientButton(
                label: 'Generate',
                trailing: Icons.chevron_right_rounded,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => GeneratedScreen(flow: flow)),
                ),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  // ---- panels -------------------------------------------------------------

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 10),
        child: Text(t, style: context.tt.titleMedium),
      );

  Widget _stylePanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Module Style'),
        Row(children: [
          for (final (shape, label, icon) in const [
            (QRShape.square, 'Square', Icons.crop_square_rounded),
            (QRShape.rounded, 'Rounded', Icons.rounded_corner_rounded),
            (QRShape.dots, 'Dots', Icons.grain_rounded),
            (QRShape.circular, 'Circle', Icons.circle_outlined),
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _OptionTile(
                  icon: icon,
                  label: label,
                  selected: style.shape == shape,
                  onTap: () => _set(style.copyWith(shape: shape)),
                ),
              ),
            ),
        ]),
        _label('Finder Eyes'),
        Row(children: [
          for (final (shape, label, icon) in const [
            (QREyeShape.square, 'Square', Icons.crop_square_rounded),
            (QREyeShape.rounded, 'Rounded', Icons.rounded_corner_rounded),
            (QREyeShape.circle, 'Circle', Icons.radio_button_unchecked_rounded),
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _OptionTile(
                  icon: icon,
                  label: label,
                  selected: style.eyeShape == shape,
                  onTap: () => _set(style.copyWith(eyeShape: shape)),
                ),
              ),
            ),
        ]),
        _label('Presets'),
        SizedBox(
          height: 36,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final e in QRStyle.presets.entries)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ActionChip(
                  label: Text(e.key),
                  onPressed: () => _set(e.value.copyWith(
                    errorCorrection: style.errorCorrection.index > e.value.errorCorrection.index
                        ? style.errorCorrection
                        : e.value.errorCorrection,
                    logo: style.logo,
                    frame: style.frame,
                  )),
                ),
              ),
          ]),
        ),
        _label('Error correction'),
        Row(children: [
          for (final ec in QRErrorCorrection.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _OptionTile(
                  label: '${ec.letter} · ${(ec.recoverableFraction * 100).round()}%',
                  selected: style.errorCorrection == ec,
                  onTap: () => _set(style.copyWith(errorCorrection: ec)),
                ),
              ),
            ),
        ]),
      ]);

  Widget _colorsPanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Foreground'),
        _Swatches(
          colors: _fgColors,
          selected: style.foregroundColor,
          onPick: (c) => _set(style.copyWith(foregroundColor: c, clearGradient: true)),
        ),
        _label('Gradient'),
        SizedBox(
          height: 52,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final e in _gradients.entries)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: _GradientChip(
                  name: e.key,
                  gradient: e.value,
                  selected: style.gradient == e.value,
                  onTap: () => e.value == null
                      ? _set(style.copyWith(clearGradient: true))
                      : _set(style.copyWith(gradient: e.value)),
                ),
              ),
          ]),
        ),
        _label('Eye color'),
        _Swatches(
          colors: _fgColors,
          selected: style.eyeColor,
          allowNone: true,
          onPick: (c) => c == null
              ? _set(style.copyWith(clearEyeColor: true, clearEyeInnerColor: true))
              : _set(style.copyWith(eyeColor: c, eyeInnerColor: c)),
        ),
        _label('Background'),
        _Swatches(
          colors: _bgColors,
          selected: style.backgroundColor,
          onPick: (c) => _set(style.copyWith(backgroundColor: c, transparentBackground: false)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Transparent background'),
          subtitle: const Text('For PNG/SVG/PDF export'),
          value: style.transparentBackground,
          onChanged: (v) => _set(style.copyWith(transparentBackground: v)),
        ),
      ]);

  Widget _logoPanel() {
    final logo = style.logo;
    final rec = logo == null ? null : QRLogoSafeZone.recommendedLevel(logo.sizeFraction);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label('Center logo'),
      Row(children: [
        Expanded(child: OutlineAction(label: 'Choose image', icon: Icons.photo_library_rounded, onPressed: _pickLogo)),
        const SizedBox(width: 10),
        Expanded(
          child: OutlineAction(
            label: 'Sample logo',
            icon: Icons.auto_awesome_rounded,
            onPressed: () async {
              final l = await makeSampleLogo(sizeFraction: logo?.sizeFraction ?? 0.2);
              if (mounted) _set(style.copyWith(logo: l, errorCorrection: _atLeast(QRErrorCorrection.quartile)));
            },
          ),
        ),
      ]),
      if (logo != null) ...[
        const SizedBox(height: 14),
        Text('Size ${(logo.sizeFraction * 100).round()}%', style: context.tt.bodySmall),
        Slider(
          min: 0.1,
          max: 0.35,
          value: logo.sizeFraction.clamp(0.1, 0.35),
          onChanged: (v) => _set(style.copyWith(logo: logo.copyWith(sizeFraction: v))),
        ),
        Text('Padding ${(logo.paddingFraction * 100).round()}%', style: context.tt.bodySmall),
        Slider(
          min: 0,
          max: 0.3,
          value: logo.paddingFraction.clamp(0, 0.3),
          onChanged: (v) => _set(style.copyWith(logo: logo.copyWith(paddingFraction: v))),
        ),
        Row(children: [
          for (final (s, label) in const [
            (QRLogoShape.square, 'Square'),
            (QRLogoShape.roundedSquare, 'Rounded'),
            (QRLogoShape.circle, 'Circle'),
          ])
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _OptionTile(
                  label: label,
                  selected: logo.shape == s,
                  onTap: () => _set(style.copyWith(logo: logo.copyWith(shape: s))),
                ),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        if (rec != null && style.errorCorrection.index < rec.index)
          Row(children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Use error correction ${rec.letter} for this logo size.', style: context.tt.bodySmall)),
            TextButton(
              onPressed: () => _set(style.copyWith(errorCorrection: rec)),
              child: Text('Set ${rec.letter}'),
            ),
          ]),
        TextButton.icon(
          onPressed: () => _set(style.copyWith(clearLogo: true)),
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Remove logo'),
        ),
      ],
    ]);
  }

  Widget _framePanel() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Frame'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (f, label) in const [
            (QRFrameStyle.none, 'None'),
            (QRFrameStyle.rounded, 'Rounded'),
            (QRFrameStyle.caption, 'Caption'),
            (QRFrameStyle.scanMe, 'Scan me'),
            (QRFrameStyle.brand, 'Brand'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: style.frame.style == f,
              onSelected: (_) => _set(style.copyWith(frame: style.frame.copyWith(style: f))),
            ),
        ]),
        if (style.frame.hasLabel) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _caption,
            maxLength: 24,
            decoration: const InputDecoration(labelText: 'Caption', hintText: 'SCAN ME'),
            onChanged: (v) => _set(style.copyWith(frame: style.frame.copyWith(caption: v))),
          ),
        ],
        if (style.frame.style != QRFrameStyle.none) ...[
          _label('Frame color'),
          _Swatches(
            colors: _fgColors,
            selected: style.frame.color,
            allowNone: true,
            onPick: (c) => _set(style.copyWith(
              frame: QRFrame(
                style: style.frame.style,
                caption: style.frame.caption,
                color: c,
                textColor: style.frame.textColor,
              ),
            )),
          ),
        ],
      ]);
}

// ---- small widgets --------------------------------------------------------

class _TabTile extends StatelessWidget {
  const _TabTile({required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: selected ? AppColors.primary.op(0.18) : context.cSurface.op(0.8),
            border: Border.all(color: selected ? AppColors.accent : context.cSecondary.op(0.25), width: selected ? 1.6 : 1),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: selected ? AppColors.accent : context.cSecondary, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? context.cText : context.cSecondary)),
          ]),
        ),
      );
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({this.icon, required this.label, required this.selected, required this.onTap});
  final IconData? icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: selected ? AppColors.primary.op(0.2) : context.cBg.op(0.5),
            border: Border.all(color: selected ? AppColors.accent : context.cSecondary.op(0.25), width: selected ? 1.6 : 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 24, color: selected ? AppColors.accent : context.cText),
              const SizedBox(height: 4),
            ],
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? context.cText : context.cSecondary)),
          ]),
        ),
      );
}

class _Swatches extends StatelessWidget {
  const _Swatches({required this.colors, required this.selected, required this.onPick, this.allowNone = false});
  final List<Color> colors;
  final Color? selected;
  final ValueChanged<Color?> onPick;
  final bool allowNone;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        if (allowNone)
          GestureDetector(
            onTap: () => onPick(null),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected == null ? AppColors.accent : context.cSecondary.op(0.4), width: selected == null ? 2.5 : 1),
              ),
              child: Icon(Icons.block_rounded, size: 18, color: context.cSecondary),
            ),
          ),
        for (final c in colors)
          GestureDetector(
            onTap: () => onPick(c),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: c,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected == c ? AppColors.accent : context.cSecondary.op(0.35),
                  width: selected == c ? 2.5 : 1,
                ),
              ),
            ),
          ),
      ]);
}

class _GradientChip extends StatelessWidget {
  const _GradientChip({required this.name, required this.gradient, required this.selected, required this.onTap});
  final String name;
  final QRGradient? gradient;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: 58,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              gradient: gradient == null
                  ? null
                  : (gradient!.type == QRGradientType.radial
                      ? RadialGradient(colors: gradient!.colors)
                      : LinearGradient(colors: gradient!.colors)),
              color: gradient == null ? context.cBg : null,
              border: Border.all(color: selected ? AppColors.accent : context.cSecondary.op(0.3), width: selected ? 2 : 1),
            ),
            child: gradient == null ? Icon(Icons.block_rounded, size: 16, color: context.cSecondary) : null,
          ),
          const SizedBox(height: 3),
          Text(name, style: TextStyle(fontSize: 10.5, color: context.cSecondary)),
        ]),
      );
}

class _ValidationCard extends StatelessWidget {
  const _ValidationCard({required this.quick, required this.full, required this.testing, required this.onTest});
  final QRValidationResult quick;
  final QRValidationResult? full;
  final bool testing;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final r = full ?? quick;
    final color = switch (r.overall) {
      QRCheckStatus.passed => AppColors.success,
      QRCheckStatus.warning => AppColors.warning,
      QRCheckStatus.failed => AppColors.error,
    };
    final title = switch (r.overall) {
      QRCheckStatus.passed => full == null ? 'Looks scannable' : 'Verified readable',
      QRCheckStatus.warning => 'May reduce scan reliability',
      QRCheckStatus.failed => 'Likely not scannable',
    };
    return GlassCard(
      radius: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
            r.overall == QRCheckStatus.passed ? Icons.verified_rounded : Icons.warning_amber_rounded,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: context.tt.titleMedium?.copyWith(color: color))),
          Text('${r.passed.length}✓  ${r.warnings.length}!  ${r.failures.length}✗',
              style: context.tt.bodySmall),
        ]),
        for (final c in [...r.failures, ...r.warnings])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${c.title}: ${c.message}', style: const TextStyle(fontSize: 13)),
              if (c.suggestion != null)
                Text('→ ${c.suggestion}', style: TextStyle(fontSize: 12, color: context.cSecondary)),
            ]),
          ),
        if (full != null && full!.decoderVerified == true)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('The rendered image was decoded back correctly by an independent ZXing decoder.',
                style: TextStyle(fontSize: 12, color: AppColors.success)),
          ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: testing ? null : onTest,
            icon: testing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.fact_check_rounded, size: 18),
            label: Text(testing ? 'Testing…' : 'Run readability test'),
          ),
        ),
      ]),
    );
  }
}
