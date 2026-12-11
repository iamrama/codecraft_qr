import '../models/enums.dart';

/// Error thrown by CodeCraft QR.
class QRException implements Exception {
  /// Creates an exception.
  const QRException(this.code, this.message, {this.cause});

  /// Machine-readable reason.
  final QRErrorCode code;

  /// Human readable explanation (never contains payload secrets).
  final String message;

  /// Underlying error, if any.
  final Object? cause;

  @override
  String toString() => 'QRException(${code.name}): $message';
}
