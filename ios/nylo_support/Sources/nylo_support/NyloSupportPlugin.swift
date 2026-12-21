import Flutter
import UIKit

/// The Nylo Support plugin for iOS.
public class NyloSupportPlugin: NSObject, FlutterPlugin {
  private var screenPolicy: ScreenPolicyHandler?

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = NyloSupportPlugin()
    instance.screenPolicy = ScreenPolicyHandler(messenger: registrar.messenger())
    registrar.publish(instance)
  }
}
