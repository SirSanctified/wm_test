import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let platformInfo = FlutterMethodChannel(
      name: "wm_test/platform_info",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    platformInfo.setMethodCallHandler { call, result in
      guard call.method == "describe" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let device = UIDevice.current
      var info: [String: Any] = [
        "model": device.model,
        "os": device.systemName,
        "osVersion": device.systemVersion,
      ]
      if let version = Bundle.main.object(
        forInfoDictionaryKey: "CFBundleShortVersionString") as? String {
        info["appVersion"] = version
      }
      result(info)
    }
  }
}
