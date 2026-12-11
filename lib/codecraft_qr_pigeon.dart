import 'package:flutter/foundation.dart';

import 'codecraft_qr_platform_interface.dart';
import 'src/messages.g.dart';

/// An implementation of [CodecraftQrPlatform] that uses Pigeon, for
/// non-web platforms.
class PigeonCodecraftQr extends CodecraftQrPlatform {
  /// Creates a new plugin implementation instance.
  PigeonCodecraftQr({@visibleForTesting CodecraftQrPluginApi? api})
    : _hostApi = api ?? CodecraftQrPluginApi();

  final CodecraftQrPluginApi _hostApi;

  @override
  Future<String?> getPlatformVersion() async {
    return _hostApi.getPlatformVersion();
  }
}
