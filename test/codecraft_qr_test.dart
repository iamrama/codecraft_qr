// Replaces the scaffold's test. The real suites are in test/unit and test/widget.
import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('public API generates a code', () {
    expect(CodeCraftQR.generateSync('hello').matrix.size, 21);
  });
}
