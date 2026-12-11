/// Difficult payloads used by several tests.
library;

import 'package:codecraft_qr/codecraft_qr.dart';

final String longUrl =
    'https://example.com/path/to/a/resource?utm_source=newsletter&utm_medium=email&utm_campaign=${'x' * 300}&ref=abc123';

const String tamil = 'வணக்கம் தமிழ்நாடு – CodeCraft QR';
const String unicodeMix = 'Zażółć gęślą jaźń · 日本語 · 😀';

QRContent wifi() => QRContent.wifi(ssid: r'My;Net:"work"', password: r'p@ss;w\ord,1');

QRContent vcard() => QRContent.contact(
      name: 'Rama Krishnan',
      phone: '+91 98765 43210',
      email: 'rama@example.com',
      organization: 'CodeCraft, Inc.',
      address: '12 Main St, Chennai',
      website: 'https://iamrama.co.in/',
    );

QRContent upi() => QRContent.upi(upiId: 'rama@okbank', payeeName: 'Rama K', amount: 125.5, note: 'Lunch & tea');

QRContent event() => QRContent.event(
      title: 'Launch; party, 🎉',
      start: DateTime.utc(2027, 1, 15, 10, 30),
      end: DateTime.utc(2027, 1, 15, 12),
      location: 'Chennai',
      description: 'Line one\nLine two',
    );
