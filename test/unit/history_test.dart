import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late QRHistoryManager h;
  setUp(() => h = QRHistoryManager(MemoryQRHistoryStore()));
  tearDown(() => h.dispose());

  QRResult gen(String s, [QRStyle? st]) => CodeCraftQR.generateSync(s, style: st);

  test('stores generated and scanned entries separately', () async {
    await h.addGenerated(gen('https://a.com'));
    await h.addScanned(QRScanResult(rawValue: 'hello'));
    expect((await h.list(kind: QRHistoryKind.generated)).length, 1);
    expect((await h.list(kind: QRHistoryKind.scanned)).length, 1);
    expect(await h.count(), 2);
  });

  test('newest first, search, type filter', () async {
    await h.addGenerated(gen('https://alpha.com'), title: 'Alpha');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    await h.addGenerated(gen('WIFI:T:WPA;S:Cafe;P:12345678;;'), title: 'Cafe');
    expect((await h.list()).first.title, 'Cafe');
    expect((await h.list(search: 'alp')).single.title, 'Alpha');
    expect((await h.list(type: QRContentType.wifi)).single.title, 'Cafe');
  });

  test('rename, favourite, tags, category, style, delete', () async {
    final e = (await h.addGenerated(gen('https://a.com')))!;
    await h.rename(e.id, 'Site');
    await h.setFavorite(e.id, true);
    await h.setTags(e.id, ['work', 'promo']);
    await h.setCategory(e.id, 'Marketing');
    await h.updateStyle(e.id, QRStyle.premium);
    final back = (await h.get(e.id))!;
    expect(back.title, 'Site');
    expect(back.isFavorite, isTrue);
    expect(back.tags, ['work', 'promo']);
    expect(back.category, 'Marketing');
    expect(back.style?.eyeColor, QRStyle.premium.eyeColor);
    expect((await h.list(favoritesOnly: true)).length, 1);
    expect((await h.list(tag: 'work')).length, 1);
    await h.delete(e.id);
    expect(await h.count(), 0);
  });

  test('disabled history stores nothing and returns nothing', () async {
    h.enabled = false;
    expect(await h.addGenerated(gen('x')), isNull);
    expect(await h.list(), isEmpty);
    h.enabled = true;
    expect(await h.count(), 0);
  });

  test('clear can target one kind and emits change events', () async {
    var events = 0;
    final sub = h.changes.listen((_) => events++);
    await h.addGenerated(gen('a'));
    await h.addScanned(QRScanResult(rawValue: 'b'));
    await h.clear(kind: QRHistoryKind.scanned);
    expect(await h.count(), 1);
    await h.clear();
    expect(await h.count(), 0);
    await Future<void>.delayed(Duration.zero);
    expect(events, greaterThanOrEqualTo(4));
    await sub.cancel();
  });
}
