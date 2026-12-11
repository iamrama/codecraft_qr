import 'dart:io';

import 'package:archive/archive.dart';
import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QRBatchImport', () {
    test('csv with header, quoted commas, and a bad row', () {
      final r = QRBatchImport.fromCsv('name,payload\nA,https://a.com\n"B, Inc","https://b.com/x,y"\nC,\n');
      expect(r.items.map((e) => e.name), ['A', 'B, Inc']);
      expect(r.items[1].payload, 'https://b.com/x,y');
      expect(r.errors, isNotEmpty);
    });

    test('csv payload template', () {
      final r = QRBatchImport.fromCsv('id,sku\n1,AA\n2,BB\n', payloadTemplate: 'https://shop.example/p/{sku}');
      expect(r.items.map((e) => e.payload), ['https://shop.example/p/AA', 'https://shop.example/p/BB']);
    });

    test('json list of strings and objects', () {
      final r = QRBatchImport.fromJson('["one", {"name":"two","payload":"2"}, {"nothing":1}]');
      expect(r.items.length, 2);
      expect(r.errors.length, 1);
    });

    test('malformed json reports an error instead of throwing', () {
      final r = QRBatchImport.fromJson('{not json');
      expect(r.items, isEmpty);
      expect(r.errors, isNotEmpty);
    });

    test('plain lines', () {
      expect(QRBatchImport.fromLines('a\n\n b \nhttps://x.y/z').items.length, 3);
    });
  });

  testWidgets('generates a valid ZIP, reports real progress, and lists failures', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('cc_batch');
      final zip = '${dir.path}/out.zip';
      final items = [
        const QRBatchItem(payload: 'https://a.com', name: 'a'),
        const QRBatchItem(payload: 'https://b.com', name: 'b'),
        QRBatchItem(payload: 'x' * 5000, name: 'too big'),
        const QRBatchItem(payload: 'https://c.com', name: 'c'),
      ];
      final job = CodeCraftQR.batch(items, zipPath: zip, config: QRBatchConfig(
        export: const QRExportConfig(size: 256),
        verifyReadable: false,
      ));
      final events = <QRBatchProgress>[];
      job.progress.listen(events.add);
      final result = await job.result;
      expect(result.total, 4);
      expect(result.generated, 3);
      expect(result.errors.length, 1);
      expect(events.length, greaterThanOrEqualTo(4));
      expect(events.last.completed + events.last.failed, 4);

      final archive = ZipDecoder().decodeBytes(await File(zip).readAsBytes());
      final names = archive.files.map((f) => f.name).toList();
      expect(names.where((n) => n.endsWith('.png')).length, 3);
      expect(names, contains('errors.csv'));
      await dir.delete(recursive: true);
    });
  });

  testWidgets('cancel keeps a valid, partial ZIP', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('cc_batch');
      final zip = '${dir.path}/out.zip';
      final items = [for (var i = 0; i < 200; i++) QRBatchItem(payload: 'https://example.com/$i')];
      final job = CodeCraftQR.batch(items, zipPath: zip, config: const QRBatchConfig(export: QRExportConfig(size: 256)));
      job.progress.listen((p) {
        if (p.completed >= 3) job.cancel();
      });
      final result = await job.result;
      expect(result.cancelled, isTrue);
      expect(result.generated, lessThan(200));
      expect(() => ZipDecoder().decodeBytes(File(zip).readAsBytesSync()), returnsNormally);
      await dir.delete(recursive: true);
    });
  });

  test('wifi passwords are redacted in error reports', () async {
    final dir = await Directory.systemTemp.createTemp('cc_batch');
    final job = CodeCraftQR.batch(
      const [],
      zipPath: '${dir.path}/o.zip',
      importErrors: const [QRBatchError(index: 1, message: 'bad', payload: 'WIFI:T:WPA;S:Home;P:supersecret;;')],
    );
    final r = await job.result;
    final zip = ZipDecoder().decodeBytes(File('${dir.path}/o.zip').readAsBytesSync());
    final csv = String.fromCharCodes(zip.files.firstWhere((f) => f.name == 'errors.csv').content as List<int>);
    expect(csv, isNot(contains('supersecret')));
    expect(r.errors.length, 1);
    await dir.delete(recursive: true);
  });
}
