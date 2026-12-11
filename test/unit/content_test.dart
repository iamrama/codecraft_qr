import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/payloads.dart';

Matcher invalid() => throwsA(isA<QRException>().having((e) => e.code, 'code', QRErrorCode.invalidContent));

void main() {
  group('QRContent', () {
    test('url adds https and keeps host as title', () {
      final c = QRContent.url('iamrama.co.in/path');
      expect(c.payload, 'https://iamrama.co.in/path');
      expect(c.title, 'iamrama.co.in');
    });

    test('url rejects dangerous schemes and junk', () {
      expect(() => QRContent.url('javascript:alert(1)'), invalid());
      expect(() => QRContent.url('data:text/html,hi'), invalid());
      expect(() => QRContent.url('file:///etc/passwd'), invalid());
      expect(() => QRContent.url(''), invalid());
      expect(() => QRContent.url('http://'), invalid());
    });

    test('wifi payload is escaped', () {
      final c = wifi();
      expect(c.payload, startsWith('WIFI:T:WPA;'));
      expect(c.payload, contains(r'S:My\;Net\:\"work\";'));
      expect(c.payload, contains(r'P:p@ss\;w\\ord\,1;'));
      expect(c.payload, endsWith(';;'));
    });

    test('wifi validation', () {
      expect(() => QRContent.wifi(ssid: '', password: '12345678'), invalid());
      expect(() => QRContent.wifi(ssid: 'x', password: 'short'), invalid());
      expect(() => QRContent.wifi(ssid: 'x', password: ''), invalid());
      expect(QRContent.wifi(ssid: 'open', security: QRWifiSecurity.none).payload, 'WIFI:T:nopass;S:open;;');
      expect(QRContent.wifi(ssid: 'h', password: '12345678', hidden: true).payload, contains('H:true;'));
    });

    test('contact is a vCard 3.0', () {
      final p = vcard().payload;
      expect(p, startsWith('BEGIN:VCARD\r\nVERSION:3.0'));
      expect(p, contains('FN:Rama Krishnan'));
      expect(p, contains(r'ORG:CodeCraft\, Inc.'));
      expect(p, endsWith('END:VCARD'));
    });

    test('contact validation', () {
      expect(() => QRContent.contact(name: ''), invalid());
      expect(() => QRContent.contact(name: 'A', email: 'nope'), invalid());
    });

    test('email, phone, sms', () {
      expect(QRContent.email(address: 'a@b.co', subject: 'Hi there', body: 'x&y').payload,
          'mailto:a@b.co?subject=Hi%20there&body=x%26y');
      expect(QRContent.phone('+91 98765-43210').payload, 'tel:+919876543210');
      expect(QRContent.sms(number: '+1 555 0100', message: 'Hello').payload, 'sms:+15550100?body=Hello');
      expect(() => QRContent.email(address: 'bad'), invalid());
      expect(() => QRContent.phone('abc'), invalid());
    });

    test('location', () {
      expect(QRContent.location(latitude: 13.0827, longitude: 80.2707).payload, 'geo:13.0827,80.2707');
      expect(QRContent.location(latitude: 1, longitude: 2, name: 'HQ').payload, 'geo:1,2?q=1,2(HQ)');
      expect(() => QRContent.location(latitude: 91, longitude: 0), invalid());
      expect(() => QRContent.location(latitude: 0, longitude: 181), invalid());
    });

    test('event is a VCALENDAR with UTC times', () {
      final p = event().payload;
      expect(p, contains('BEGIN:VEVENT'));
      expect(p, contains('DTSTART:20270115T103000Z'));
      expect(p, contains('DTEND:20270115T120000Z'));
      expect(p, contains(r'SUMMARY:Launch\; party\, 🎉'));
      expect(p, contains(r'DESCRIPTION:Line one\nLine two'));
      expect(() => QRContent.event(title: 'x', start: DateTime(2027, 2), end: DateTime(2027, 1)), invalid());
    });

    test('upi', () {
      final c = upi();
      expect(c.payload, startsWith('upi://pay?pa=rama%40okbank&pn=Rama%20K&am=125.50&cu=INR&tn=Lunch'));
      expect(() => QRContent.upi(upiId: 'no-at-sign'), invalid());
      expect(() => QRContent.upi(upiId: 'a@b', amount: -1), invalid());
    });

    test('whatsapp', () {
      expect(QRContent.whatsapp(phone: '+91 98765 43210', message: 'Hi').payload, 'https://wa.me/919876543210?text=Hi');
      expect(() => QRContent.whatsapp(phone: '12'), invalid());
    });

    test('deep link', () {
      expect(QRContent.deepLink('myapp://item/42').payload, 'myapp://item/42');
      expect(() => QRContent.deepLink('javascript:1'), invalid());
      expect(() => QRContent.deepLink('nope'), invalid());
    });

    test('toString never leaks the payload', () {
      expect(wifi().toString(), isNot(contains('p@ss')));
    });
  });
}
