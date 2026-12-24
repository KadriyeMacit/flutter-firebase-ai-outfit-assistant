import Flutter
#if canImport(FoundationModels)
import FoundationModels
#endif

/// iOS side of the `outfit_assistant/on_device` platform channel.
///
/// Uses Apple's Foundation Models framework (iOS 26+, Apple Intelligence) for
/// on-device inference. Firebase iOS SDK 13 removed its interim hybrid API
/// (`HybridModel`), so the cloud fallback stays in Dart (HybridRouter), the
/// same as on Android. The method contract matches android/.../MainActivity.kt:
///
/// - `status`   -> AVAILABLE | DOWNLOADING | UNAVAILABLE
/// - `download` -> no-op: iOS downloads the model itself once Apple
///                 Intelligence is turned on; apps cannot start it.
/// - `generate` -> on-device text reply for `prompt`.
///
/// On devices without Apple Intelligence (or iOS < 26) `status` returns
/// UNAVAILABLE and the Dart router falls back to the cloud.
enum OnDeviceChannel {
  static let name = "outfit_assistant/on_device"

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "status":
        result(status())
      case "download":
        result(nil)
      case "generate":
        let args = call.arguments as? [String: Any]
        let prompt = args?["prompt"] as? String ?? ""
        Task { @MainActor in
          do {
            result(try await generate(prompt: prompt))
          } catch {
            result(
              FlutterError(
                code: "on_device_error",
                message: error.localizedDescription,
                details: nil
              )
            )
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  static func status() -> String {
    #if canImport(FoundationModels)
    if #available(iOS 26.0, *) {
      switch SystemLanguageModel.default.availability {
      case .available:
        return "AVAILABLE"
      case .unavailable(.modelNotReady):
        return "DOWNLOADING"
      case .unavailable:
        // deviceNotEligible, appleIntelligenceNotEnabled, or a new reason.
        return "UNAVAILABLE"
      }
    }
    #endif
    return "UNAVAILABLE"
  }

  static func generate(prompt: String) async throws -> String {
    #if canImport(FoundationModels)
    if #available(iOS 26.0, *) {
      guard SystemLanguageModel.default.isAvailable else {
        throw OnDeviceError.unavailable
      }
      let session = LanguageModelSession()
      let response = try await session.respond(to: prompt)
      return response.content
    }
    #endif
    throw OnDeviceError.unavailable
  }
}

enum OnDeviceError: LocalizedError {
  case unavailable

  var errorDescription: String? {
    "The on-device model is not available. It needs iOS 26+ with Apple Intelligence turned on."
  }
}
