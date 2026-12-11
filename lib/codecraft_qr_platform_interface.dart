import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'codecraft_qr_pigeon.dart';

abstract class CodecraftQrPlatform extends PlatformInterface {
  /// Constructs a CodecraftQrPlatform.
  CodecraftQrPlatform() : super(token: _token);

  static final Object _token = Object();

  static CodecraftQrPlatform _instance = PigeonCodecraftQr();

  /// The instance of [CodecraftQrPlatform] to use.
  ///
  /// Defaults to [PigeonCodecraftQr].
  static CodecraftQrPlatform get instance => _instance;

  /// Platform-specific implementations should set this with their own
  /// platform-specific class that extends [CodecraftQrPlatform] when
  /// they register themselves.
  static set instance(CodecraftQrPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  Future<String?> getPlatformVersion() {
    throw UnimplementedError('platformVersion() has not been implemented.');
  }
}
