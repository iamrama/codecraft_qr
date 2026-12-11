import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/foundation.dart';

/// State shared by Content → Design → Generated screens.
class CreateFlow extends ChangeNotifier {
  CreateFlow({
    required this.payload,
    required this.type,
    required this.title,
    required QRStyle style,
    this.summary = const {},
    this.historyId,
  }) : _style = style;

  /// Creates a flow from a validated content builder result.
  factory CreateFlow.fromContent(QRContent content, QRStyle style) => CreateFlow(
        payload: content.payload,
        type: content.type,
        title: content.title,
        style: style,
        summary: content.fields,
      );

  final String payload;
  final QRContentType type;
  final String title;
  final Map<String, String> summary;

  /// Set when an existing history entry is being edited.
  final String? historyId;
  QRStyle _style;

  QRStyle get style => _style;
  set style(QRStyle value) {
    _style = value;
    notifyListeners();
  }

  /// Current QR code. Encoding is synchronous, so this is safe in `build`.
  QRResult build() => CodeCraftQR.generateSync(payload, style: _style, title: title);
}
