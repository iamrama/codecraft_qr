import '../core/uri_safety.dart';
import '../models/enums.dart';
import '../models/parsed_qr.dart';

/// Parses and validates QR payload text. Parsing never performs any action;
/// syntax checks do **not** prove that a destination is safe.
class QRParser {
  const QRParser._();

  static const String _syntaxNote =
      'Checks are syntax-based only and do not guarantee the destination is safe.';

  /// Detects the payload type without full parsing.
  static QRContentType detectType(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return QRContentType.unknown;
    final l = s.toLowerCase();
    if (l.startsWith('wifi:')) return QRContentType.wifi;
    if (l.startsWith('begin:vcard') || l.startsWith('mecard:')) return QRContentType.contact;
    if (l.startsWith('begin:vcalendar') || l.startsWith('begin:vevent')) {
      return QRContentType.event;
    }
    if (l.startsWith('mailto:')) return QRContentType.email;
    if (l.startsWith('tel:')) return QRContentType.phone;
    if (l.startsWith('sms:') || l.startsWith('smsto:') || l.startsWith('mms:')) {
      return QRContentType.sms;
    }
    if (l.startsWith('geo:')) return QRContentType.location;
    if (l.startsWith('upi://') || l.startsWith('upi:')) return QRContentType.upi;
    if (RegExp(r'^(https?://(wa\.me/|api\.whatsapp\.com/send)|whatsapp://send)').hasMatch(l)) {
      return QRContentType.whatsapp;
    }
    if (l.startsWith('http://') || l.startsWith('https://') || l.startsWith('www.')) {
      return QRContentType.url;
    }
    final scheme = schemeOf(s);
    if (scheme != null) {
      if (kDangerousSchemes.contains(scheme)) return QRContentType.url;
      if (s.contains('://')) return QRContentType.deepLink;
    }
    return QRContentType.text;
  }

  /// Validates [raw] and reports problems.
  static QRPayloadValidation validate(String raw) {
    final p = parse(raw);
    return QRPayloadValidation(p.validationStatus, p.errors, p.warnings);
  }

  /// Parses [raw] into a [ParsedQR].
  static ParsedQR parse(String raw) {
    final type = detectType(raw);
    final s = raw.trim();
    switch (type) {
      case QRContentType.url:
        return _url(raw, s);
      case QRContentType.wifi:
        return _wifi(raw, s);
      case QRContentType.contact:
        return s.toLowerCase().startsWith('mecard:') ? _mecard(raw, s) : _vcard(raw, s);
      case QRContentType.event:
        return _event(raw, s);
      case QRContentType.email:
        return _email(raw, s);
      case QRContentType.phone:
        return _phone(raw, s);
      case QRContentType.sms:
        return _sms(raw, s);
      case QRContentType.location:
        return _geo(raw, s);
      case QRContentType.upi:
        return _upi(raw, s);
      case QRContentType.whatsapp:
        return _whatsapp(raw, s);
      case QRContentType.deepLink:
        return _deepLink(raw, s);
      case QRContentType.text:
        return ParsedQR(
          rawValue: raw,
          type: type,
          title: 'Text',
          description: raw.length > 120 ? '${raw.substring(0, 120)}…' : raw,
          structuredData: {'text': raw, 'length': raw.length},
          validationStatus: QRValidationStatus.valid,
        );
      case QRContentType.unknown:
        return ParsedQR(
          rawValue: raw,
          type: type,
          title: 'Unknown',
          description: 'Empty or unrecognised payload.',
          structuredData: const {},
          validationStatus: QRValidationStatus.unknown,
        );
    }
  }

