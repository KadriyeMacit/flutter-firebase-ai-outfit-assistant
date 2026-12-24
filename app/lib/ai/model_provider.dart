import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Reads model names from Remote Config. When a model is retired, it can be
/// changed from the console without releasing a new app version.
class ModelProvider {
  ModelProvider._(this._rc);

  final FirebaseRemoteConfig _rc;

  static Future<ModelProvider> create() async {
    final rc = FirebaseRemoteConfig.instance;
    await rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval:
            kDebugMode ? Duration.zero : const Duration(hours: 1),
      ),
    );
    await rc.setDefaults(const {
      'model_name': 'gemini-4-hydrogen',
      'light_model_name': 'gemini-3.5-flash-lite',
    });
    try {
      await rc.fetchAndActivate();
    } catch (_) {
      // If we are offline, continue with the default values.
    }
    return ModelProvider._(rc);
  }

  String get modelName => _rc.getString('model_name');
  String get lightModelName => _rc.getString('light_model_name');

  /// Standard App Check tokens. Limited-use tokens can stall on iOS when two
  /// requests ask for a token at the same time, which leaves labeling spinning.
  FirebaseAI get _ai => FirebaseAI.googleAI();

  GenerativeModel model({
    Content? systemInstruction,
    GenerationConfig? generationConfig,
    bool light = false,
  }) {
    return _ai.generativeModel(
      model: light ? lightModelName : modelName,
      systemInstruction: systemInstruction,
      generationConfig: generationConfig,
    );
  }
}
