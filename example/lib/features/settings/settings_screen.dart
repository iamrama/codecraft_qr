import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_state.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../batch/batch_screen.dart';

/// Screen 10 – Settings.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
        children: [
          Center(child: Text('Settings', style: context.tt.titleLarge)),
          const SizedBox(height: 16),
          _Tile(
            icon: Icons.qr_code_2_rounded,
            title: 'Default QR Style',
            subtitle: '${app.presetName} · ${app.errorCorrection.name}',
            onTap: () => _pickPreset(context, app),
          ),
          _Tile(
            icon: Icons.shield_outlined,
            title: 'Error Correction',
            subtitle: '${app.errorCorrection.name[0].toUpperCase()}${app.errorCorrection.name.substring(1)} (${app.errorCorrection.letter})',
            onTap: () => _pickEc(context, app),
          ),
          _Tile(
            icon: Icons.center_focus_strong_outlined,
            title: 'Scanner Settings',
            subtitle: 'Scan mode, scan area, duplicates, haptics',
            onTap: () => _scannerSheet(context),
          ),
          _Tile(
            icon: Icons.storage_rounded,
            title: 'History & Storage',
            subtitle: app.historyEnabled ? 'Saved locally on this device' : 'History is off',
            onTap: () => _historySheet(context),
          ),
          _Tile(
            icon: Icons.layers_rounded,
            title: 'Batch Generator',
            subtitle: 'Create many QR codes from CSV or JSON',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BatchScreen())),
          ),
          _Tile(
            icon: Icons.brightness_6_rounded,
            title: 'Theme',
            subtitle: switch (app.themeMode) {
              ThemeMode.system => 'System',
              ThemeMode.light => 'Light',
              ThemeMode.dark => 'Dark',
            },
            onTap: () => _themeSheet(context, app),
          ),
          _Tile(
            icon: Icons.lock_outline_rounded,
            title: 'Privacy',
            subtitle: 'No servers, analytics or tracking',
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Privacy'),
                content: const Text(
                  'CodeCraft QR works fully offline.\n\n'
                  '• No backend, analytics or telemetry\n'
                  '• QR content and scan history never leave this device\n'
                  '• Links are never opened without your confirmation\n'
                  '• History is stored in a local SQLite database and can be turned off or cleared at any time',
                ),
                actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
              ),
            ),
          ),
          _Tile(
            icon: Icons.info_outline_rounded,
            title: 'About CodeCraft QR',
            subtitle: 'v0.1.0 · Apache-2.0',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'CodeCraft QR Studio',
              applicationVersion: '0.1.0',
              applicationLegalese: 'Apache License 2.0',
              children: [
                const SizedBox(height: 12),
                const Text('Create. Scan. Customize. Manage.'),
                TextButton(
                  onPressed: () => launchUrl(Uri.parse('https://iamrama.co.in/'), mode: LaunchMode.externalApplication),
                  child: const Text('https://iamrama.co.in/'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickPreset(BuildContext context, AppState app) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
            Text('Default QR style', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 14),
            Wrap(spacing: 14, runSpacing: 14, children: [
              for (final e in QRStyle.presets.entries)
                GestureDetector(
                  onTap: () {
                    app.setPreset(e.key);
                    Navigator.pop(ctx);
                  },
                  child: SizedBox(
                    width: 84,
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: app.presetName == e.key ? AppColors.accent : Colors.transparent, width: 2),
                        ),
                        child: QRView.result(CodeCraftQR.generateSync('CodeCraft', style: e.value), size: 72),
                      ),
                      const SizedBox(height: 4),
                      Text(e.key, style: const TextStyle(fontSize: 12)),
                    ]),
                  ),
                ),
            ]),
          ]),
        ),
      );

  void _pickEc(BuildContext context, AppState app) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final ec in QRErrorCorrection.values)
              ListTile(
                title: Text('${ec.letter} – ${ec.name[0].toUpperCase()}${ec.name.substring(1)}'),
                subtitle: Text('Recovers about ${(ec.recoverableFraction * 100).round()}% of damage'),
                trailing: app.errorCorrection == ec ? const Icon(Icons.check_rounded, color: AppColors.accent) : null,
                onTap: () {
                  app.setErrorCorrection(ec);
                  Navigator.pop(ctx);
                },
              ),
          ]),
        ),
      );

  void _themeSheet(BuildContext context, AppState app) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (m, label) in const [(ThemeMode.system, 'System'), (ThemeMode.light, 'Light'), (ThemeMode.dark, 'Dark')])
              ListTile(
                title: Text(label),
                trailing: app.themeMode == m ? const Icon(Icons.check_rounded, color: AppColors.accent) : null,
                onTap: () {
                  app.setTheme(m);
                  Navigator.pop(ctx);
                },
              ),
          ]),
        ),
      );

  void _scannerSheet(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => ListenableBuilder(
          listenable: AppScope.read(context),
          builder: (ctx, _) {
            final app = AppScope.read(context);
            return SafeArea(
              child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(20), children: [
                Text('Scanner settings', style: Theme.of(ctx).textTheme.titleLarge),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Continuous (multi) scan'),
                  subtitle: const Text('Keep scanning and collect results'),
                  value: app.continuousScan,
                  onChanged: app.setContinuous,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Only scan inside the frame'),
                  value: app.restrictToArea,
                  onChanged: app.setRestrict,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haptic feedback'),
                  value: app.haptics,
                  onChanged: app.setHaptics,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Save scans to history'),
                  value: app.autoSaveScans,
                  onChanged: app.setAutoSaveScans,
                ),
                const SizedBox(height: 6),
                Text('Ignore repeated codes for ${app.duplicateSeconds}s'),
                Slider(
                  min: 1,
                  max: 10,
                  divisions: 9,
                  value: app.duplicateSeconds.toDouble(),
                  onChanged: (v) => app.setDuplicateSeconds(v.round()),
                ),
              ]),
            );
          },
        ),
      );

  void _historySheet(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => ListenableBuilder(
          listenable: AppScope.read(context),
          builder: (ctx, _) {
            final app = AppScope.read(context);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('History & storage', style: Theme.of(ctx).textTheme.titleLarge),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Keep history'),
                    subtitle: const Text('Stored only on this device (SQLite)'),
                    value: app.historyEnabled,
                    onChanged: app.setHistoryEnabled,
                  ),
                  const SizedBox(height: 6),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.delete_sweep_rounded),
                    label: const Text('Clear all history'),
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: ctx,
                        builder: (d) => AlertDialog(
                          title: const Text('Clear all history?'),
                          content: const Text('Every generated and scanned QR entry will be deleted from this device.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
                              onPressed: () => Navigator.pop(d, true),
                              child: const Text('Clear'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await CodeCraftQR.clearHistory();
                        if (ctx.mounted) toast(ctx, 'History cleared');
                      }
                    },
                  ),
                ]),
              ),
            );
          },
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          radius: 18,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: onTap,
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: AppColors.primary.op(0.16), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppColors.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: context.tt.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: context.tt.bodySmall),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: context.cSecondary),
          ]),
        ),
      );
}
