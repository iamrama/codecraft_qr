import 'dart:async';

import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scripted engine: lets tests push detections and states without a camera.
class FakeEngine implements QRScannerEngine {
  final detectionsCtl = StreamController<List<QRScanResult>>.broadcast();
  final stateNotifier = ValueNotifier(const QRScannerEngineState());
  int starts = 0;
  bool disposed = false;

  @override
  Stream<List<QRScanResult>> get detections => detectionsCtl.stream;
  @override
  ValueListenable<QRScannerEngineState> get state => stateNotifier;
  @override
  Widget buildPreview(BuildContext context, {Rect? scanWindow}) => const SizedBox();
  @override
  Future<void> start() async {
    starts++;
    stateNotifier.value = stateNotifier.value.copyWith(running: true, clearError: true);
  }

  @override
  Future<void> stop() async => stateNotifier.value = stateNotifier.value.copyWith(running: false);
  @override
  Future<void> setTorch(bool on) async => stateNotifier.value = stateNotifier.value.copyWith(torchOn: on);
  @override
  Future<void> switchCamera() async => stateNotifier.value = stateNotifier.value.copyWith(
        facing: stateNotifier.value.facing == QRCameraFacing.back ? QRCameraFacing.front : QRCameraFacing.back,
      );
  @override
  Future<void> setZoom(double zoom) async => stateNotifier.value = stateNotifier.value.copyWith(zoom: zoom);
  @override
  Future<void> dispose() async => disposed = true;

  void emit(String raw, {String format = 'qrCode'}) => detectionsCtl.add([QRScanResult(rawValue: raw, format: format)]);
}

Future<void> pump() => Future<void>.delayed(Duration.zero);

void main() {
  late FakeEngine engine;
  QRScannerController make(QRScanConfig config) => QRScannerController(config: config, engineFactory: (_) => engine);

  setUp(() => engine = FakeEngine());

  test('single mode: first result is delivered, then detection pauses', () async {
    final c = make(const QRScanConfig());
    final got = <QRScanResult>[];
    c.results.listen(got.add);
    engine.emit('https://a.com');
    engine.emit('https://b.com');
    await pump();
    expect(got.map((e) => e.rawValue), ['https://a.com']);
    expect(c.value.value.paused, isTrue);
    c.resume();
    engine.emit('https://b.com');
    await pump();
    expect(got.length, 2);
    await c.dispose();
    expect(engine.disposed, isTrue);
  });

  test('continuous mode prevents duplicates inside the interval only', () async {
    final c = make(const QRScanConfig(mode: QRScanMode.continuous, duplicateInterval: Duration(milliseconds: 80)));
    final got = <String>[];
    c.results.listen((r) => got.add(r.rawValue));
    engine.emit('A');
    engine.emit('A');
    engine.emit('B');
    await pump();
    expect(got, ['A', 'B']);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    engine.emit('A');
    await pump();
    expect(got, ['A', 'B', 'A']);
    expect(c.value.value.paused, isFalse);
    await c.dispose();
  });

  test('pause ignores detections, resume accepts them again', () async {
    final c = make(const QRScanConfig(mode: QRScanMode.continuous));
    final got = <String>[];
    c.results.listen((r) => got.add(r.rawValue));
    c.pause();
    engine.emit('X');
    await pump();
    expect(got, isEmpty);
    c.resume();
    engine.emit('X');
    await pump();
    expect(got, ['X']);
    await c.dispose();
  });

  test('non-QR barcodes are ignored unless detectBarcodes is on', () async {
    final c = make(const QRScanConfig(mode: QRScanMode.continuous));
    final c2Engine = engine;
    final got = <String>[];
    c.results.listen((r) => got.add(r.rawValue));
    c2Engine.emit('4006381333931', format: 'ean13');
    await pump();
    expect(got, isEmpty);
    await c.dispose();

    engine = FakeEngine();
    final c2 = make(const QRScanConfig(mode: QRScanMode.continuous, detectBarcodes: true));
    c2.results.listen((r) => got.add(r.rawValue));
    engine.emit('4006381333931', format: 'ean13');
    await pump();
    expect(got, ['4006381333931']);
    await c2.dispose();
  });

  test('results are parsed and onResult is called', () async {
    final c = make(const QRScanConfig(mode: QRScanMode.continuous));
    QRScanResult? seen;
    c.onResult = (r) => seen = r;
    engine.emit('WIFI:T:WPA;S:Home;P:12345678;;');
    await pump();
    expect(seen?.parsed.type, QRContentType.wifi);
    expect(c.value.value.scanCount, 1);
    await c.dispose();
  });

  test('flash, camera switch and zoom are forwarded', () async {
    final c = make(const QRScanConfig());
    await c.toggleFlash();
    expect(c.value.value.torchOn, isTrue);
    await c.switchCamera();
    expect(c.value.value.facing, QRCameraFacing.front);
    await c.setZoom(0.5);
    expect(c.value.value.zoom, 0.5);
    await c.dispose();
  });

  test('permission denied and camera unavailable surface as errors', () async {
    final c = make(const QRScanConfig());
    engine.stateNotifier.value = QRScannerEngineState(
      error: const QRException(QRErrorCode.cameraPermissionDenied, 'denied'),
    );
    expect(c.value.value.error?.code, QRErrorCode.cameraPermissionDenied);
    engine.stateNotifier.value = QRScannerEngineState(
      error: const QRException(QRErrorCode.cameraUnavailable, 'none'),
    );
    expect(c.value.value.error?.code, QRErrorCode.cameraUnavailable);
    await c.start();
    expect(c.value.value.error, isNull);
    await c.dispose();
  });
}
