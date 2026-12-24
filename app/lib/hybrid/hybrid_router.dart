import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../ai/model_provider.dart';
import 'on_device_channel.dart';

/// Dart counterpart of the native SDK's InferenceMode values.
enum HybridMode { preferOnDevice, onlyOnDevice, preferInCloud, onlyInCloud }

enum InferenceSource { onDevice, cloud }

class HybridResult {
  const HybridResult(this.text, this.source, this.elapsed);

  final String text;
  final InferenceSource source;
  final Duration elapsed;
}

/// Routes a request to the on-device model or to the cloud.
///
/// This class is not part of the SDK; it is one way to set up hybrid
/// inference in Flutter today. The rules are kept simple on purpose.
class HybridRouter {
  HybridRouter({
    required this.onDevice,
    required this.models,
    this.maxOnDeviceChars = 2000,
  });

  final OnDeviceChannel onDevice;
  final ModelProvider models;

  /// The on-device models accept about 4000 tokens per request (Gemini Nano:
  /// 4000, Apple Foundation Models: 4096). A rough
  /// character limit sends long requests straight to the cloud; tune it to
  /// your own measurements.
  final int maxOnDeviceChars;

  /// Android uses Gemini Nano through Firebase AI Logic; iOS uses Apple's
  /// on-device Foundation Models.
  static String get onDeviceModelName =>
      defaultTargetPlatform == TargetPlatform.iOS
      ? 'apple-foundation-model'
      : 'gemini-nano';

  /// The model that will run for the current mode and device status.
  Future<String> activeModelName({
    required HybridMode mode,
    HybridResult? lastResult,
  }) async {
    if (lastResult != null) {
      return lastResult.source == InferenceSource.onDevice
          ? onDeviceModelName
          : models.lightModelName;
    }
    final available = await onDevice.isAvailable();
    return switch (mode) {
      HybridMode.onlyOnDevice => onDeviceModelName,
      HybridMode.onlyInCloud ||
      HybridMode.preferInCloud => models.lightModelName,
      HybridMode.preferOnDevice =>
        available ? onDeviceModelName : models.lightModelName,
    };
  }

  Future<HybridResult> run(
    String prompt, {
    HybridMode mode = HybridMode.preferOnDevice,
  }) async {
    final sw = Stopwatch()..start();

    Future<HybridResult> cloud() async {
      final res = await models.model(light: true).generateContent([
        Content.text(prompt),
      ]);
      return HybridResult(res.text ?? '', InferenceSource.cloud, sw.elapsed);
    }

    Future<HybridResult> device() async {
      final text = await onDevice.generate(
        prompt,
        cloudModel: models.lightModelName,
      );
      return HybridResult(text, InferenceSource.onDevice, sw.elapsed);
    }

    switch (mode) {
      case HybridMode.onlyInCloud:
        return cloud();
      case HybridMode.onlyOnDevice:
        if (!await onDevice.isAvailable()) {
          throw StateError(
            'The on-device model is not available on this device. '
            'Android needs Gemini Nano; iOS needs iOS 26+ with Apple '
            'Intelligence turned on.',
          );
        }
        return device();
      case HybridMode.preferOnDevice:
        final isShort = prompt.length <= maxOnDeviceChars;
        if (isShort && await onDevice.isAvailable()) {
          try {
            return await device();
          } catch (_) {
            // Quota (BUSY) or model error: fall back to the cloud.
          }
        }
        return cloud();
      case HybridMode.preferInCloud:
        try {
          return await cloud();
        } catch (_) {
          return device(); // Offline: fall back to the on-device model.
        }
    }
  }
}
