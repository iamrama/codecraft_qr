// Device test: flutter test integration_test --device-id <id>
// Camera permission, live scanning and gallery pick need a physical device or
// emulator with a camera and cannot run in `flutter test`.
import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generate → render → decode round trip on device', (tester) async {
    await CodeCraftQR.initialize();
    final payloads = [
      'https://iamrama.co.in/',
      'வணக்கம் தமிழ்நாடு',
      'WIFI:T:WPA;S:Home;P:12345678;;',
    ];
    for (final p in payloads) {
      final v = await CodeCraftQR.generateSync(p).validate();
      expect(v.decoderVerified, isTrue, reason: p);
      expect(v.decodedValue, p);
    }
  });

  testWidgets('history is stored locally and can be cleared', (tester) async {
    await CodeCraftQR.initialize();
    await CodeCraftQR.history.addGenerated(CodeCraftQR.generateSync('integration'));
    expect((await CodeCraftQR.getHistory()).isNotEmpty, isTrue);
    await CodeCraftQR.clearHistory();
    expect(await CodeCraftQR.getHistory(), isEmpty);
  });

  testWidgets('scanImage decodes a generated code from PNG bytes', (tester) async {
    final png = await CodeCraftQR.generateSync('from-gallery').toPng();
    final res = await CodeCraftQR.scanImage(QRImageSource.bytes(png));
    expect(res.single.rawValue, 'from-gallery');
  });
}
