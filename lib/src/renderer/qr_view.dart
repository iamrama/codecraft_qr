import 'package:flutter/widgets.dart';

import '../models/qr_matrix.dart';
import '../models/qr_result.dart';
import '../models/qr_style.dart';
import 'qr_painter.dart';

/// Displays a QR code. Always square; sized by its constraints or [size].
class QRView extends StatelessWidget {
  const QRView({super.key, required this.matrix, required this.style, this.size});

  /// Convenience constructor for a [QRResult].
  QRView.result(QRResult result, {Key? key, double? size})
      : this(key: key, matrix: result.matrix, style: result.style, size: size);

  final QRMatrix matrix;
  final QRStyle style;

  /// Fixed side length. Fills the available space when null.
  final double? size;

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(
      painter: QRPainter(matrix: matrix, style: style),
      isComplex: true,
      child: const SizedBox.expand(),
    );
    if (size != null) return SizedBox(width: size, height: size, child: paint);
    return AspectRatio(aspectRatio: 1, child: paint);
  }
}
