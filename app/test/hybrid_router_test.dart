import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kombin_asistani/ai/model_provider.dart';
import 'package:kombin_asistani/hybrid/hybrid_router.dart';
import 'package:kombin_asistani/hybrid/on_device_channel.dart';

/// Stands in for the native channel so routing can be tested without a device.
class FakeOnDevice implements OnDeviceChannel {
  FakeOnDevice({required this.available});

  bool available;
  int generateCalls = 0;

  @override
  Future<String> status() async => available ? 'AVAILABLE' : 'UNAVAILABLE';

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> download() async {}

  @override
  Future<String> generate(
    String prompt, {
    required String cloudModel,
    String mode = 'ONLY_ON_DEVICE',
  }) async {
    generateCalls++;
    return 'on-device reply';
  }
}

/// A cloud that is always offline: any model call throws.
class OfflineModels implements ModelProvider {
  @override
  String get modelName => 'cloud-model';

  @override
  String get lightModelName => 'cloud-light-model';

  @override
  GenerativeModel model({
    Content? systemInstruction,
    GenerationConfig? generationConfig,
    bool light = false,
  }) => throw StateError('offline');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('HybridMode carries the same four modes as the native SDK', () {
    expect(HybridMode.values, hasLength(4));
  });

  group('HybridRouter', () {
    late FakeOnDevice onDevice;
    late HybridRouter router;

    setUp(() {
      onDevice = FakeOnDevice(available: true);
      router = HybridRouter(onDevice: onDevice, models: OfflineModels());
    });

    test('Device first runs on device when the model is available', () async {
      final r = await router.run('hi', mode: HybridMode.preferOnDevice);
      expect(r.source, InferenceSource.onDevice);
      expect(r.text, 'on-device reply');
    });

    test('Device first skips the device for long prompts', () async {
      final long = 'x' * (router.maxOnDeviceChars + 1);
      await expectLater(
        router.run(long, mode: HybridMode.preferOnDevice),
        throwsA(isA<StateError>()), // went to the (offline) cloud
      );
      expect(onDevice.generateCalls, 0);
    });

    test('Device first falls back to the cloud when unavailable', () async {
      onDevice.available = false;
      await expectLater(
        router.run('hi', mode: HybridMode.preferOnDevice),
        throwsA(isA<StateError>()), // went to the (offline) cloud
      );
      expect(onDevice.generateCalls, 0);
    });

    test('Cloud first falls back to the device when offline', () async {
      final r = await router.run('hi', mode: HybridMode.preferInCloud);
      expect(r.source, InferenceSource.onDevice);
    });

    test('Device only gives a clear error when unavailable', () async {
      onDevice.available = false;
      await expectLater(
        router.run('hi', mode: HybridMode.onlyOnDevice),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('on-device model is not available'),
          ),
        ),
      );
      expect(onDevice.generateCalls, 0);
    });

    test('Active model name follows mode and availability', () async {
      expect(
        await router.activeModelName(mode: HybridMode.preferOnDevice),
        HybridRouter.onDeviceModelName,
      );
      onDevice.available = false;
      expect(
        await router.activeModelName(mode: HybridMode.preferOnDevice),
        'cloud-light-model',
      );
      expect(
        await router.activeModelName(mode: HybridMode.onlyInCloud),
        'cloud-light-model',
      );
    });
  });
}
