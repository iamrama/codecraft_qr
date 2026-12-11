import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';
import '../models/qr_history_entry.dart';
import 'qr_history_store.dart';

/// SQLite history store. Data never leaves the device.
class SqliteQRHistoryStore implements QRHistoryStore {
  SqliteQRHistoryStore({this.databaseName = 'codecraft_qr.db', this.databasePath});

  final String databaseName;

  /// Full path override (tests). Defaults to the platform database folder.
  final String? databasePath;
  Database? _db;

  Database get _d {
    final d = _db;
    if (d == null) {
      throw const QRException(QRErrorCode.storageError, 'History database is not open.');
    }
    return d;
  }

  @override
  Future<void> open() async {
    if (_db != null) return;
    try {
      final path = databasePath ?? p.join(await getDatabasesPath(), databaseName);
      _db = await openDatabase(
        path,
        version: 1,
        onCreate: (db, v) async {
          await db.execute('''
CREATE TABLE history (
  id TEXT PRIMARY KEY,
  kind INTEGER NOT NULL,
  payload TEXT NOT NULL,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  favorite INTEGER NOT NULL DEFAULT 0,
  tags TEXT NOT NULL DEFAULT '[]',
  category TEXT,
  style TEXT
)''');
          await db.execute('CREATE INDEX idx_history_created ON history(created_at DESC)');
        },
      );
    } catch (e) {
      throw QRException(QRErrorCode.storageError, 'Could not open the history database.', cause: e);
    }
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  Map<String, Object?> _toRow(QRHistoryEntry e) => {
        'id': e.id,
        'kind': e.kind.index,
        'payload': e.payload,
        'type': e.contentType.name,
        'title': e.title,
        'created_at': e.createdAt.millisecondsSinceEpoch,
        'favorite': e.isFavorite ? 1 : 0,
        'tags': jsonEncode(e.tags),
        'category': e.category,
        'style': e.styleJson == null ? null : jsonEncode(e.styleJson),
      };

  QRHistoryEntry _fromRow(Map<String, Object?> r) {
    List<String> tags = const [];
    try {
      tags = (jsonDecode(r['tags'] as String) as List).cast<String>();
    } catch (_) {}
    Map<String, Object?>? style;
    final s = r['style'] as String?;
    if (s != null) {
      try {
        style = (jsonDecode(s) as Map).cast<String, Object?>();
      } catch (_) {}
    }
    return QRHistoryEntry(
      id: r['id'] as String,
      kind: QRHistoryKind.values[(r['kind'] as int).clamp(0, QRHistoryKind.values.length - 1)],
      payload: r['payload'] as String,
      contentType: QRContentType.values.asNameMap()[r['type']] ?? QRContentType.unknown,
      title: r['title'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(r['created_at'] as int),
      isFavorite: (r['favorite'] as int) == 1,
      tags: tags,
      category: r['category'] as String?,
      styleJson: style,
    );
  }

  @override
  Future<void> insert(QRHistoryEntry entry) =>
      _d.insert('history', _toRow(entry), conflictAlgorithm: ConflictAlgorithm.replace);

  @override
  Future<void> update(QRHistoryEntry entry) =>
      _d.update('history', _toRow(entry), where: 'id = ?', whereArgs: [entry.id]);

  @override
  Future<QRHistoryEntry?> get(String id) async {
    final rows = await _d.query('history', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  static String _like(String s) =>
      '%${s.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_')}%';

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
    final where = <String>[];
    final args = <Object?>[];
    if (kind != null) {
      where.add('kind = ?');
      args.add(kind.index);
    }
    if (favoritesOnly) where.add('favorite = 1');
    if (type != null) {
      where.add('type = ?');
      args.add(type.name);
    }
    if (category != null) {
      where.add('category = ?');
      args.add(category);
    }
    if (tag != null) {
      where.add("tags LIKE ? ESCAPE '\\'");
      args.add(_like('"$tag"'));
    }
    final q = search?.trim();
    if (q != null && q.isNotEmpty) {
      where.add("(title LIKE ? ESCAPE '\\' OR payload LIKE ? ESCAPE '\\' OR tags LIKE ? ESCAPE '\\')");
      final l = _like(q);
      args.addAll([l, l, l]);
    }
    final rows = await _d.query(
      'history',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'created_at DESC',
      limit: limit,
      offset: (limit != null && offset > 0) ? offset : null,
    );
    return rows.map(_fromRow).toList();
  }

  @override
  Future<int> count({QRHistoryKind? kind, bool favoritesOnly = false}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (kind != null) {
      where.add('kind = ?');
      args.add(kind.index);
    }
    if (favoritesOnly) where.add('favorite = 1');
    final r = await _d.rawQuery(
      'SELECT COUNT(*) AS c FROM history${where.isEmpty ? '' : ' WHERE ${where.join(' AND ')}'}',
      args,
    );
    return (r.first['c'] as int?) ?? 0;
  }

  @override
  Future<void> delete(String id) => _d.delete('history', where: 'id = ?', whereArgs: [id]);

  @override
  Future<void> clear({QRHistoryKind? kind}) => kind == null
      ? _d.delete('history')
      : _d.delete('history', where: 'kind = ?', whereArgs: [kind.index]);
}
