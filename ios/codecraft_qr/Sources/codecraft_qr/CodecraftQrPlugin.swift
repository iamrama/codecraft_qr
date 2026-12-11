import Flutter
import UIKit

public class CodecraftQrPlugin: NSObject, FlutterPlugin, CodecraftQrPluginApi {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = CodecraftQrPlugin()
    CodecraftQrPluginApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  public func getPlatformVersion() throws -> String {
    return "iOS " + UIDevice.current.systemVersion
  }
}
