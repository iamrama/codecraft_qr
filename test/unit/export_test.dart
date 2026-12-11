import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:codecraft_qr/src/exporter/svg_builder.dart';
import 'package:codecraft_qr/src/exporter/zip_writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

void main() {
  final result = CodeCraftQR.generateSync('https://iamrama.co.in/', style: QRStyle.modern);

  testWidgets('PNG has valid signature and requested size', (tester) async {
    await tester.runAsync(() async {
      final png = await result.toPng(const QRExportConfig(size: 512));
      expect(png.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final w = (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19];
      expect(w, 512);
    });
  });

  testWidgets('transparent PNG decodes with alpha 0 in the corner', (tester) async {
    await tester.runAsync(() async {
      final png = await result.toPng(const QRExportConfig(size: 256, transparentBackground: true));
      final codec = await instantiate(png);
      expect(codec, 0);
    });
  });

  testWidgets('SVG is well-formed XML, safe, and sized as requested', (tester) async {
    await tester.runAsync(() async {
      for (final style in QRStyle.presets.values) {
        final r = CodeCraftQR.generateSync('hello world', style: style.copyWith(frame: const QRFrame(style: QRFrameStyle.scanMe)));
        final svg = await r.toSvg(const QRExportConfig(size: 600, margin: 20));
        final doc = XmlDocument.parse(svg);
        expect(doc.rootElement.name.local, 'svg');
        expect(doc.rootElement.getAttribute('width'), '600');
        expect(QRSvgBuilder.isSafe(svg), isTrue);
        expect(svg.toLowerCase(), isNot(contains('<script')));
      }
    });
  });

  test('SVG sanitiser escapes text and rejects active content', () {
    expect(QRSvgBuilder.escape('<a href="x">&\'</a>\u0000'), '&lt;a href=&quot;x&quot;&gt;&amp;&apos;&lt;/a&gt;');
    expect(QRSvgBuilder.isSafe('<svg><script>alert(1)</script></svg>'), isFalse);
    expect(QRSvgBuilder.isSafe('<svg onload="x()"></svg>'), isFalse);
    expect(QRSvgBuilder.isSafe('<svg><image href="https://evil/x.png"/></svg>'), isFalse);
    expect(QRSvgBuilder.isSafe('<svg><foreignObject/></svg>'), isFalse);
    expect(QRSvgBuilder.isSafe('<svg><image href="data:image/png;base64,AAAA"/></svg>'), isTrue);
  });

  testWidgets('hostile caption cannot break out of the SVG', (tester) async {
    await tester.runAsync(() async {
      final r = CodeCraftQR.generateSync('x', style: const QRStyle(
        frame: QRFrame(style: QRFrameStyle.caption, caption: '</text><script>alert(1)</script> onload=x'),
      ));
      final svg = await r.toSvg();
      XmlDocument.parse(svg);
      expect(QRSvgBuilder.isSafe(svg), isTrue);
      expect(svg, isNot(contains('<script')));
    });
  });

  testWidgets('PDF has a PDF header and EOF marker', (tester) async {
    await tester.runAsync(() async {
      final pdf = await result.toPdf(const QRExportConfig(printReady: true, printSizeMm: 40));
      expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');
      expect(ascii.decode(pdf.sublist(pdf.length - 8), allowInvalid: true), contains('%%EOF'));
    });
  });

  testWidgets('print-ready size follows mm and dpi', (tester) async {
    const c = QRExportConfig(printReady: true, printSizeMm: 50, dpi: 300);
    expect(c.pixelSize, 591);
  });

  testWidgets('saveToFile writes a file with the right extension', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('cc_qr_test');
      final f = await result.saveToFile(dir.path, const QRExportConfig(format: QRExportFormat.svg, fileName: 'my code'));
      expect(f.path.endsWith('my_code.svg'), isTrue);
      expect(await f.exists(), isTrue);
      await dir.delete(recursive: true);
    });
  });

  group('ZIP writer', () {
    test('produces an archive that a standard decoder reads back', () {
      final bytes = BytesBuilder();
      final zip = QRZipWriter(bytes.add)
        ..addFile('a.txt', utf8.encode('hello'))
        ..addFile('துணை/b.bin', List<int>.generate(1000, (i) => i % 251))
        ..finish();
      final archive = ZipDecoder().decodeBytes(bytes.toBytes());
      expect(archive.files.length, 2);
      expect(utf8.decode(archive.files[0].content as List<int>), 'hello');
      expect((archive.files[1].content as List<int>).length, 1000);
      expect(archive.files[1].name, 'துணை/b.bin');
      expect(zip, isNotNull);
    });

    test('CRC-32 matches the known check value', () {
      expect(QRZipWriter.crc32(utf8.encode('123456789')), 0xCBF43926);
    });
  });
}

/// Alpha byte of pixel (0,0) of the decoded PNG.
Future<int> instantiate(List<int> png) async {
  final codec = await ui.instantiateImageCodec(Uint8List.fromList(png));
  final img = (await codec.getNextFrame()).image;
  final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  return data!.getUint8(3);
}
