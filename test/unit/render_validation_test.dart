import 'dart:ui' as ui;
import 'dart:ui' show Color;

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/payloads.dart';

/// These tests render the QR with the real painter and read the pixels back
/// with an independent decoder (pure-Dart ZXing). They fail if a design is not
/// actually scannable.
void main() {
  Future<ui.Image> tinyLogo() async {
    final rec = ui.PictureRecorder();
    ui.Canvas(rec).drawRect(const ui.Rect.fromLTWH(0, 0, 32, 32), ui.Paint()..color = const ui.Color(0xFF3488FF));
    return rec.endRecording().toImage(32, 32);
  }

  testWidgets('payloads decode back exactly (classic style)', (tester) async {
    await tester.runAsync(() async {
      final payloads = <String, String>{
        'short': 'https://iamrama.co.in/',
        'long url': longUrl,
        'tamil': tamil,
        'wifi': wifi().payload,
        'vcard': vcard().payload,
        'upi': upi().payload,
        'event': event().payload,
      };
      for (final e in payloads.entries) {
        final r = CodeCraftQR.generateSync(e.value, style: const QRStyle(errorCorrection: QRErrorCorrection.medium));
        final v = await r.validate();
        expect(v.decoderVerified, isTrue, reason: '${e.key}: ${v.failures.map((c) => c.message).join('; ')}');
        expect(v.decodedValue, e.value, reason: e.key);
      }
    });
  });

  testWidgets('designer presets stay readable', (tester) async {
    await tester.runAsync(() async {
      for (final name in ['Classic', 'Minimal', 'Modern', 'Rounded', 'Corporate', 'Premium']) {
        final r = CodeCraftQR.generateSync('https://iamrama.co.in/', style: QRStyle.presets[name]);
        final v = await r.validate();
        expect(v.decoderVerified, isTrue, reason: '$name: ${v.failures.map((c) => c.message).join('; ')}');
      }
    });
  });

  testWidgets('frames and a modest logo stay readable at level H', (tester) async {
    await tester.runAsync(() async {
      final logo = QRLogo(image: await tinyLogo(), sizeFraction: 0.2);
      for (final f in QRFrameStyle.values) {
        final style = QRStyle(
          errorCorrection: QRErrorCorrection.high,
          logo: logo,
          frame: QRFrame(style: f, caption: 'SCAN ME'),
        );
        final r = CodeCraftQR.generateSync('https://iamrama.co.in/', style: style);
        final v = await r.validate();
        expect(v.decoderVerified, isTrue, reason: '${f.name}: ${v.failures.map((c) => c.message).join('; ')}');
      }
    });
  });

  testWidgets('bad designs are reported, not hidden', (tester) async {
    await tester.runAsync(() async {
      // Low contrast.
      final low = CodeCraftQR.generateSync('hello', style: const QRStyle(
        foregroundColor: Color(0xFFCCCCCC),
        backgroundColor: Color(0xFFFFFFFF),
      ));
      final v1 = low.validateQuick();
      expect(v1.failures.map((c) => c.id), contains('contrast'));
      expect(v1.isScannable, isFalse);

      // Huge logo on level L.
      final logo = QRLogo(image: await tinyLogo(), sizeFraction: 0.35);
      final big = CodeCraftQR.generateSync('https://iamrama.co.in/', style: QRStyle(
        errorCorrection: QRErrorCorrection.low,
        logo: logo,
      ));
      final v2 = big.validateQuick();
      expect(v2.failures.map((c) => c.id), contains('logo'));
      expect(v2.suggestions, isNotEmpty);

      // Tiny quiet zone, inverted colours.
      final q = CodeCraftQR.generateSync('hello', style: const QRStyle(quietZoneModules: 1));
      expect(q.validateQuick().failures.map((c) => c.id), contains('quietZone'));
      final inv = CodeCraftQR.generateSync('hello', style: const QRStyle(
        foregroundColor: Color(0xFFFFFFFF),
        backgroundColor: Color(0xFF000000),
      ));
      expect(inv.validateQuick().warnings.map((c) => c.id), contains('colors'));
    });
  });

  testWidgets('resolution and module size checks respect configuration', (tester) async {
    final r = CodeCraftQR.generateSync(longUrl);
    final small = r.validateQuick(options: const QRValidationOptions(outputSize: 200, minResolution: 512));
    expect(small.checks.firstWhere((c) => c.id == 'resolution').status, isNot(QRCheckStatus.passed));
    expect(small.checks.firstWhere((c) => c.id == 'moduleSize').status, isNot(QRCheckStatus.passed));
    final ok = r.validateQuick(options: const QRValidationOptions(outputSize: 2048, minResolution: 512));
    expect(ok.checks.firstWhere((c) => c.id == 'resolution').status, QRCheckStatus.passed);
  });
}
