import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/payloads.dart';

void main() {
  group('QRParser.detectType', () {
    test('recognises every supported type', () {
      expect(QRParser.detectType('https://a.com'), QRContentType.url);
      expect(QRParser.detectType('WIFI:T:WPA;S:a;P:b;;'), QRContentType.wifi);
      expect(QRParser.detectType('BEGIN:VCARD\nFN:x\nEND:VCARD'), QRContentType.contact);
      expect(QRParser.detectType('MECARD:N:Doe,John;;'), QRContentType.contact);
      expect(QRParser.detectType('mailto:a@b.co'), QRContentType.email);
      expect(QRParser.detectType('tel:+1555'), QRContentType.phone);
      expect(QRParser.detectType('sms:+1555?body=x'), QRContentType.sms);
      expect(QRParser.detectType('SMSTO:+1555:hi'), QRContentType.sms);
      expect(QRParser.detectType('geo:1,2'), QRContentType.location);
      expect(QRParser.detectType('BEGIN:VCALENDAR\nEND:VCALENDAR'), QRContentType.event);
      expect(QRParser.detectType('upi://pay?pa=a@b'), QRContentType.upi);
      expect(QRParser.detectType('https://wa.me/919876543210'), QRContentType.whatsapp);
      expect(QRParser.detectType('myapp://x'), QRContentType.deepLink);
      expect(QRParser.detectType('just some text'), QRContentType.text);
      expect(QRParser.detectType('   '), QRContentType.unknown);
    });
  });

  group('round trip: builder → parser', () {
    test('wifi keeps special characters', () {
      final p = QRParser.parse(wifi().payload);
      expect(p.type, QRContentType.wifi);
      expect(p.structuredData['ssid'], r'My;Net:"work"');
      expect(p.structuredData['password'], r'p@ss;w\ord,1');
      expect(p.structuredData['security'], 'WPA/WPA2');
      expect(p.validationStatus, QRValidationStatus.valid);
    });

    test('vcard', () {
      final p = QRParser.parse(vcard().payload);
      expect(p.type, QRContentType.contact);
      expect(p.structuredData['name'], 'Rama Krishnan');
      expect((p.structuredData['phones'] as List).single, '+91 98765 43210');
      expect(p.structuredData['organization'], 'CodeCraft, Inc.');
      expect(p.validationStatus, QRValidationStatus.valid);
    });

    test('event', () {
      final p = QRParser.parse(event().payload);
      expect(p.type, QRContentType.event);
      expect(p.structuredData['title'], 'Launch; party, 🎉');
      expect(p.structuredData['description'], 'Line one\nLine two');
      expect(DateTime.parse(p.structuredData['start']! as String).toUtc(), DateTime.utc(2027, 1, 15, 10, 30));
    });

    test('upi', () {
      final p = QRParser.parse(upi().payload);
      expect(p.structuredData['upiId'], 'rama@okbank');
      expect(p.structuredData['payeeName'], 'Rama K');
      expect(p.structuredData['amount'], '125.50');
      expect(p.structuredData['note'], 'Lunch & tea');
    });

    test('email / sms / geo / whatsapp', () {
      final e = QRParser.parse(QRContent.email(address: 'a@b.co', subject: 'Hi there').payload);
      expect(e.structuredData['subject'], 'Hi there');
      final s = QRParser.parse(QRContent.sms(number: '+15550100', message: 'Yo').payload);
      expect(s.structuredData['message'], 'Yo');
      final g = QRParser.parse(QRContent.location(latitude: 1.5, longitude: -2.25, name: 'HQ').payload);
      expect(g.structuredData['latitude'], 1.5);
      expect(g.structuredData['name'], 'HQ');
      final w = QRParser.parse(QRContent.whatsapp(phone: '919876543210', message: 'Hi').payload);
      expect(w.structuredData['phone'], '919876543210');
    });
  });

  group('URL safety', () {
    test('dangerous schemes are invalid and never "safe"', () {
      for (final u in ['javascript:alert(1)', 'data:text/html,<b>x</b>', 'file:///etc/passwd', 'vbscript:x']) {
        final p = QRParser.parse(u);
        expect(p.validationStatus, QRValidationStatus.invalid, reason: u);
        expect(p.errors, isNotEmpty);
      }
    });

    test('plain http, shorteners, userinfo, IP hosts and punycode warn', () {
      expect(QRParser.parse('http://example.com').warnings.join(), contains('not encrypted'));
      expect(QRParser.parse('https://bit.ly/abc').warnings.join(), contains('shortener'));
      expect(QRParser.parse('https://google.com@evil.example/').warnings.join(), contains('credentials'));
      expect(QRParser.parse('http://192.168.0.1/').warnings.join(), contains('IP'));
      expect(QRParser.parse('https://xn--pple-43d.com').warnings.join(), contains('punycode'));
    });

    test('a clean https URL is valid but still carries the syntax-only note', () {
      final p = QRParser.parse('https://iamrama.co.in/');
      expect(p.validationStatus, QRValidationStatus.valid);
      expect(p.structuredData['destination'], 'https://iamrama.co.in');
      expect(p.warnings.join(), contains('do not guarantee'));
    });

    test('malformed URL is invalid', () {
      expect(QRParser.parse('https://exa mple.com').validationStatus, QRValidationStatus.invalid);
    });
  });

  group('payload validation', () {
    test('wifi without ssid is invalid', () {
      expect(QRParser.validate('WIFI:T:WPA;P:12345678;;').status, QRValidationStatus.invalid);
    });
    test('upi must be pay, with a valid id and INR', () {
      expect(QRParser.validate('upi://pay?pa=bad').status, QRValidationStatus.invalid);
      expect(QRParser.validate('upi://pay?pa=a@b&cu=USD').status, QRValidationStatus.invalid);
      expect(QRParser.validate('upi://pay?pa=ab@bank&pn=X&am=10').isValid, isTrue);
    });
    test('geo range', () {
      expect(QRParser.validate('geo:95,10').status, QRValidationStatus.invalid);
    });
    test('toString does not expose secrets', () {
      expect(QRParser.parse(wifi().payload).toString(), isNot(contains('p@ss')));
    });
  });
}
