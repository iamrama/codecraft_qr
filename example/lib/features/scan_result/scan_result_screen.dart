import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../../app/widgets/gradient_button.dart';

/// Screen 6 – Scan Result. Shows parsed content, raw payload and validation.
/// Nothing is opened without an explicit confirmation.
class ScanResultScreen extends StatefulWidget {
  const ScanResultScreen({super.key, required this.result, this.alreadySaved = false});
  final QRScanResult result;
  final bool alreadySaved;

  @override
  State<ScanResultScreen> createState() => _ScanResultScreenState();
}

class _ScanResultScreenState extends State<ScanResultScreen> {
  bool _reveal = false;
  late bool _saved = widget.alreadySaved;

  ParsedQR get p => widget.result.parsed;
  Map<String, Object?> get d => p.structuredData;

  String _s(Object? v) => v == null ? '' : v.toString();

  List<(IconData, String, String, bool)> _rows() {
    final rows = <(IconData, String, String, bool)>[];
    void add(IconData i, String l, Object? v, {bool secret = false}) {
      final text = v is List ? v.join('\n') : _s(v);
      if (text.trim().isNotEmpty) rows.add((i, l, text, secret));
    }

    switch (p.type) {
      case QRContentType.wifi:
        add(Icons.wifi_rounded, 'Network Name', d['ssid']);
        add(Icons.shield_outlined, 'Security', d['security']);
        add(Icons.lock_outline_rounded, 'Password', d['password'], secret: true);
        if (d['hidden'] == true) add(Icons.visibility_off_outlined, 'Hidden', 'Yes');
      case QRContentType.url:
        add(Icons.public_rounded, 'Destination', d['destination']);
        add(Icons.link_rounded, 'Full link', d['url']);
      case QRContentType.contact:
        add(Icons.person_outline_rounded, 'Name', d['name']);
        add(Icons.call_outlined, 'Phone', d['phones']);
        add(Icons.mail_outline_rounded, 'Email', d['emails']);
        add(Icons.business_rounded, 'Organization', d['organization']);
        add(Icons.work_outline_rounded, 'Title', d['jobTitle']);
        add(Icons.home_outlined, 'Address', d['addresses']);
        add(Icons.language_rounded, 'Website', d['website']);
      case QRContentType.email:
        add(Icons.mail_outline_rounded, 'To', d['address']);
        add(Icons.subject_rounded, 'Subject', d['subject']);
        add(Icons.notes_rounded, 'Message', d['body']);
      case QRContentType.phone:
        add(Icons.call_outlined, 'Number', d['number']);
      case QRContentType.sms:
        add(Icons.call_outlined, 'Number', d['number']);
        add(Icons.sms_outlined, 'Message', d['message']);
      case QRContentType.location:
        add(Icons.pin_drop_outlined, 'Latitude', d['latitude']);
        add(Icons.pin_drop_outlined, 'Longitude', d['longitude']);
        add(Icons.place_outlined, 'Name', d['name']);
      case QRContentType.event:
        add(Icons.event_rounded, 'Title', d['title']);
        add(Icons.schedule_rounded, 'Starts', d['start']);
        add(Icons.schedule_rounded, 'Ends', d['end']);
        add(Icons.place_outlined, 'Location', d['location']);
        add(Icons.notes_rounded, 'Description', d['description']);
      case QRContentType.upi:
        add(Icons.person_outline_rounded, 'Payee', d['payeeName']);
        add(Icons.alternate_email_rounded, 'UPI ID', d['upiId']);
        add(Icons.currency_rupee_rounded, 'Amount', d['amount']);
        add(Icons.notes_rounded, 'Note', d['note']);
      case QRContentType.whatsapp:
        add(Icons.call_outlined, 'Phone', d['phone']);
        add(Icons.chat_outlined, 'Message', d['message']);
      case QRContentType.deepLink:
        add(Icons.apps_rounded, 'Scheme', d['scheme']);
        add(Icons.link_rounded, 'Link', d['uri']);
      default:
        add(Icons.text_fields_rounded, 'Text', d['text']);
    }
    return rows;
  }

  /// Link opened by the primary action, or null.
  String? get _actionUri {
    switch (p.type) {
      case QRContentType.url:
        return _s(d['url']);
      case QRContentType.email:
      case QRContentType.sms:
      case QRContentType.upi:
      case QRContentType.deepLink:
      case QRContentType.whatsapp:
        return widget.result.rawValue.trim();
      case QRContentType.phone:
        return 'tel:${_s(d['number']).replaceAll(RegExp(r'[^0-9+]'), '')}';
      case QRContentType.location:
        final lat = d['latitude'];
        final lng = d['longitude'];
        return lat == null || lng == null ? null : 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      default:
        return null;
    }
  }

  (String, IconData)? get _actionLabel => switch (p.type) {
        QRContentType.url => ('Open link', Icons.open_in_new_rounded),
        QRContentType.email => ('Compose email', Icons.mail_rounded),
        QRContentType.phone => ('Call number', Icons.call_rounded),
        QRContentType.sms => ('Send SMS', Icons.sms_rounded),
        QRContentType.location => ('Open in Maps', Icons.map_rounded),
        QRContentType.upi => ('Open payment app', Icons.account_balance_wallet_rounded),
        QRContentType.whatsapp => ('Open WhatsApp', Icons.chat_rounded),
        QRContentType.deepLink => ('Open app link', Icons.apps_rounded),
        _ => null,
      };

