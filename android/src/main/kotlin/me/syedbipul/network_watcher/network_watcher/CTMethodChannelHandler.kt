package me.syedbipul.network_watcher.network_watcher

import androidx.annotation.NonNull
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class CTMethodChannelHandler(private val connectivity: Connectivity) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: MethodChannel.Result) {
        when (call.method) {
            "check" -> {
                try {
                    result.success(connectivity.networkTypes)
                } catch (e: Exception) {
                    result.error("CONNECTIVITY_ERROR", "Failed to check connectivity: ${e.message}", null)
                }
            }
            "getPlatformVersion" -> {
                result.success("Android ${android.os.Build.VERSION.RELEASE}")
            }
            else -> {
                result.notImplemented()
            }
        }
    }
}