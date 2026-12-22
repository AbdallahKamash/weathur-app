import Flutter
import UIKit
import WidgetKit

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
    FlutterMethodChannel(
      name: "weathur/widgets", binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { call, result in
      guard call.method == "save", let text = call.arguments as? String else {
        return result(FlutterMethodNotImplemented)
      }
      do {
        try WidgetStore.save(JSONDecoder().decode(WidgetData.self, from: Data(text.utf8)))
        if #available(iOS 14.0, *) { WidgetCenter.shared.reloadAllTimelines() }
        result(nil)
      } catch {
        // Not the error itself: it could quote the data, which holds the key.
        result(FlutterError(code: "save", message: "Could not save for widgets", details: nil))
      }
    }
  }
}
