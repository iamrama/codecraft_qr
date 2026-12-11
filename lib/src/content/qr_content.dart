import 'package:flutter/foundation.dart';

import '../core/uri_safety.dart';
import '../exceptions/qr_exception.dart';
import '../models/enums.dart';

/// A validated, typed QR payload.
///
/// Every factory validates its input and throws a [QRException] with code
/// [QRErrorCode.invalidContent] when the data cannot form a valid payload.
@immutable
class QRContent {
  const QRContent._(this.type, this.payload, this.title, this.fields);

  /// Semantic type.
  final QRContentType type;

  /// Text that is encoded in the QR code.
  final String payload;

  /// Suggested display title.
  final String title;

  /// Source fields (never includes derived data). Useful for edit forms.
  final Map<String, String> fields;

  static QRException _bad(String msg) => QRException(QRErrorCode.invalidContent, msg);

  // -------------------------------------------------------------- plain text
  /// Free text.
  factory QRContent.text(String text) {
    if (text.isEmpty) throw _bad('Text cannot be empty.');
    return QRContent._(QRContentType.text, text, 'Text', {'text': text});
  }

  // --------------------------------------------------------------------- URL
  /// Website link. A missing scheme becomes `https://`.
  /// Dangerous schemes (javascript:, data:, file: …) are rejected.
  factory QRContent.url(String url) {
    var u = url.trim();
    if (u.isEmpty) throw _bad('URL cannot be empty.');
    final scheme = schemeOf(u);
    if (scheme != null && kDangerousSchemes.contains(scheme)) {
      throw _bad('The "$scheme:" scheme is not allowed in web links.');
    }
    if (scheme == null) u = 'https://$u';
    final uri = Uri.tryParse(u);
    if (uri == null ||
        !(uri.scheme == 'http' || uri.scheme == 'https') ||
        uri.host.isEmpty ||
        RegExp(r'\s').hasMatch(u)) {
      throw _bad('Enter a valid http(s) URL.');
    }
    return QRContent._(QRContentType.url, u, uri.host, {'url': u});
  }

  // ------------------------------------------------------------------- Wi-Fi
  /// Wi-Fi network credentials (`WIFI:T:WPA;S:name;P:pass;;`).
  factory QRContent.wifi({
    required String ssid,
    String? password,
    QRWifiSecurity security = QRWifiSecurity.wpa,
    bool hidden = false,
  }) {
    if (ssid.isEmpty) throw _bad('Network name (SSID) is required.');
    if (ssid.length > 32) throw _bad('SSID can be at most 32 characters.');
    final pw = password ?? '';
    if (security != QRWifiSecurity.none) {
      if (pw.isEmpty) throw _bad('Password is required for secured networks.');
      if (security == QRWifiSecurity.wep) {
        if (![5, 13, 16, 29].contains(pw.length)) {
          throw _bad('WEP keys must be 5, 13, 16 or 29 characters.');
        }
      } else if (pw.length < 8 || pw.length > 63) {
        throw _bad('WPA passwords must be 8–63 characters.');
      }
    }
    String esc(String v) => v.replaceAllMapped(RegExp(r'([\;,:"])'), (m) => '\\${m[1]}');
    final t = switch (security) {
      QRWifiSecurity.wpa => 'WPA',
      QRWifiSecurity.wep => 'WEP',
      QRWifiSecurity.wpa3 => 'SAE',
      QRWifiSecurity.none => 'nopass',
    };
    final b = StringBuffer('WIFI:T:$t;S:${esc(ssid)};');
    if (security != QRWifiSecurity.none) b.write('P:${esc(pw)};');
    if (hidden) b.write('H:true;');
    b.write(';');
    // The password is intentionally NOT stored in `fields` for display titles,
    // but it is needed for edit forms, so it is kept here.
    return QRContent._(QRContentType.wifi, b.toString(), ssid, {
      'ssid': ssid,
      'password': pw,
      'security': security.name,
      'hidden': hidden.toString(),
    });
  }

