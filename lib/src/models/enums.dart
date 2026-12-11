/// QR error-correction levels (ISO/IEC 18004).
enum QRErrorCorrection {
  /// ~7% of codewords can be restored.
  low('L', 0.07),

  /// ~15% of codewords can be restored.
  medium('M', 0.15),

  /// ~25% of codewords can be restored.
  quartile('Q', 0.25),

  /// ~30% of codewords can be restored.
  high('H', 0.30);

  const QRErrorCorrection(this.letter, this.recoverableFraction);

  /// Single letter used by the QR specification (L, M, Q, H).
  final String letter;

  /// Approximate share of the symbol that can be damaged or covered.
  final double recoverableFraction;
}

/// Shape used for data modules.
enum QRShape { square, rounded, dots, circular, custom }

/// Shape of the three finder patterns ("eyes").
enum QREyeShape { square, rounded, circle }

/// Decorative frame around the QR code.
enum QRFrameStyle { none, rounded, caption, scanMe, brand }

/// Kind of gradient.
enum QRGradientType { linear, radial }

/// Shape of the box behind a logo.
enum QRLogoShape { square, roundedSquare, circle }

/// Semantic type of a QR payload.
enum QRContentType {
  url,
  wifi,
  contact,
  email,
  phone,
  sms,
  location,
  event,
  upi,
  whatsapp,
  deepLink,
  text,
  unknown,
}

/// Result of validating a parsed payload.
enum QRValidationStatus { valid, warning, invalid, unknown }

/// Wi-Fi security types.
enum QRWifiSecurity { wpa, wep, wpa3, none }

/// Export formats.
enum QRExportFormat {
  png('png', 'image/png'),
  svg('svg', 'image/svg+xml'),
  pdf('pdf', 'application/pdf');

  const QRExportFormat(this.extension, this.mimeType);
  final String extension;
  final String mimeType;
}

/// Outcome of a single readability check.
enum QRCheckStatus { passed, warning, failed }

/// History entry kind.
enum QRHistoryKind { generated, scanned }

/// Scanner behaviour.
enum QRScanMode { single, continuous }

/// Camera lens.
enum QRCameraFacing { back, front }

/// Where a scan result came from.
enum QRScanSource { camera, image }

/// Machine-readable failure reasons for [QRException].
enum QRErrorCode {
  emptyPayload,
  payloadTooLarge,
  encodingFailed,
  invalidContent,
  exportFailed,
  scannerUnavailable,
  cameraPermissionDenied,
  cameraUnavailable,
  unsupportedImage,
  imageDecodeFailed,
  noCodeFound,
  storageError,
  batchFailed,
  cancelled,
}
