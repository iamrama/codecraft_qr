import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/create_flow.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';
import '../designer/designer_screen.dart';

/// Screen 2 – quick generator for text / URL with live preview and validation.
class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  final _text = TextEditingController();
  bool _asUrl = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Returns the content or an error message.
  (QRContent?, String?) _content() {
    if (_text.text.trim().isEmpty) return (null, null);
    try {
      return (_asUrl ? QRContent.url(_text.text) : QRContent.text(_text.text), null);
    } on QRException catch (e) {
      return (null, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final (content, error) = _content();
    QRResult? result;
    String? encodeError;
    if (content != null) {
      try {
        result = CodeCraftQR.generateSync(content, style: state.defaultStyle);
      } on QRException catch (e) {
        encodeError = e.message;
      }
    }
    final parsed = content == null ? null : QRParser.parse(content.payload);
    return AppPage(
      title: 'QR Generator',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text('Content type', style: TextStyle(fontSize: 13, color: context.cSecondary)),
          const SizedBox(height: 8),
          Row(children: [
            ChoiceChip(
              label: const Text('Text'),
              selected: !_asUrl,
              onSelected: (_) => setState(() => _asUrl = false),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('URL'),
              selected: _asUrl,
              onSelected: (_) => setState(() => _asUrl = true),
            ),
          ]),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            maxLines: 5,
            minLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: _asUrl ? 'https://iamrama.co.in/' : 'Type or paste any text…'),
          ),
          const SizedBox(height: 18),
          Center(
            child: result == null
                ? GlassCard(
                    padding: const EdgeInsets.all(40),
                    child: Icon(Icons.qr_code_2_rounded, size: 120, color: context.cSecondary.op(0.4)),
                  )
                : QRPlate(result: result, size: 240),
          ),
          const SizedBox(height: 16),
          if (error != null || encodeError != null)
            StatusChip(label: error ?? encodeError!, color: AppColors.error, icon: Icons.error_outline_rounded)
          else if (result != null && parsed != null)
            Wrap(spacing: 8, runSpacing: 8, children: [
              StatusChip(label: 'Valid payload', color: AppColors.success, icon: Icons.check_circle_rounded),
              StatusChip(label: 'Version ${result.version} · ${result.matrix.errorCorrection.letter}', color: AppColors.accent),
              for (final w in parsed.warnings.take(2))
                StatusChip(label: w, color: AppColors.warning, icon: Icons.warning_amber_rounded),
            ]),
          const SizedBox(height: 22),
          GradientButton(
            label: 'Generate',
            icon: Icons.qr_code_2_rounded,
            onPressed: content == null || result == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => DesignerScreen(flow: CreateFlow.fromContent(content, state.defaultStyle)),
                    )),
          ),
        ],
      ),
    );
  }
}