  // ----------------------------------------------------------------- contact
  /// Contact card (vCard 3.0).
  factory QRContent.contact({
    required String name,
    String? phone,
    String? email,
    String? organization,
    String? jobTitle,
    String? address,
    String? website,
    String? note,
  }) {
    final n = name.trim();
    if (n.isEmpty) throw _bad('Name is required.');
    if (email != null && email.trim().isNotEmpty && !_emailRe.hasMatch(email.trim())) {
      throw _bad('Enter a valid email address.');
    }
    if (phone != null && phone.trim().isNotEmpty && !_phoneRe.hasMatch(phone.trim())) {
      throw _bad('Enter a valid phone number.');
    }
    if (website != null && website.trim().isNotEmpty) {
      final s = schemeOf(website);
      if (s != null && kDangerousSchemes.contains(s)) throw _bad('Website scheme not allowed.');
    }
    String esc(String v) => v
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll('\r\n', r'\n')
        .replaceAll('\n', r'\n');
    final parts = n.split(RegExp(r'\s+'));
    final family = parts.length > 1 ? parts.last : '';
    final given = parts.length > 1 ? parts.sublist(0, parts.length - 1).join(' ') : parts.first;
    final lines = <String>[
      'BEGIN:VCARD',
      'VERSION:3.0',
      'N:${esc(family)};${esc(given)};;;',
      'FN:${esc(n)}',
      if (_has(organization)) 'ORG:${esc(organization!.trim())}',
      if (_has(jobTitle)) 'TITLE:${esc(jobTitle!.trim())}',
      if (_has(phone)) 'TEL;TYPE=CELL:${phone!.trim()}',
      if (_has(email)) 'EMAIL:${email!.trim()}',
      if (_has(address)) 'ADR;TYPE=WORK:;;${esc(address!.trim())};;;;',
      if (_has(website)) 'URL:${website!.trim()}',
      if (_has(note)) 'NOTE:${esc(note!.trim())}',
      'END:VCARD',
    ];
    return QRContent._(QRContentType.contact, lines.join('\r\n'), n, {
      'name': n,
      if (_has(phone)) 'phone': phone!.trim(),
      if (_has(email)) 'email': email!.trim(),
      if (_has(organization)) 'organization': organization!.trim(),
      if (_has(jobTitle)) 'jobTitle': jobTitle!.trim(),
      if (_has(address)) 'address': address!.trim(),
      if (_has(website)) 'website': website!.trim(),
      if (_has(note)) 'note': note!.trim(),
    });
  }

  // ------------------------------------------------------------------- email
  /// `mailto:` link.
  factory QRContent.email({required String address, String? subject, String? body}) {
    final a = address.trim();
    if (!_emailRe.hasMatch(a)) throw _bad('Enter a valid email address.');
    final q = <String>[
      if (_has(subject)) 'subject=${Uri.encodeComponent(subject!)}',
      if (_has(body)) 'body=${Uri.encodeComponent(body!)}',
    ];
    final p = 'mailto:$a${q.isEmpty ? '' : '?${q.join('&')}'}';
    return QRContent._(QRContentType.email, p, a, {
      'address': a,
      if (_has(subject)) 'subject': subject!,
      if (_has(body)) 'body': body!,
    });
  }

  // ------------------------------------------------------------------- phone
  /// `tel:` link.
  factory QRContent.phone(String number) {
    final n = number.trim();
    if (!_phoneRe.hasMatch(n)) throw _bad('Enter a valid phone number.');
    return QRContent._(QRContentType.phone, 'tel:${_digits(n)}', n, {'number': n});
  }

  // --------------------------------------------------------------------- SMS
  /// `sms:` link (RFC 5724).
  factory QRContent.sms({required String number, String? message}) {
    final n = number.trim();
    if (!_phoneRe.hasMatch(n)) throw _bad('Enter a valid phone number.');
    final p = 'sms:${_digits(n)}${_has(message) ? '?body=${Uri.encodeComponent(message!)}' : ''}';
    return QRContent._(QRContentType.sms, p, n, {
      'number': n,
      if (_has(message)) 'message': message!,
    });
  }

  // ---------------------------------------------------------------- location
  /// `geo:` link.
  factory QRContent.location({
    required double latitude,
    required double longitude,
    String? name,
  }) {
    if (latitude.isNaN || latitude < -90 || latitude > 90) {
      throw _bad('Latitude must be between -90 and 90.');
    }
    if (longitude.isNaN || longitude < -180 || longitude > 180) {
      throw _bad('Longitude must be between -180 and 180.');
    }
    String f(double v) {
      var s = v.toStringAsFixed(6);
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
      return s == '-0' ? '0' : s;
    }

    final base = '${f(latitude)},${f(longitude)}';
    final p = _has(name) ? 'geo:$base?q=$base(${Uri.encodeComponent(name!.trim())})' : 'geo:$base';
    return QRContent._(QRContentType.location, p, _has(name) ? name!.trim() : base, {
      'latitude': f(latitude),
      'longitude': f(longitude),
      if (_has(name)) 'name': name!.trim(),
    });
  }

