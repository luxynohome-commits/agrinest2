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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AgrinesROLanguagePreferences") {
      let channel = FlutterMethodChannel(name: "agrinesro/ui_language", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        let defaults = UserDefaults.standard
        switch call.method {
        case "get":
          result(defaults.string(forKey: "agrinesro.ui.language") ?? "fa")
        case "set":
          guard let language = call.arguments as? String, language == "fa" || language == "en" else {
            result(FlutterError(code: "INVALID_LANGUAGE", message: "Unsupported interface language", details: nil))
            return
          }
          defaults.set(language, forKey: "agrinesro.ui.language")
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
