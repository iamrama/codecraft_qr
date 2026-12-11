/// URI schemes that can execute code or access local data and are therefore
/// never accepted as web links.
const Set<String> kDangerousSchemes = {
  'javascript',
  'data',
  'vbscript',
  'file',
  'blob',
  'about',
  'intent',
  'content',
  'jar',
};

/// Well known link shorteners that hide the real destination.
const Set<String> kUrlShorteners = {
  'bit.ly',
  'tinyurl.com',
  't.co',
  'goo.gl',
  'ow.ly',
  'is.gd',
  'cutt.ly',
  'rebrand.ly',
  'buff.ly',
  'shorturl.at',
};

/// Returns the lower-case scheme of [raw] (text before the first ':') if it
/// looks like a URI scheme, else null.
String? schemeOf(String raw) {
  final m = RegExp(r'^\s*([A-Za-z][A-Za-z0-9+.\-]*):').firstMatch(raw);
  return m?.group(1)?.toLowerCase();
}

bool isIpv4(String host) => RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(host);

/// Splits [s] on unescaped [sep] (backslash escapes), keeping escapes in the
/// returned parts.
List<String> splitUnescaped(String s, String sep) {
  final parts = <String>[];
  final cur = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (ch == r'\' && i + 1 < s.length) {
      cur
        ..write(ch)
        ..write(s[i + 1]);
      i++;
    } else if (ch == sep) {
      parts.add(cur.toString());
      cur.clear();
    } else {
      cur.write(ch);
    }
  }
  parts.add(cur.toString());
  return parts;
}

/// Removes backslash escapes.
String unescapeBackslash(String s) {
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (s[i] == r'\' && i + 1 < s.length) {
      final n = s[i + 1];
      b.write(n == 'n' || n == 'N' ? '\n' : n);
      i++;
    } else {
      b.write(s[i]);
    }
  }
  return b.toString();
}

/// Percent-decodes, returning [s] unchanged when malformed.
String safeDecode(String s) {
  try {
    return Uri.decodeComponent(s);
  } catch (_) {
    return s;
  }
}

/// Parses a `a=b&c=d` query without treating '+' as space (RFC 3986 style).
Map<String, String> parseQuery(String query) {
  final out = <String, String>{};
  if (query.isEmpty) return out;
  for (final pair in query.split('&')) {
    if (pair.isEmpty) continue;
    final i = pair.indexOf('=');
    final k = i < 0 ? pair : pair.substring(0, i);
    final v = i < 0 ? '' : pair.substring(i + 1);
    out[safeDecode(k).toLowerCase()] = safeDecode(v);
  }
  return out;
}
