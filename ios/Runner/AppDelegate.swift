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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MyMovoAppIcon") {
      registerAppIconChannel(registrar.messenger())
    }
  }

  /// "mymovo/app_icon": `set` switches the home screen icon to one of the
  /// alternate icons named in the build setting
  /// ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES (nil = the main icon).
  /// Answers whether the icon is now the one asked for.
  private func registerAppIconChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "mymovo/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "set" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let name = call.arguments as? String
      let app = UIApplication.shared
      guard app.supportsAlternateIcons else {
        result(false)
        return
      }
      if app.alternateIconName == name {
        result(true)
        return
      }
      app.setAlternateIconName(name) { error in result(error == nil) }
    }
  }
}
