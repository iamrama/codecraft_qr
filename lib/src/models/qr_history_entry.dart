import 'package:flutter/foundation.dart';

import 'enums.dart';
import 'qr_style.dart';

/// A saved generated or scanned QR code.
@immutable
class QRHistoryEntry {
  QRHistoryEntry({
    required this.id,
    required this.kind,
    required this.payload,
    required this.contentType,
    required this.title,
    required this.createdAt,
    this.isFavorite = false,
    List<String> tags = const [],
    this.category,
    this.styleJson,
  }) : tags = List.unmodifiable(tags);

  final String id;
  final QRHistoryKind kind;
  final String payload;
  final QRContentType contentType;
  final String title;
  final DateTime createdAt;
  final bool isFavorite;
  final List<String> tags;
  final String? category;

  /// Serialised [QRStyle] for generated entries (logo is not stored).
  final Map<String, Object?>? styleJson;

  /// Stored style, or null for scanned entries.
  QRStyle? get style => styleJson == null ? null : QRStyle.fromJson(styleJson!);

  QRHistoryEntry copyWith({
    String? title,
    bool? isFavorite,
    List<String>? tags,
    String? category,
    bool clearCategory = false,
    Map<String, Object?>? styleJson,
  }) =>
      QRHistoryEntry(
        id: id,
        kind: kind,
        payload: payload,
        contentType: contentType,
        title: title ?? this.title,
        createdAt: createdAt,
        isFavorite: isFavorite ?? this.isFavorite,
        tags: tags ?? this.tags,
        category: clearCategory ? null : (category ?? this.category),
        styleJson: styleJson ?? this.styleJson,
      );

  @override
  String toString() => 'QRHistoryEntry($id, ${kind.name}, ${contentType.name})';
}
