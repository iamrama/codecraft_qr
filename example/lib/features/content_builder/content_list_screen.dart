import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../generator/generator_screen.dart';
import 'content_form_screen.dart';
import 'content_types.dart';

/// Screen 3 – Content Builder: step 1 "Choose QR Content".
class ContentListScreen extends StatelessWidget {
  const ContentListScreen({super.key, this.showBack = false});
  final bool showBack;

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Create QR',
        showBack: showBack,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
          children: [
            const StepIndicator(current: 0),
            const SizedBox(height: 8),
            Text('Choose QR Content', style: context.tt.titleLarge),
            const SizedBox(height: 14),
            for (final info in kContentTypes)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  radius: 18,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => info.type == QRContentType.text
                        ? const GeneratorScreen()
                        : ContentFormScreen(info: info),
                  )),
                  child: Row(children: [
                    TypeIcon(info.type, size: 46),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(info.title, style: context.tt.titleMedium),
                        const SizedBox(height: 2),
                        Text(info.subtitle, style: context.tt.bodySmall),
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
