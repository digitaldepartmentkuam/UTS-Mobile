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
    let channel = FlutterMethodChannel(name: "uts.mobile/device_info", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { call, result in
      if call.method == "setProfilePrivacy" || call.method == "profilePrivacyFrameReady" {
        // Runner uses a single application scene.
        let scene = UIApplication.shared.connectedScenes.compactMap { $0.delegate as? SceneDelegate }.first
        if call.method == "setProfilePrivacy" {
          guard let enabled = call.arguments as? Bool else {
            result(FlutterError(code: "invalid_argument", message: "Expected a boolean", details: nil))
            return
          }
          scene?.setProfilePrivacy(enabled)
        } else {
          scene?.profilePrivacyFrameReady()
        }
        result(nil)
        return
      }
      guard call.method == "read" else { result(FlutterMethodNotImplemented); return }
      var systemInfo = utsname()
      uname(&systemInfo)
      let machine = withUnsafePointer(to: &systemInfo.machine) {
        $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
      }
      let info = Bundle.main.infoDictionary
      let version = info?["CFBundleShortVersionString"] as? String ?? ""
      let build = info?["CFBundleVersion"] as? String ?? ""
      result(["clientType": "iOS", "deviceModel": machine, "osVersion": "iOS \(UIDevice.current.systemVersion)", "appVersion": "\(version)+\(build)"])
    }
  }
}
