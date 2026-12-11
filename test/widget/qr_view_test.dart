import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) => Directionality(textDirection: TextDirection.ltr, child: Center(child: child));

  testWidgets('QRView renders at the requested size', (tester) async {
    final r = CodeCraftQR.generateSync('https://iamrama.co.in/', style: QRStyle.rounded);
    await tester.pumpWidget(host(QRView(matrix: r.matrix, style: r.style, size: 240)));
    expect(tester.getSize(find.byType(QRView)).width, 240);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('QRView repaints when the style changes', (tester) async {
    final m = CodeCraftQR.generateSync('hello').matrix;
    await tester.pumpWidget(host(QRView(matrix: m, style: QRStyle.classic, size: 200)));
    await tester.pumpWidget(host(QRView(matrix: m, style: QRStyle.colorful, size: 200)));
    expect(tester.takeException(), isNull);
  });

  testWidgets('every preset and frame paints without errors', (tester) async {
    final m = CodeCraftQR.generateSync('https://iamrama.co.in/').matrix;
    for (final s in QRStyle.presets.values) {
      for (final f in QRFrameStyle.values) {
        await tester.pumpWidget(host(QRView(matrix: m, style: s.copyWith(frame: QRFrame(style: f, caption: 'SCAN ME')), size: 220)));
        expect(tester.takeException(), isNull);
      }
    }
  });
}
