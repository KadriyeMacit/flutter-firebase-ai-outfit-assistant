package com.kadriyemacit.kombin_asistani

import com.google.firebase.Firebase
import com.google.firebase.ai.*
import com.google.firebase.ai.type.*
// Explicit imports: OnDeviceModelStatus and DownloadStatus exist in both
// com.google.firebase.ai and com.google.firebase.ai.ondevice; a wildcard import is ambiguous.
// FirebaseAIOnDevice.checkStatus()/download() are deprecated (replaced by
// GenerativeModel.OnDeviceExtension), but still work in 16.0.0-beta09.
import com.google.firebase.ai.ondevice.DownloadStatus
import com.google.firebase.ai.ondevice.FirebaseAIOnDevice
import com.google.firebase.ai.ondevice.OnDeviceModelStatus
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/**
 * Platform channel that exposes the Firebase AI Logic hybrid SDK to Flutter.
 *
 * The hybrid / on-device API is experimental, so it needs an opt-in. Package
 * names can change between SDK versions, so the imports use wildcards (*);
 * if you get a build error, use the import your IDE suggests.
 */
@Suppress("DEPRECATION")
@OptIn(PublicPreviewAPI::class)
class MainActivity : FlutterActivity() {

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                scope.launch {
                    try {
                        result.success(handle(call))
                    } catch (e: NotImplementedError) {
                        result.notImplemented()
                    } catch (e: Exception) {
                        result.error("on_device_error", e.message, null)
                    }
                }
            }
    }

    private suspend fun handle(call: MethodCall): Any? = when (call.method) {
        "status" -> status()
        "download" -> {
            download()
            null
        }
        "generate" -> generate(
            prompt = call.argument<String>("prompt") ?: "",
            cloudModel = call.argument<String>("cloudModel") ?: "gemini-3.5-flash-lite",
            mode = call.argument<String>("mode") ?: "ONLY_ON_DEVICE",
        )
        else -> throw NotImplementedError()
    }

    private suspend fun status(): String = when (FirebaseAIOnDevice.checkStatus()) {
        OnDeviceModelStatus.AVAILABLE -> "AVAILABLE"
        OnDeviceModelStatus.DOWNLOADABLE -> "DOWNLOADABLE"
        OnDeviceModelStatus.DOWNLOADING -> "DOWNLOADING"
        else -> "UNAVAILABLE"
    }

    /** The SDK does not download the model on its own; waits until the download finishes. */
    private suspend fun download() {
        FirebaseAIOnDevice.download().collect { s ->
            if (s is DownloadStatus.DownloadFailed) {
                throw IllegalStateException("Model download failed: $s")
            }
        }
    }

    private suspend fun generate(prompt: String, cloudModel: String, mode: String): String {
        val inferenceMode = when (mode) {
            "PREFER_ON_DEVICE" -> InferenceMode.PREFER_ON_DEVICE
            "PREFER_IN_CLOUD" -> InferenceMode.PREFER_IN_CLOUD
            "ONLY_IN_CLOUD" -> InferenceMode.ONLY_IN_CLOUD
            else -> InferenceMode.ONLY_ON_DEVICE
        }
        val model = Firebase.ai(backend = GenerativeBackend.googleAI())
            .generativeModel(
                modelName = cloudModel,
                onDeviceConfig = OnDeviceConfig(mode = inferenceMode),
            )
        return model.generateContent(prompt).text ?: ""
    }

    override fun onDestroy() {
        scope.cancel()
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "outfit_assistant/on_device"
    }
}
