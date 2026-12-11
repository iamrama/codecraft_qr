/// Small RFC 4180 CSV parser (quotes, escaped quotes, CRLF, embedded newlines).
List<List<String>> parseCsv(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var any = false;
  final s = input.startsWith('﻿') ? input.substring(1) : input;
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(ch);
      }
      continue;
    }
    switch (ch) {
      case '"':
        inQuotes = true;
        any = true;
      case ',':
        row.add(field.toString());
        field.clear();
        any = true;
      case '\r':
        break;
      case '\n':
        if (any || field.isNotEmpty) {
          row.add(field.toString());
          rows.add(row);
        }
        row = <String>[];
        field.clear();
        any = false;
      default:
        field.write(ch);
        any = true;
    }
  }
  if (any || field.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

/// Escapes one CSV field.
String csvField(String v) =>
    (v.contains(',') || v.contains('"') || v.contains('\n') || v.contains('\r'))
        ? '"${v.replaceAll('"', '""')}"'
        : v;
