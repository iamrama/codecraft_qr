import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:codecraft_qr_example/app/app.dart';
import 'package:codecraft_qr_example/app/app_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shell shows the five bottom tabs and the dashboard', (tester) async {
    final state = await AppState.load();
    await tester.pumpWidget(CodeCraftStudioApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));
    for (final label in ['Home', 'Create', 'Scan', 'History', 'Settings']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets('switching to Create shows content types from the real SDK', (tester) async {
    final state = await AppState.load();
    await tester.pumpWidget(CodeCraftStudioApp(state: state));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Create').last);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('URL'), findsWidgets);
    expect(find.text('Wi-Fi'), findsWidgets);
  });

  test('generator output used by the app is a real, decodable code', () async {
    final r = CodeCraftQR.generateSync('https://iamrama.co.in/');
    final v = await r.validate();
    expect(v.decoderVerified, isTrue);
  });
}
