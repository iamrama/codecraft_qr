import 'dart:convert';

import '../core/csv.dart';
import '../models/qr_batch.dart';

/// Result of importing rows.
class QRBatchImport {
  const QRBatchImport(this.items, this.errors);
  final List<QRBatchItem> items;
  final List<QRBatchError> errors;

  static const _payloadKeys = ['payload', 'data', 'content', 'url', 'text', 'value'];
  static const _nameKeys = ['name', 'id', 'label', 'title', 'filename'];

  /// Parses CSV text.
  ///
  /// * With a header row, the payload column is the first of `payload, data,
  ///   content, url, text, value`; the name column is the first of `name, id,
  ///   label, title, filename`.
  /// * Without a header: one column = payload; two or more = `name,payload`.
  /// * [payloadTemplate] (e.g. `https://shop.example/p/{id}`) builds the
  ///   payload from header names instead of a payload column.
  static QRBatchImport fromCsv(String csv, {String? payloadTemplate}) {
    final rows = parseCsv(csv);
    if (rows.isEmpty) return const QRBatchImport([], []);
    final header = rows.first.map((e) => e.trim().toLowerCase()).toList();
    final hasPayloadHeader = header.any(_payloadKeys.contains);
    final hasTemplateHeader = payloadTemplate != null;
    final looksLikeHeader = hasPayloadHeader ||
        (hasTemplateHeader && header.every((h) => RegExp(r'^[a-z0-9_ \-]+$').hasMatch(h)));
    final items = <QRBatchItem>[];
    final errors = <QRBatchError>[];
    final start = looksLikeHeader ? 1 : 0;
    int idx(List<String> keys) {
      for (final k in keys) {
        final i = header.indexOf(k);
        if (i >= 0) return i;
      }
      return -1;
    }

    final pCol = looksLikeHeader ? idx(_payloadKeys) : (rows.first.length > 1 ? 1 : 0);
    final nCol = looksLikeHeader ? idx(_nameKeys) : (rows.first.length > 1 ? 0 : -1);
    for (var r = start; r < rows.length; r++) {
      final row = rows[r];
      final rowIndex = r - start;
      String? payload;
      if (payloadTemplate != null && looksLikeHeader) {
        payload = payloadTemplate.replaceAllMapped(RegExp(r'\{([^}]+)\}'), (m) {
          final i = header.indexOf(m[1]!.trim().toLowerCase());
          return (i >= 0 && i < row.length) ? Uri.encodeComponent(row[i].trim()) : '';
        });
        if (payload.trim().isEmpty) payload = null;
      } else if (pCol >= 0 && pCol < row.length) {
        payload = row[pCol].trim();
      }
      if (payload == null || payload.isEmpty) {
        errors.add(QRBatchError(index: rowIndex, message: 'Row ${r + 1}: empty payload.'));
        continue;
      }
      final name = (nCol >= 0 && nCol < row.length) ? row[nCol].trim() : null;
      items.add(QRBatchItem(payload: payload, name: (name == null || name.isEmpty) ? null : name));
    }
    return QRBatchImport(items, errors);
  }

  /// Parses JSON: `["a","b"]`, `[{"name":"x","payload":"y"}]` or
  /// `{"items":[...]}`.
  static QRBatchImport fromJson(String json) {
    Object? data;
    try {
      data = jsonDecode(json);
    } on FormatException catch (e) {
      return QRBatchImport(const [], [QRBatchError(index: 0, message: 'Invalid JSON: ${e.message}')]);
    }
    if (data is Map && data['items'] is List) data = data['items'];
    if (data is! List) {
      return const QRBatchImport([], [QRBatchError(index: 0, message: 'Expected a JSON array.')]);
    }
    final items = <QRBatchItem>[];
    final errors = <QRBatchError>[];
    for (var i = 0; i < data.length; i++) {
      final e = data[i];
      String? payload;
      String? name;
      if (e is String) {
        payload = e;
      } else if (e is Map) {
        final lower = {for (final k in e.keys) k.toString().toLowerCase(): e[k]};
        for (final k in _payloadKeys) {
          if (lower[k] != null) {
            payload = lower[k].toString();
            break;
          }
        }
        for (final k in _nameKeys) {
          if (lower[k] != null) {
            name = lower[k].toString();
            break;
          }
        }
      }
      if (payload == null || payload.trim().isEmpty) {
        errors.add(QRBatchError(index: i, message: 'Entry ${i + 1}: missing payload.'));
      } else {
        items.add(QRBatchItem(payload: payload, name: name));
      }
    }
    return QRBatchImport(items, errors);
  }

  /// One payload per non-empty line; optional `name|payload`.
  static QRBatchImport fromLines(String text) {
    final items = <QRBatchItem>[];
    for (final line in const LineSplitter().convert(text)) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final bar = t.indexOf('|');
      if (bar > 0 && bar < t.length - 1 && !t.substring(0, bar).contains(RegExp(r'[:/]'))) {
        items.add(QRBatchItem(name: t.substring(0, bar).trim(), payload: t.substring(bar + 1).trim()));
      } else {
        items.add(QRBatchItem(payload: t));
      }
    }
    return QRBatchImport(items, const []);
  }
}
