import 'package:flutter/services.dart';

/// Platform channel to the on-device model. The firebase_ai Flutter plugin
/// does not offer hybrid mode, so we build the bridge ourselves:
/// - Android: Firebase AI Logic hybrid SDK with Gemini Nano
///   (android/.../MainActivity.kt).
/// - iOS: Apple Foundation Models (ios/Runner/OnDeviceChannel.swift).
class OnDeviceChannel {
  static const _channel = MethodChannel('outfit_assistant/on_device');

  /// AVAILABLE | DOWNLOADABLE | DOWNLOADING | UNAVAILABLE
  Future<String> status() async {
    try {
      return await _channel.invokeMethod<String>('status') ?? 'UNAVAILABLE';
    } on MissingPluginException {
      return 'UNAVAILABLE'; // web, desktop, or any platform without the channel
    } on PlatformException {
      return 'UNAVAILABLE';
    }
  }

  Future<bool> isAvailable() async => await status() == 'AVAILABLE';

  /// The SDK does not download the model on its own; the app starts the download.
  Future<void> download() => _channel.invokeMethod<void>('download');

  /// [mode]: ONLY_ON_DEVICE | PREFER_ON_DEVICE | PREFER_IN_CLOUD | ONLY_IN_CLOUD
  Future<String> generate(
    String prompt, {
    required String cloudModel,
    String mode = 'ONLY_ON_DEVICE',
  }) async {
    final text = await _channel.invokeMethod<String>('generate', {
      'prompt': prompt,
      'cloudModel': cloudModel,
      'mode': mode,
    });
    return text ?? '';
  }
}
