import 'package:flutter/foundation.dart';

import 'enums.dart';

/// Structured interpretation of a QR payload.
@immutable
class ParsedQR {
  ParsedQR({
    required this.rawValue,
    required this.type,
    required this.title,
    required this.description,
    required Map<String, Object?> structuredData,
    required this.validationStatus,
    List<String> warnings = const [],
    List<String> errors = const [],
  })  : structuredData = Map.unmodifiable(structuredData),
        warnings = List.unmodifiable(warnings),
        errors = List.unmodifiable(errors);

  final String rawValue;
  final QRContentType type;
  final String title;
  final String description;

  /// Type specific fields, e.g. `ssid`, `password`, `host`, `phones`.
  final Map<String, Object?> structuredData;
  final QRValidationStatus validationStatus;

  /// Non-blocking concerns (e.g. plain HTTP, URL shortener).
  final List<String> warnings;

  /// Blocking problems (malformed or dangerous payload).
  final List<String> errors;

  /// Never includes secrets such as Wi-Fi passwords.
  @override
  String toString() => 'ParsedQR(${type.name}, ${validationStatus.name})';
}

/// Result of [QRParser.validate].
@immutable
class QRPayloadValidation {
  const QRPayloadValidation(this.status, this.errors, this.warnings);
  final QRValidationStatus status;
  final List<String> errors;
  final List<String> warnings;
  bool get isValid => status == QRValidationStatus.valid || status == QRValidationStatus.warning;
}