  // ------------------------------------------------------------------- URL
  static ParsedQR _url(String raw, String s) {
    final warnings = <String>[];
    final errors = <String>[];
    final scheme = schemeOf(s);
    var u = s;
    if (scheme != null && kDangerousSchemes.contains(scheme)) {
      errors.add('Suspicious URI scheme "$scheme:" can run code or read local data.');
      return ParsedQR(
        rawValue: raw,
        type: QRContentType.url,
        title: 'Suspicious link',
        description: 'Do not open this payload.',
        structuredData: {'scheme': scheme, 'url': s},
        validationStatus: QRValidationStatus.invalid,
        errors: errors,
        warnings: const [_syntaxNote],
      );
    }
    if (scheme == null) {
      warnings.add('Link has no scheme; https:// was assumed.');
      u = 'https://$s';
    }
    final uri = Uri.tryParse(u);
    if (uri == null || uri.host.isEmpty || RegExp(r'\s').hasMatch(u)) {
      errors.add('Malformed URL.');
      return ParsedQR(
        rawValue: raw,
        type: QRContentType.url,
        title: 'Malformed link',
        description: s,
        structuredData: {'url': s},
        validationStatus: QRValidationStatus.invalid,
        errors: errors,
        warnings: [...warnings, _syntaxNote],
      );
    }
    final host = uri.host.toLowerCase();
    if (uri.scheme == 'http') warnings.add('Connection is not encrypted (http).');
    if (uri.userInfo.isNotEmpty) {
      warnings.add('Link contains credentials before the host; the real destination is "$host".');
    }
    if (isIpv4(host)) warnings.add('Destination is a raw IP address.');
    if (host.split('.').any((p) => p.startsWith('xn--'))) {
      warnings.add('Host uses punycode and may imitate another site.');
    }
    if (host.codeUnits.any((c) => c > 127)) warnings.add('Host contains non-ASCII characters.');
    if (kUrlShorteners.contains(host)) {
      warnings.add('Link shortener hides the final destination.');
    }
    if (u.length > 2000) warnings.add('Unusually long URL.');
    warnings.add(_syntaxNote);
    final hasConcern = warnings.length > 1;
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.url,
      title: host,
      description: 'Opens $host',
      structuredData: {
        'url': u,
        'scheme': uri.scheme,
        'host': host,
        'path': uri.path,
        'query': uri.query,
        'destination': '${uri.scheme}://$host${uri.hasPort ? ':${uri.port}' : ''}',
      },
      validationStatus: hasConcern ? QRValidationStatus.warning : QRValidationStatus.valid,
      warnings: warnings,
    );
  }

  // ----------------------------------------------------------------- Wi-Fi
  static ParsedQR _wifi(String raw, String s) {
    final body = s.substring(5);
    final fields = <String, String>{};
    for (final part in splitUnescaped(body, ';')) {
      if (part.isEmpty) continue;
      final kv = splitUnescaped(part, ':');
      if (kv.length < 2) continue;
      final key = kv.first.toUpperCase();
      final value = unescapeBackslash(part.substring(kv.first.length + 1));
      fields[key] = value;
    }
    final ssid = fields['S'] ?? '';
    final password = fields['P'] ?? '';
    final t = (fields['T'] ?? 'nopass').toUpperCase();
    final security = switch (t) {
      'WPA' || 'WPA2' => 'WPA/WPA2',
      'SAE' || 'WPA3' => 'WPA3',
      'WEP' => 'WEP',
      'NOPASS' || '' => 'None',
      _ => t,
    };
    final errors = <String>[];
    final warnings = <String>[];
    if (ssid.isEmpty) errors.add('Network name (SSID) is missing.');
    if (ssid.length > 32) errors.add('SSID longer than 32 characters.');
    if (t != 'NOPASS' && password.isEmpty) warnings.add('Secured network without a password.');
    if (t == 'NOPASS') warnings.add('Open network: traffic may not be encrypted.');
    if (t == 'WEP') warnings.add('WEP is obsolete and insecure.');
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.wifi,
      title: ssid.isEmpty ? 'Wi-Fi Network' : ssid,
      description: 'Wi-Fi network · $security',
      structuredData: {
        'ssid': ssid,
        'password': password,
        'security': security,
        'hidden': (fields['H'] ?? '').toLowerCase() == 'true',
      },
      validationStatus: errors.isNotEmpty
          ? QRValidationStatus.invalid
          : (warnings.isNotEmpty ? QRValidationStatus.warning : QRValidationStatus.valid),
      errors: errors,
      warnings: warnings,
    );
  }

  // ----------------------------------------------------------------- vCard
  static List<String> _unfold(String s) {
    final lines = s.split(RegExp(r'\r\n|\n|\r'));
    final out = <String>[];
    for (final l in lines) {
      if ((l.startsWith(' ') || l.startsWith('\t')) && out.isNotEmpty) {
        out[out.length - 1] += l.substring(1);
      } else {
        out.add(l);
      }
    }
    return out;
  }

  /// Returns (name, params, value) of a content line.
  static (String, String, String)? _prop(String line) {
    final colon = line.indexOf(':');
    if (colon <= 0) return null;
    var left = line.substring(0, colon);
    final value = line.substring(colon + 1);
    var params = '';
    final semi = left.indexOf(';');
    if (semi >= 0) {
      params = left.substring(semi + 1);
      left = left.substring(0, semi);
    }
    final dot = left.indexOf('.');
    if (dot >= 0) left = left.substring(dot + 1);
    return (left.toUpperCase(), params, value);
  }

  static String _icalUnescape(String v) => v
      .replaceAll(r'\n', '\n')
      .replaceAll(r'\N', '\n')
      .replaceAll(r'\,', ',')
      .replaceAll(r'\;', ';')
      .replaceAll(r'\\', r'\');

  static ParsedQR _vcard(String raw, String s) {
    String? fn;
    String? n;
    String? org;
    String? title;
    String? url;
    String? note;
    final phones = <String>[];
    final emails = <String>[];
    final addresses = <String>[];
    for (final line in _unfold(s)) {
      final p = _prop(line);
      if (p == null) continue;
      final v = _icalUnescape(p.$3);
      switch (p.$1) {
        case 'FN':
          fn = v;
        case 'N':
          final f = p.$3.split(';').map(_icalUnescape).toList();
          n = [if (f.length > 3) f[3], if (f.length > 1) f[1], f[0], if (f.length > 4) f[4]]
              .where((e) => e.isNotEmpty)
              .join(' ');
        case 'ORG':
          org = v.replaceAll(';', ' ').trim();
        case 'TITLE':
          title = v;
        case 'TEL':
          phones.add(v);
        case 'EMAIL':
          emails.add(v);
        case 'ADR':
          addresses.add(p.$3.split(';').map(_icalUnescape).where((e) => e.isNotEmpty).join(', '));
        case 'URL':
          url = v;
        case 'NOTE':
          note = v;
      }
    }
    final name = (fn != null && fn.isNotEmpty) ? fn : (n ?? '');
    final errors = <String>[];
    final warnings = <String>[];
    if (name.isEmpty) errors.add('Contact has no name.');
    if (!s.toUpperCase().contains('END:VCARD')) warnings.add('vCard is missing END:VCARD.');
    for (final e in emails) {
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(e)) {
        warnings.add('Email "$e" looks malformed.');
      }
    }
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.contact,
      title: name.isEmpty ? 'Contact' : name,
      description: [if (org != null && org.isNotEmpty) org, if (phones.isNotEmpty) phones.first]
          .join(' · '),
      structuredData: {
        'name': name,
        'phones': phones,
        'emails': emails,
        'organization': org,
        'jobTitle': title,
        'addresses': addresses,
        'website': url,
        'note': note,
      },
      validationStatus: errors.isNotEmpty
          ? QRValidationStatus.invalid
          : (warnings.isNotEmpty ? QRValidationStatus.warning : QRValidationStatus.valid),
      errors: errors,
      warnings: warnings,
    );
  }

  static ParsedQR _mecard(String raw, String s) {
    final body = s.substring(7);
    final map = <String, List<String>>{};
    for (final part in splitUnescaped(body, ';')) {
      final i = part.indexOf(':');
      if (i <= 0) continue;
      map.putIfAbsent(part.substring(0, i).toUpperCase(), () => []).add(
            unescapeBackslash(part.substring(i + 1)),
          );
    }
    final nameRaw = map['N']?.first ?? '';
    final nameParts = nameRaw.split(',');
    final name = nameParts.reversed.where((e) => e.isNotEmpty).join(' ');
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.contact,
      title: name.isEmpty ? 'Contact' : name,
      description: map['TEL']?.first ?? '',
      structuredData: {
        'name': name,
        'phones': map['TEL'] ?? const <String>[],
        'emails': map['EMAIL'] ?? const <String>[],
        'organization': map['ORG']?.first,
        'addresses': map['ADR'] ?? const <String>[],
        'website': map['URL']?.first,
        'note': map['NOTE']?.first,
      },
      validationStatus: name.isEmpty ? QRValidationStatus.invalid : QRValidationStatus.valid,
      errors: name.isEmpty ? const ['Contact has no name.'] : const [],
    );
  }

  // ----------------------------------------------------------------- event
  static DateTime? _icalDate(String v) {
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$').firstMatch(v.trim());
    if (m == null) return null;
    int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
    if (m.group(4) == null) return DateTime(g(1), g(2), g(3));
    return m.group(7) == null
        ? DateTime(g(1), g(2), g(3), g(4), g(5), g(6))
        : DateTime.utc(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  static ParsedQR _event(String raw, String s) {
    String? summary;
    String? desc;
    String? loc;
    DateTime? start;
    DateTime? end;
    var allDay = false;
    for (final line in _unfold(s)) {
      final p = _prop(line);
      if (p == null) continue;
      switch (p.$1) {
        case 'SUMMARY':
          summary = _icalUnescape(p.$3);
        case 'DESCRIPTION':
          desc = _icalUnescape(p.$3);
        case 'LOCATION':
          loc = _icalUnescape(p.$3);
        case 'DTSTART':
          start = _icalDate(p.$3);
          allDay = p.$2.toUpperCase().contains('VALUE=DATE') && !p.$3.contains('T');
        case 'DTEND':
          end = _icalDate(p.$3);
      }
    }
    final errors = <String>[];
    final warnings = <String>[];
    if (summary == null || summary.isEmpty) errors.add('Event has no title (SUMMARY).');
    if (start == null) errors.add('Event has no valid start date.');
    if (start != null && end != null && end.isBefore(start)) {
      warnings.add('Event ends before it starts.');
    }
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.event,
      title: summary ?? 'Calendar Event',
      description: start?.toLocal().toString() ?? '',
      structuredData: {
        'title': summary,
        'description': desc,
        'location': loc,
        'start': start?.toIso8601String(),
        'end': end?.toIso8601String(),
        'allDay': allDay,
      },
      validationStatus: errors.isNotEmpty
          ? QRValidationStatus.invalid
          : (warnings.isNotEmpty ? QRValidationStatus.warning : QRValidationStatus.valid),
      errors: errors,
      warnings: warnings,
    );
  }

  // ----------------------------------------------------------- mailto / tel
  static final RegExp _emailRe = RegExp(r'^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]{2,}$');
  static final RegExp _phoneRe = RegExp(r'^\+?[0-9][0-9\s().\-]{2,19}$');

  static ParsedQR _email(String raw, String s) {
    final rest = s.substring(7);
    final q = rest.indexOf('?');
    final addr = safeDecode(q < 0 ? rest : rest.substring(0, q));
    final params = parseQuery(q < 0 ? '' : rest.substring(q + 1));
    final errors = <String>[];
    final addrs = addr.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (addrs.isEmpty || addrs.any((a) => !_emailRe.hasMatch(a))) {
      errors.add('Invalid email address.');
    }
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.email,
      title: addr.isEmpty ? 'Email' : addr,
      description: params['subject'] ?? 'Compose an email',
      structuredData: {
        'address': addr,
        'subject': params['subject'],
        'body': params['body'],
        'cc': params['cc'],
      },
      validationStatus: errors.isEmpty ? QRValidationStatus.valid : QRValidationStatus.invalid,
      errors: errors,
    );
  }

  static ParsedQR _phone(String raw, String s) {
    final n = safeDecode(s.substring(4)).trim();
    final ok = _phoneRe.hasMatch(n);
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.phone,
      title: n,
      description: 'Phone number',
      structuredData: {'number': n},
      validationStatus: ok ? QRValidationStatus.valid : QRValidationStatus.invalid,
      errors: ok ? const [] : const ['Invalid phone number.'],
    );
  }

  static ParsedQR _sms(String raw, String s) {
    final colon = s.indexOf(':');
    final scheme = s.substring(0, colon).toLowerCase();
    var rest = s.substring(colon + 1);
    String number;
    String? body;
    if (scheme == 'smsto') {
      final i = rest.indexOf(':');
      number = i < 0 ? rest : rest.substring(0, i);
      body = i < 0 ? null : rest.substring(i + 1);
    } else {
      final q = rest.indexOf('?');
      number = q < 0 ? rest : rest.substring(0, q);
      body = parseQuery(q < 0 ? '' : rest.substring(q + 1))['body'];
      rest = '';
    }
    number = safeDecode(number).trim();
    final ok = _phoneRe.hasMatch(number);
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.sms,
      title: number,
      description: body ?? 'SMS',
      structuredData: {'number': number, 'message': body},
      validationStatus: ok ? QRValidationStatus.valid : QRValidationStatus.invalid,
      errors: ok ? const [] : const ['Invalid phone number.'],
    );
  }

  // ------------------------------------------------------------------- geo
  static ParsedQR _geo(String raw, String s) {
    final rest = s.substring(4);
    final q = rest.indexOf('?');
    final coords = (q < 0 ? rest : rest.substring(0, q)).split(';').first.split(',');
    final lat = coords.isNotEmpty ? double.tryParse(coords[0]) : null;
    final lng = coords.length > 1 ? double.tryParse(coords[1]) : null;
    String? name;
    if (q >= 0) {
      final qv = parseQuery(rest.substring(q + 1))['q'];
      final m = qv == null ? null : RegExp(r'\((.*)\)\s*$').firstMatch(qv);
      name = m?.group(1);
    }
    final errors = <String>[];
    if (lat == null || lng == null) {
      errors.add('Coordinates are missing or not numeric.');
    } else {
      if (lat < -90 || lat > 90) errors.add('Latitude out of range.');
      if (lng < -180 || lng > 180) errors.add('Longitude out of range.');
    }
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.location,
      title: name ?? 'Location',
      description: lat == null || lng == null ? '' : '$lat, $lng',
      structuredData: {'latitude': lat, 'longitude': lng, 'name': name},
      validationStatus: errors.isEmpty ? QRValidationStatus.valid : QRValidationStatus.invalid,
      errors: errors,
    );
  }

  // ------------------------------------------------------------------- UPI
  static ParsedQR _upi(String raw, String s) {
    final uri = Uri.tryParse(s);
    final q = s.indexOf('?');
    final params = parseQuery(q < 0 ? '' : s.substring(q + 1));
    final errors = <String>[];
    final warnings = <String>[];
    final pa = params['pa'] ?? '';
    final pn = params['pn'];
    final am = params['am'];
    final cu = params['cu'];
    if (uri == null || !(uri.host == 'pay' || uri.path.contains('pay'))) {
      errors.add('Only upi://pay links are supported.');
    }
    if (!RegExp(r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$').hasMatch(pa)) {
      errors.add('Missing or invalid payee UPI ID (pa).');
    }
    if (am != null) {
      final v = double.tryParse(am);
      if (v == null || v <= 0) {
        errors.add('Amount (am) must be a positive number.');
      } else if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(am)) {
        warnings.add('Amount should have at most two decimals.');
      }
    }
    if (cu != null && cu.toUpperCase() != 'INR') errors.add('UPI only supports INR (cu=INR).');
    if (pn == null || pn.isEmpty) warnings.add('Payee name (pn) is missing.');
    warnings.add('UPI works only in India; always verify the payee before paying.');
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.upi,
      title: (pn != null && pn.isNotEmpty) ? pn : (pa.isEmpty ? 'UPI Payment' : pa),
      description: am == null ? 'UPI payment request' : 'Pay ₹$am',
      structuredData: {
        'upiId': pa,
        'payeeName': pn,
        'amount': am,
        'currency': cu ?? 'INR',
        'note': params['tn'],
      },
      validationStatus: errors.isNotEmpty
          ? QRValidationStatus.invalid
          : (warnings.length > 1 ? QRValidationStatus.warning : QRValidationStatus.valid),
      errors: errors,
      warnings: warnings,
    );
  }

  // -------------------------------------------------------------- WhatsApp
  static ParsedQR _whatsapp(String raw, String s) {
    final uri = Uri.tryParse(s);
    String? phone;
    String? text;
    if (uri != null) {
      final params = parseQuery(uri.query);
      phone = uri.host == 'wa.me'
          ? uri.pathSegments.firstOrNull
          : params['phone'];
      text = params['text'];
    }
    final digits = (phone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    final ok = digits.length >= 6 && digits.length <= 15;
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.whatsapp,
      title: ok ? '+$digits' : 'WhatsApp',
      description: text ?? 'Open WhatsApp chat',
      structuredData: {'phone': digits, 'message': text},
      validationStatus: ok ? QRValidationStatus.valid : QRValidationStatus.invalid,
      errors: ok ? const [] : const ['Missing or invalid phone number.'],
    );
  }

  // ------------------------------------------------------------- deep link
  static ParsedQR _deepLink(String raw, String s) {
    final uri = Uri.tryParse(s);
    final scheme = schemeOf(s) ?? '';
    final bad = uri == null || RegExp(r'\s').hasMatch(s);
    return ParsedQR(
      rawValue: raw,
      type: QRContentType.deepLink,
      title: '$scheme link',
      description: 'Opens another app',
      structuredData: {'scheme': scheme, 'uri': s, 'host': uri?.host, 'path': uri?.path},
      validationStatus: bad ? QRValidationStatus.invalid : QRValidationStatus.warning,
      errors: bad ? const ['Malformed link.'] : const [],
      warnings: const ['App links can trigger actions in other apps; confirm before opening.'],
    );
  }
}
