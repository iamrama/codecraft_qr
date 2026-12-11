import '../models/enums.dart';
import '../models/qr_history_entry.dart';

/// Storage backend for history. The default is SQLite
/// ([SqliteQRHistoryStore]); [MemoryQRHistoryStore] is provided for tests.
abstract class QRHistoryStore {
  Future<void> open();
  Future<void> close();
  Future<void> insert(QRHistoryEntry entry);
  Future<void> update(QRHistoryEntry entry);
  Future<QRHistoryEntry?> get(String id);

  /// Newest first. [search] matches title, payload and tags (case-insensitive).
  Future<List<QRHistoryEntry>> query({
    QRHistoryKind? kind,
    bool favoritesOnly = false,
    String? search,
    QRContentType? type,
    String? category,
    String? tag,
    int? limit,
    int offset = 0,
  });
  Future<int> count({QRHistoryKind? kind, bool favoritesOnly = false});
  Future<void> delete(String id);
  Future<void> clear({QRHistoryKind? kind});
}

/// In-memory store (tests, or apps that want session-only history).
class MemoryQRHistoryStore implements QRHistoryStore {
  final Map<String, QRHistoryEntry> _items = {};

  @override
  Future<void> open() async {}
  @override
  Future<void> close() async {}

  @override
  Future<void> insert(QRHistoryEntry entry) async => _items[entry.id] = entry;

  @override
  Future<void> update(QRHistoryEntry entry) async {
    if (_items.containsKey(entry.id)) _items[entry.id] = entry;
  }

  @override
  Future<QRHistoryEntry?> get(String id) async => _items[id];

  @override
  Future<List<QRHistoryEntry>> query({
    QRHistoryKind? kind,
    bool favoritesOnly = false,
    String? search,
    QRContentType? type,
    String? category,
    String? tag,
    int? limit,
    int offset = 0,
  }) async {
    final q = search?.trim().toLowerCase();
    var list = _items.values.where((e) {
      if (kind != null && e.kind != kind) return false;
      if (favoritesOnly && !e.isFavorite) return false;
      if (type != null && e.contentType != type) return false;
      if (category != null && e.category != category) return false;
      if (tag != null && !e.tags.contains(tag)) return false;
      if (q != null && q.isNotEmpty) {
        final hay = '${e.title}\n${e.payload}\n${e.tags.join(' ')}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (offset > 0) list = list.skip(offset).toList();
    if (limit != null) list = list.take(limit).toList();
    return list;
  }

  @override
  Future<int> count({QRHistoryKind? kind, bool favoritesOnly = false}) async =>
      (await query(kind: kind, favoritesOnly: favoritesOnly)).length;

  @override
  Future<void> delete(String id) async => _items.remove(id);

  @override
  Future<void> clear({QRHistoryKind? kind}) async {
    if (kind == null) {
      _items.clear();
    } else {
      _items.removeWhere((_, e) => e.kind == kind);
    }
  }
}
