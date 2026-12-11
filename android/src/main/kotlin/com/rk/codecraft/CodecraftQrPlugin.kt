package com.rk.codecraft

import io.flutter.embedding.engine.plugins.FlutterPlugin

/** CodecraftQrPlugin */
class CodecraftQrPlugin :
    FlutterPlugin,
    CodecraftQrPluginApi {
    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        CodecraftQrPluginApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun getPlatformVersion(): String = "Android ${android.os.Build.VERSION.RELEASE}"

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        CodecraftQrPluginApi.setUp(binding.binaryMessenger, null)
    }
}
