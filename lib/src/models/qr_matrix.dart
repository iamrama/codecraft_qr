import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Immutable square matrix of QR modules (without quiet zone).
@immutable
class QRMatrix {
  QRMatrix._(this.size, this.version, this.errorCorrection, this._data);

  /// Builds a matrix from rows of booleans (`true` = dark). Useful for tests.
  factory QRMatrix.fromRows(
    List<List<bool>> rows, {
    QRErrorCorrection errorCorrection = QRErrorCorrection.medium,
  }) {
    final n = rows.length;
    final data = Uint8List(n * n);
    for (var r = 0; r < n; r++) {
      if (rows[r].length != n) {
        throw ArgumentError('QR matrix must be square');
      }
      for (var c = 0; c < n; c++) {
        data[r * n + c] = rows[r][c] ? 1 : 0;
      }
    }
    return QRMatrix._(n, (n - 17) ~/ 4, errorCorrection, data);
  }

  /// Creates a matrix from a flat row-major list. Internal use.
  factory QRMatrix.fromFlat(
    int size,
    Uint8List data,
    QRErrorCorrection errorCorrection,
  ) =>
      QRMatrix._(size, (size - 17) ~/ 4, errorCorrection, data);

  /// Modules per side.
  final int size;

  /// QR version 1–40.
  final int version;
  final QRErrorCorrection errorCorrection;
  final Uint8List _data;

  /// Whether the module at [row],[col] is dark.
  bool isDark(int row, int col) => _data[row * size + col] == 1;

  /// Rows as booleans.
  List<List<bool>> toRows() => [
        for (var r = 0; r < size; r++) [for (var c = 0; c < size; c++) isDark(r, c)],
      ];

  /// Debug representation using block characters.
  String toAscii({String dark = '██', String light = '  '}) {
    final b = StringBuffer();
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        b.write(isDark(r, c) ? dark : light);
      }
      b.writeln();
    }
    return b.toString();
  }

  @override
  bool operator ==(Object other) =>
      other is QRMatrix &&
      other.size == size &&
      other.errorCorrection == errorCorrection &&
      listEquals(other._data, _data);

  @override
  int get hashCode => Object.hash(size, errorCorrection, Object.hashAll(_data));
}