  Future<void> _confirmAndOpen() async {
    final uri = _actionUri;
    if (uri == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Open outside this app?'),
        content: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Destination', style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: 4),
            SelectableText(uri, style: const TextStyle(fontWeight: FontWeight.w700)),
            if (p.type == QRContentType.upi) ...[
              const SizedBox(height: 10),
              Text('Payee: ${_s(d['payeeName']).isEmpty ? _s(d['upiId']) : _s(d['payeeName'])}'
                  '${d['amount'] == null ? '' : '\nAmount: ₹${d['amount']}'}'),
            ],
            if (p.warnings.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final w in p.warnings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
                    const SizedBox(width: 6),
                    Expanded(child: Text(w, style: const TextStyle(fontSize: 12.5))),
                  ]),
                ),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Open')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final launched = await launchUrl(Uri.parse(uri), mode: LaunchMode.externalApplication);
      if (!launched && mounted) toast(context, 'No app can open this link.');
    } catch (_) {
      if (mounted) toast(context, 'No app can open this link.');
    }
  }

  String get _copyText => switch (p.type) {
        QRContentType.wifi => _s(d['password']),
        QRContentType.url => _s(d['url']),
        _ => widget.result.rawValue,
      };

  String get _copyLabel => p.type == QRContentType.wifi ? 'Copy password' : 'Copy';

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _copyText));
    if (mounted) toast(context, 'Copied');
  }

  Future<void> _share() async {
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(ShareParams(
      text: widget.result.rawValue,
      sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  }

  Future<void> _save() async {
    if (!CodeCraftQR.history.enabled) {
      toast(context, 'History is turned off in Settings.');
      return;
    }
    await CodeCraftQR.history.addScanned(widget.result);
    if (mounted) {
      setState(() => _saved = true);
      toast(context, 'Saved to history');
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = switch (p.validationStatus) {
      QRValidationStatus.valid => ('Valid', AppColors.success, Icons.check_circle_rounded),
      QRValidationStatus.warning => ('Check before use', AppColors.warning, Icons.warning_amber_rounded),
      QRValidationStatus.invalid => ('Invalid / unsafe', AppColors.error, Icons.error_outline_rounded),
      QRValidationStatus.unknown => ('Unknown', AppColors.secondary, Icons.help_outline_rounded),
    };
    final action = _actionLabel;
    final canOpen = _actionUri != null && p.validationStatus != QRValidationStatus.invalid;
    final raw = (p.type == QRContentType.wifi && !_reveal) ? '•••••• (hidden – tap the eye to reveal)' : widget.result.rawValue;
    return AppPage(
      title: 'Scan Result',
      actions: [
        IconButton(
          icon: Icon(_saved ? Icons.bookmark_rounded : Icons.bookmark_add_outlined),
          tooltip: 'Save result',
          onPressed: _saved ? null : _save,
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          Center(child: TypeIcon(p.type, size: 72)),
          const SizedBox(height: 12),
          Center(child: Text(p.title, textAlign: TextAlign.center, style: context.tt.headlineSmall)),
          const SizedBox(height: 4),
          Center(child: Text(TypeStyle.of(p.type).label, style: context.tt.bodySmall)),
          const SizedBox(height: 10),
          Center(child: StatusChip(label: status.$1, color: status.$2, icon: status.$3)),
          const SizedBox(height: 16),
          InfoCard(children: [
            for (final r in _rows())
              InfoRow(
                icon: r.$1,
                label: r.$2,
                value: r.$4 && !_reveal ? '••••••••' : r.$3,
                trailing: r.$4
                    ? GestureDetector(
                        onTap: () => setState(() => _reveal = !_reveal),
                        child: Icon(_reveal ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                            size: 20, color: context.cSecondary),
                      )
                    : null,
              ),
          ]),
          if (p.errors.isNotEmpty || p.warnings.isNotEmpty) ...[
            const SectionTitle('Validation'),
            GlassCard(
              radius: 16,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final e in p.errors)
                  _Note(Icons.error_outline_rounded, AppColors.error, e),
                for (final w in p.warnings)
                  _Note(Icons.warning_amber_rounded, AppColors.warning, w),
              ]),
            ),
          ],
          const SectionTitle('Raw payload'),
          GlassCard(
            radius: 16,
            child: SelectableText(raw, style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: context.cSecondary)),
          ),
          const SizedBox(height: 18),
          if (action != null) ...[
            GradientButton(
              label: action.$1,
              icon: action.$2,
              onPressed: canOpen ? _confirmAndOpen : null,
            ),
            if (!canOpen)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Opening is disabled because this payload failed validation.', style: context.tt.bodySmall),
              ),
            const SizedBox(height: 12),
          ],
          Row(children: [
            Expanded(child: OutlineAction(label: _copyLabel, icon: Icons.content_copy_rounded, onPressed: _copy)),
            const SizedBox(width: 12),
            Expanded(child: OutlineAction(label: 'Share', icon: Icons.share_rounded, onPressed: _share)),
          ]),
          const SizedBox(height: 12),
          OutlineAction(
            label: _saved ? 'Saved' : 'Save result',
            icon: _saved ? Icons.check_rounded : Icons.bookmark_add_outlined,
            onPressed: _saved ? null : _save,
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.icon, this.color, this.text);
  final IconData icon;
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ]),
      );
}
