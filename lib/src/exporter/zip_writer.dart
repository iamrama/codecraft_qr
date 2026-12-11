import 'dart:convert';
import 'dart:typed_data';

import '../exceptions/qr_exception.dart';
import '../models/enums.dart';

/// Minimal streaming ZIP writer ("stored", no compression – PNG/PDF/SVG are
/// already compact). Entries are written as they are added, so only one file
/// is held in memory at a time. Supports up to 65 535 entries of < 4 GiB.
class QRZipWriter {
  QRZipWriter(this._write);

  final void Function(List<int> data) _write;
  final List<_Entry> _entries = [];
  int _offset = 0;
  bool _closed = false;

  static final Uint32List _crcTable = () {
    final t = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
      }
      t[n] = c;
    }
    return t;
  }();

  /// CRC-32 (IEEE) of [data].
  static int crc32(List<int> data) {
    var c = 0xFFFFFFFF;
    for (final b in data) {
      c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  /// Adds a file entry and writes it immediately.
  void addFile(String name, List<int> data, {DateTime? modified}) {
    if (_closed) throw StateError('ZIP already finished');
    if (_entries.length >= 0xFFFF) {
      throw const QRException(QRErrorCode.batchFailed, 'ZIP archives support at most 65535 files.');
    }
    final nameBytes = utf8.encode(name);
    final crc = crc32(data);
    final t = modified ?? DateTime.now();
    final dosTime = (t.hour << 11) | (t.minute << 5) | (t.second ~/ 2);
    final dosDate = (((t.year - 1980).clamp(0, 127)) << 9) | (t.month << 5) | t.day;
    final h = ByteData(30)
      ..setUint32(0, 0x04034B50, Endian.little)
      ..setUint16(4, 20, Endian.little)
      ..setUint16(6, 0x0800, Endian.little) // UTF-8 names
      ..setUint16(8, 0, Endian.little) // stored
      ..setUint16(10, dosTime, Endian.little)
      ..setUint16(12, dosDate, Endian.little)
      ..setUint32(14, crc, Endian.little)
      ..setUint32(18, data.length, Endian.little)
      ..setUint32(22, data.length, Endian.little)
      ..setUint16(26, nameBytes.length, Endian.little)
      ..setUint16(28, 0, Endian.little);
    final entry = _Entry(nameBytes, crc, data.length, _offset, dosTime, dosDate);
    _entries.add(entry);
    _write(h.buffer.asUint8List());
    _write(nameBytes);
    _write(data);
    _offset += 30 + nameBytes.length + data.length;
  }

  /// Writes the central directory. Call once after the last file.
  void finish() {
    if (_closed) return;
    _closed = true;
    final start = _offset;
    var size = 0;
    for (final e in _entries) {
      final h = ByteData(46)
        ..setUint32(0, 0x02014B50, Endian.little)
        ..setUint16(4, 20, Endian.little)
        ..setUint16(6, 20, Endian.little)
        ..setUint16(8, 0x0800, Endian.little)
        ..setUint16(10, 0, Endian.little)
        ..setUint16(12, e.dosTime, Endian.little)
        ..setUint16(14, e.dosDate, Endian.little)
        ..setUint32(16, e.crc, Endian.little)
        ..setUint32(20, e.size, Endian.little)
        ..setUint32(24, e.size, Endian.little)
        ..setUint16(28, e.name.length, Endian.little)
        ..setUint16(30, 0, Endian.little)
        ..setUint16(32, 0, Endian.little)
        ..setUint16(34, 0, Endian.little)
        ..setUint16(36, 0, Endian.little)
        ..setUint32(38, 0, Endian.little)
        ..setUint32(42, e.offset, Endian.little);
      _write(h.buffer.asUint8List());
      _write(e.name);
      size += 46 + e.name.length;
    }
    final end = ByteData(22)
      ..setUint32(0, 0x06054B50, Endian.little)
      ..setUint16(4, 0, Endian.little)
      ..setUint16(6, 0, Endian.little)
      ..setUint16(8, _entries.length, Endian.little)
      ..setUint16(10, _entries.length, Endian.little)
      ..setUint32(12, size, Endian.little)
      ..setUint32(16, start, Endian.little)
      ..setUint16(20, 0, Endian.little);
    _write(end.buffer.asUint8List());
  }
}

class _Entry {
  _Entry(this.name, this.crc, this.size, this.offset, this.dosTime, this.dosDate);
  final List<int> name;
  final int crc;
  final int size;
  final int offset;
  final int dosTime;
  final int dosDate;
}
