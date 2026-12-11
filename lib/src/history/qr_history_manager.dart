import 'dart:async';
import 'dart:math';

import '../models/enums.dart';
import '../models/qr_history_entry.dart';
import '../models/qr_result.dart';
import '../models/qr_scan_result.dart';
import '../models/qr_style.dart';
import 'qr_history_store.dart';

/// Local history API: generated and scanned codes, favourites, tags,
/// categories, search, rename, delete and style editing. When [enabled] is
/// false every write is ignored and every read returns empty data.
class QRHistoryManager {
  QRHistoryManager(this._store, {bool enabled = true}) : _enabled = enabled;

  final QRHistoryStore _store;
  bool _enabled;
  Future<void>? _opening;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  bool get enabled => _enabled;
  set enabled(bool value) => _enabled = value;

  /// Emits whenever history content changes.
  Stream<void> get changes => _changes.stream;

  Future<void> _ready() => _opening ??= _store.open();

  static final Random _rng = Random();
  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rng.nextInt(1 << 24).toRadixString(36)}';

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Saves a generated code. Returns null when history is disabled.
  Future<QRHistoryEntry?> addGenerated(
    QRResult result, {
    String? title,
    String? category,
    List<String> tags = const [],
  }) async {
    if (!_enabled) return null;
    await _ready();
    final e = QRHistoryEntry(
      id: _newId(),
      kind: QRHistoryKind.generated,
      payload: result.data,
      contentType: result.type,
      title: (title ?? result.title).trim().isEmpty ? result.type.name : (title ?? result.title),
      createdAt: DateTime.now(),
      tags: tags,
      category: category,
      styleJson: result.style.toJson(),
    );
    await _store.insert(e);
    _notify();
    return e;
  }

  /// Saves a scan result. Returns null when history is disabled.
  Future<QRHistoryEntry?> addScanned(QRScanResult result, {String? category}) async {
    if (!_enabled) return null;
    await _ready();
    final e = QRHistoryEntry(
      id: _newId(),
      kind: QRHistoryKind.scanned,
      payload: result.rawValue,
      contentType: result.parsed.type,
      title: result.parsed.title,
      createdAt: result.timestamp,
      category: category,
    );
    await _store.insert(e);
    _notify();
    return e;
  }

  Future<List<QRHistoryEntry>> list({
    QRHistoryKind? kind,
    bool favoritesOnly = false,
    String? search,
    QRContentType? type,
    String? category,
    String? tag,
    int? limit,
    int offset = 0,
  }) async {
    if (!_enabled) return const [];
    await _ready();
    return _store.query(
      kind: kind,
      favoritesOnly: favoritesOnly,
      search: search,
      type: type,
      category: category,
      tag: tag,
      limit: limit,
      offset: offset,
    );
  }

  Future<QRHistoryEntry?> get(String id) async {
    if (!_enabled) return null;
    await _ready();
    return _store.get(id);
  }

  Future<int> count({QRHistoryKind? kind, bool favoritesOnly = false}) async {
    if (!_enabled) return 0;
    await _ready();
    return _store.count(kind: kind, favoritesOnly: favoritesOnly);
  }

  Future<void> _mutate(String id, QRHistoryEntry Function(QRHistoryEntry) f) async {
    if (!_enabled) return;
    await _ready();
    final e = await _store.get(id);
    if (e == null) return;
    await _store.update(f(e));
    _notify();
  }

  Future<void> rename(String id, String title) =>
      _mutate(id, (e) => e.copyWith(title: title.trim().isEmpty ? e.title : title.trim()));
  Future<void> setFavorite(String id, bool favorite) =>
      _mutate(id, (e) => e.copyWith(isFavorite: favorite));
  Future<void> setTags(String id, List<String> tags) => _mutate(id, (e) => e.copyWith(tags: tags));
  Future<void> setCategory(String id, String? category) =>
      _mutate(id, (e) => category == null ? e.copyWith(clearCategory: true) : e.copyWith(category: category));

  /// Stores a new style for a generated entry ("edit existing QR").
  Future<void> updateStyle(String id, QRStyle style) =>
      _mutate(id, (e) => e.copyWith(styleJson: style.toJson()));

  Future<void> delete(String id) async {
    if (!_enabled) return;
    await _ready();
    await _store.delete(id);
    _notify();
  }

  Future<void> clear({QRHistoryKind? kind}) async {
    await _ready();
    await _store.clear(kind: kind);
    _notify();
  }

  Future<void> dispose() async {
    await _changes.close();
    await _store.close();
  }
}
