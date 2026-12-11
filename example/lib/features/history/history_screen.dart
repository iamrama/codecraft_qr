import 'dart:async';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/create_flow.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/glass_card.dart';
import '../dashboard/dashboard_screen.dart';
import '../designer/designer_screen.dart';
import '../generator/generated_screen.dart';
import '../scan_result/scan_result_screen.dart';

enum _Tab { generated, scanned, favorites }

/// Screen 7 – QR History with tabs, search, category filter, favourites,
/// rename, tags, delete and reuse.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.active});
  final bool active;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _Tab _tab = _Tab.generated;
  QRContentType? _type;
  bool _searching = false;
  final _search = TextEditingController();
  List<QRHistoryEntry> _items = const [];
  StreamSubscription<void>? _sub;

  @override
  void initState() {
    super.initState();
    _load();
    _sub = CodeCraftQR.history.changes.listen((_) => _load());
  }

  @override
  void didUpdateWidget(HistoryScreen old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final items = await CodeCraftQR.getHistory(
      kind: switch (_tab) {
        _Tab.generated => QRHistoryKind.generated,
        _Tab.scanned => QRHistoryKind.scanned,
        _Tab.favorites => null,
      },
      favoritesOnly: _tab == _Tab.favorites,
      search: _search.text,
      type: _type,
    );
    if (mounted) setState(() => _items = items);
  }

  void _open(QRHistoryEntry e) {
    if (e.kind == QRHistoryKind.generated) {
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => GeneratedScreen(flow: _flow(e))));
    } else {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ScanResultScreen(
          result: QRScanResult(rawValue: e.payload, timestamp: e.createdAt),
          alreadySaved: true,
        ),
      ));
    }
  }

  CreateFlow _flow(QRHistoryEntry e) => CreateFlow(
        payload: e.payload,
        type: e.contentType,
        title: e.title,
        style: e.style ?? AppScope.read(context).defaultStyle,
        summary: {'title': e.title},
        historyId: e.id,
      );

  Future<void> _rename(QRHistoryEntry e) async {
    final c = TextEditingController(text: e.title);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rename'),
        content: TextField(controller: c, autofocus: true, maxLength: 60),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Save')),
        ],
      ),
    );
    c.dispose();
    if (name != null) await CodeCraftQR.history.rename(e.id, name);
  }

  Future<void> _tags(QRHistoryEntry e) async {
    final tags = TextEditingController(text: e.tags.join(', '));
    final cat = TextEditingController(text: e.category ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tags & category'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: tags, decoration: const InputDecoration(labelText: 'Tags (comma separated)')),
          const SizedBox(height: 12),
          TextField(controller: cat, decoration: const InputDecoration(labelText: 'Category')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      await CodeCraftQR.history.setTags(
        e.id,
        tags.text.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList(),
      );
      await CodeCraftQR.history.setCategory(e.id, cat.text.trim().isEmpty ? null : cat.text.trim());
    }
    tags.dispose();
    cat.dispose();
  }

  Future<void> _delete(QRHistoryEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this QR?'),
        content: Text('"${e.title}" will be removed from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await CodeCraftQR.history.delete(e.id);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
          child: Row(children: [
            Expanded(
              child: _searching
                  ? TextField(
                      controller: _search,
                      autofocus: true,
                      onChanged: (_) => _load(),
                      decoration: const InputDecoration(hintText: 'Search history', contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
                    )
                  : Center(child: Text('History', style: context.tt.titleLarge)),
            ),
            IconButton(
              icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
              onPressed: () {
                setState(() {
                  _searching = !_searching;
                  if (!_searching) _search.clear();
                });
                _load();
              },
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: context.cSurface.op(0.8), borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              for (final (t, label) in const [(_Tab.generated, 'Generated'), (_Tab.scanned, 'Scanned'), (_Tab.favorites, 'Favorites')])
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _tab = t);
                      _load();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: _tab == t ? const LinearGradient(colors: AppColors.blueGradient) : null,
                      ),
                      child: Center(
                        child: Text(label,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: _tab == t ? Colors.white : context.cSecondary)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: ChoiceChip(
                  label: const Text('All'),
                  selected: _type == null,
                  onSelected: (_) {
                    setState(() => _type = null);
                    _load();
                  },
                ),
              ),
              for (final t in const [
                QRContentType.url,
                QRContentType.wifi,
                QRContentType.contact,
                QRContentType.upi,
                QRContentType.location,
                QRContentType.event,
                QRContentType.text,
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  child: ChoiceChip(
                    label: Text(TypeStyle.of(t).label),
                    selected: _type == t,
                    onSelected: (_) {
                      setState(() => _type = _type == t ? null : t);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('${_items.length} QR Codes', style: context.tt.bodySmall),
          ),
        ),
        Expanded(
          child: !app.historyEnabled
              ? _Empty(icon: Icons.history_toggle_off_rounded, text: 'History is turned off.\nEnable it in Settings → History & Storage.')
              : _items.isEmpty
                  ? const _Empty(icon: Icons.qr_code_2_rounded, text: 'No QR codes here yet.')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
                      itemCount: _items.length,
                      itemBuilder: (context, i) {
                        final e = _items[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            radius: 16,
                            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                            onTap: () => _open(e),
                            child: Row(children: [
                              TypeIcon(e.contentType, size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.tt.titleMedium),
                                  const SizedBox(height: 2),
                                  Text('${TypeStyle.of(e.contentType).label} · ${formatWhen(e.createdAt)}',
                                      style: context.tt.bodySmall),
                                  if (e.tags.isNotEmpty || e.category != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        [if (e.category != null) e.category!, ...e.tags.map((t) => '#$t')].join('  '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11, color: AppColors.accent),
                                      ),
                                    ),
                                ]),
                              ),
                              IconButton(
                                icon: Icon(e.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                                    color: e.isFavorite ? AppColors.warning : context.cSecondary),
                                onPressed: () => CodeCraftQR.history.setFavorite(e.id, !e.isFavorite),
                              ),
                              PopupMenuButton<String>(
                                icon: Icon(Icons.more_vert_rounded, color: context.cSecondary),
                                onSelected: (v) {
                                  switch (v) {
                                    case 'open':
                                      _open(e);
                                    case 'edit':
                                      Navigator.of(context).push(MaterialPageRoute<void>(
                                        builder: (_) => DesignerScreen(flow: _flow(e)),
                                      ));
                                    case 'rename':
                                      _rename(e);
                                    case 'tags':
                                      _tags(e);
                                    case 'delete':
                                      _delete(e);
                                  }
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(value: 'open', child: Text(e.kind == QRHistoryKind.generated ? 'Open / reuse' : 'Open')),
                                  if (e.kind == QRHistoryKind.generated) const PopupMenuItem(value: 'edit', child: Text('Edit design')),
                                  const PopupMenuItem(value: 'rename', child: Text('Rename')),
                                  const PopupMenuItem(value: 'tags', child: Text('Tags & category')),
                                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                                ],
                              ),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: context.cSecondary.op(0.5)),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: context.tt.bodySmall),
          ]),
        ),
      );
}
