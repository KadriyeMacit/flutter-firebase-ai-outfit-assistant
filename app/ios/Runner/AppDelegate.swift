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
    // Hybrid inference: on-device model channel (see OnDeviceChannel.swift).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "OnDeviceChannel") {
      OnDeviceChannel.register(with: registrar.messenger())
    }
  }
}