  // ------------------------------------------------------------------- event
  /// Calendar event (iCalendar VEVENT).
  factory QRContent.event({
    required String title,
    required DateTime start,
    DateTime? end,
    String? description,
    String? location,
    bool allDay = false,
  }) {
    if (title.trim().isEmpty) throw _bad('Event title is required.');
    if (end != null && end.isBefore(start)) throw _bad('End must not be before start.');
    String two(int v) => v.toString().padLeft(2, '0');
    String d(DateTime t) => '${t.year.toString().padLeft(4, '0')}${two(t.month)}${two(t.day)}';
    String dt(DateTime t) {
      final u = t.toUtc();
      return '${d(u)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
    }

    String esc(String v) => v
        .replaceAll(r'\', r'\\')
        .replaceAll(';', r'\;')
        .replaceAll(',', r'\,')
        .replaceAll('\r\n', r'\n')
        .replaceAll('\n', r'\n');
    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//CodeCraft QR//EN',
      'BEGIN:VEVENT',
      'SUMMARY:${esc(title.trim())}',
      if (allDay) 'DTSTART;VALUE=DATE:${d(start)}' else 'DTSTART:${dt(start)}',
      if (end != null)
        if (allDay) 'DTEND;VALUE=DATE:${d(end)}' else 'DTEND:${dt(end)}',
      if (_has(location)) 'LOCATION:${esc(location!.trim())}',
      if (_has(description)) 'DESCRIPTION:${esc(description!.trim())}',
      'END:VEVENT',
      'END:VCALENDAR',
    ];
    return QRContent._(QRContentType.event, lines.join('\r\n'), title.trim(), {
      'title': title.trim(),
      'start': start.toIso8601String(),
      if (end != null) 'end': end.toIso8601String(),
      'allDay': allDay.toString(),
      if (_has(location)) 'location': location!.trim(),
      if (_has(description)) 'description': description!.trim(),
    });
  }

  // --------------------------------------------------------------------- UPI
  /// UPI payment link (`upi://pay?...`).
  ///
  /// Regional limitation: UPI is an Indian payment system (NPCI). Only the
  /// `pa`, `pn`, `am`, `cu` and `tn` parameters are generated; currency is
  /// always INR. Payment apps may impose their own limits.
  factory QRContent.upi({
    required String upiId,
    String? payeeName,
    double? amount,
    String? note,
  }) {
    final id = upiId.trim();
    if (!upiIdRe.hasMatch(id)) throw _bad('Enter a valid UPI ID (e.g. name@bank).');
    if (amount != null && (amount.isNaN || amount <= 0 || amount > 100000000)) {
      throw _bad('Amount must be greater than zero.');
    }
    final q = <String>[
      'pa=${Uri.encodeComponent(id)}',
      if (_has(payeeName)) 'pn=${Uri.encodeComponent(payeeName!.trim())}',
      if (amount != null) 'am=${amount.toStringAsFixed(2)}',
      'cu=INR',
      if (_has(note)) 'tn=${Uri.encodeComponent(note!.trim())}',
    ];
    return QRContent._(
      QRContentType.upi,
      'upi://pay?${q.join('&')}',
      _has(payeeName) ? payeeName!.trim() : id,
      {
        'upiId': id,
        if (_has(payeeName)) 'payeeName': payeeName!.trim(),
        if (amount != null) 'amount': amount.toStringAsFixed(2),
        if (_has(note)) 'note': note!.trim(),
      },
    );
  }

  // ---------------------------------------------------------------- WhatsApp
  /// WhatsApp chat link (`https://wa.me/<number>?text=`). [phone] must include
  /// the country code.
  factory QRContent.whatsapp({required String phone, String? message}) {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 6 || digits.length > 15) {
      throw _bad('Enter the full number with country code.');
    }
    final p = 'https://wa.me/$digits${_has(message) ? '?text=${Uri.encodeComponent(message!)}' : ''}';
    return QRContent._(QRContentType.whatsapp, p, '+$digits', {
      'phone': phone.trim(),
      if (_has(message)) 'message': message!,
    });
  }

  // --------------------------------------------------------------- deep link
  /// App deep link such as `myapp://item/42`. Web-executing schemes are rejected.
  factory QRContent.deepLink(String uri) {
    final u = uri.trim();
    final scheme = schemeOf(u);
    if (scheme == null) throw _bad('Deep links need a scheme, e.g. myapp://path.');
    if (kDangerousSchemes.contains(scheme)) throw _bad('The "$scheme:" scheme is not allowed.');
    if (RegExp(r'\s').hasMatch(u) || Uri.tryParse(u) == null) throw _bad('Malformed link.');
    return QRContent._(QRContentType.deepLink, u, scheme, {'uri': u});
  }

  // ----------------------------------------------------------------- helpers
  /// Regular expression for UPI IDs (VPA).
  static final RegExp upiIdRe = RegExp(r'^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}$');
  static final RegExp _emailRe = RegExp(r'^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]{2,}$');
  static final RegExp _phoneRe = RegExp(r'^\+?[0-9][0-9\s().\-]{2,19}$');

  static bool _has(String? s) => s != null && s.trim().isNotEmpty;
  static String _digits(String s) {
    final plus = s.trim().startsWith('+') ? '+' : '';
    return '$plus${s.replaceAll(RegExp(r'[^0-9]'), '')}';
  }

  @override
  String toString() => 'QRContent(${type.name}, ${payload.length} chars)';
}
