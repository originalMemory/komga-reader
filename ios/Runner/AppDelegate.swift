import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
    private var originalBrightness: CGFloat?
    private var disabledIdleTimer = false

    func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
        GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
        let reader = FlutterMethodChannel(
            name: "komga/reader",
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )
        reader.setMethodCallHandler { [self] call, result in
            let app = UIApplication.shared
            let screen = app.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.screen
            switch call.method {
            case "screenBrightness":
                result(screen?.brightness)
            case "readingScreen":
                let options = call.arguments as! [String: Any]
                if options["awake"] as! Bool {
                    if !app.isIdleTimerDisabled {
                        app.isIdleTimerDisabled = true
                        disabledIdleTimer = true
                    }
                } else if disabledIdleTimer {
                    app.isIdleTimerDisabled = false
                    disabledIdleTimer = false
                }
                if let level = options["brightness"] as? Double {
                    if originalBrightness == nil { originalBrightness = screen?.brightness }
                    screen?.brightness = CGFloat(level)
                } else if let originalBrightness {
                    screen?.brightness = originalBrightness
                    self.originalBrightness = nil
                }
                result(nil)
            default:
                result(FlutterMethodNotImplemented)
            }
        }

        let channel = FlutterMethodChannel(
            name: "komga/window",
            binaryMessenger: engineBridge.applicationRegistrar.messenger()
        )
        channel.setMethodCallHandler { call, result in
            if call.method == "fontFamilies" {
                result(UIFont.familyNames)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
    }
}
