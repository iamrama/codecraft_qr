import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/payloads.dart';

void main() {
  group('QR encoding', () {
    test('smallest payload is version 1 (21x21)', () {
      final r = CodeCraftQR.generateSync('HELLO', style: const QRStyle(errorCorrection: QRErrorCorrection.low));
      expect(r.matrix.size, 21);
      expect(r.version, 1);
    });

    test('finder patterns are present', () {
      final m = CodeCraftQR.generateSync('HELLO').matrix;
      // top-left 7x7: outer ring dark, ring inside light, centre dark.
      for (var i = 0; i < 7; i++) {
        expect(m.isDark(0, i), isTrue);
        expect(m.isDark(6, i), isTrue);
        expect(m.isDark(i, 0), isTrue);
        expect(m.isDark(i, 6), isTrue);
      }
      expect(m.isDark(1, 1), isFalse);
      expect(m.isDark(3, 3), isTrue);
    });

    test('higher error correction never lowers the version', () {
      final data = 'A' * 120;
      var last = 0;
      for (final ec in QRErrorCorrection.values) {
        final v = CodeCraftQR.generateSync(data, style: QRStyle(errorCorrection: ec)).version;
        expect(v, greaterThanOrEqualTo(last));
        last = v;
      }
    });

    test('explicit version is honoured', () {
      final r = CodeCraftQR.generateSync('HELLO', version: 5);
      expect(r.version, 5);
      expect(r.matrix.size, 37);
    });

    test('numeric, alphanumeric and byte data all encode', () {
      for (final s in ['0123456789012345', 'HELLO WORLD 123', 'hello world']) {
        expect(CodeCraftQR.generateSync(s).matrix.size, greaterThanOrEqualTo(21));
      }
    });

    test('unicode / Tamil payloads encode', () {
      expect(CodeCraftQR.generateSync(tamil).matrix.size, greaterThan(21));
      expect(CodeCraftQR.generateSync(unicodeMix).matrix.size, greaterThan(21));
    });

    test('long URL encodes', () {
      expect(CodeCraftQR.generateSync(longUrl).version, greaterThan(5));
    });

    test('empty payload throws', () {
      expect(
        () => CodeCraftQR.generateSync(''),
        throwsA(isA<QRException>().having((e) => e.code, 'code', QRErrorCode.emptyPayload)),
      );
    });

    test('oversized payload throws payloadTooLarge', () {
      expect(
        () => CodeCraftQR.generateSync('x' * 4000, style: const QRStyle(errorCorrection: QRErrorCorrection.high)),
        throwsA(isA<QRException>().having((e) => e.code, 'code', QRErrorCode.payloadTooLarge)),
      );
    });

    test('invalid version throws', () {
      expect(() => CodeCraftQR.generateSync('x', version: 41), throwsA(isA<QRException>()));
    });

    test('matrix is deterministic and value-equal', () {
      expect(CodeCraftQR.generateSync('same').matrix, CodeCraftQR.generateSync('same').matrix);
      expect(CodeCraftQR.generateSync('a').matrix == CodeCraftQR.generateSync('b').matrix, isFalse);
    });
  });

  group('QRStyle', () {
    test('json round trip keeps design fields', () {
      const s = QRStyle.colorful;
      final back = QRStyle.fromJson(s.toJson());
      expect(back.shape, s.shape);
      expect(back.eyeShape, s.eyeShape);
      expect(back.gradient, s.gradient);
      expect(back.errorCorrection, s.errorCorrection);
      expect(back.foregroundColor, s.foregroundColor);
    });

    test('presets are all available', () {
      expect(QRStyle.presets.keys, containsAll(['Classic', 'Minimal', 'Modern', 'Rounded', 'Corporate', 'Colorful', 'Premium']));
    });

    test('copyWith can clear optional fields', () {
      final s = QRStyle.modern.copyWith(clearGradient: true);
      expect(s.gradient, isNull);
    });

    test('logo safe zone grows with error correction', () {
      expect(QRLogoSafeZone.recommendedMaxFraction(QRErrorCorrection.high),
          greaterThan(QRLogoSafeZone.recommendedMaxFraction(QRErrorCorrection.low)));
      expect(QRLogoSafeZone.recommendedLevel(0.36), QRErrorCorrection.high);
      expect(QRLogoSafeZone.recommendedLevel(0.1), QRErrorCorrection.low);
    });
  });
}
