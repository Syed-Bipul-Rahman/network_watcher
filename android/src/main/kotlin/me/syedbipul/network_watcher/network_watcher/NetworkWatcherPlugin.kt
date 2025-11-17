package me.syedbipul.network_watcher.network_watcher

import android.content.Context
import android.net.ConnectivityManager
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** NetworkWatcherPlugin */
class NetworkWatcherPlugin : FlutterPlugin {

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private var connectivity: Connectivity? = null
    private var connectivityReceiver: ConnectivityBroadcastReceiver? = null
    private var methodCallHandler: CTMethodChannelHandler? = null

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val context = flutterPluginBinding.applicationContext

        // Initialize connectivity manager
        val connectivityManager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager

        if (connectivityManager == null) {
            // Handle case where ConnectivityManager is not available
            setupChannelsWithoutConnectivity(flutterPluginBinding)
            return
        }

        // Create connectivity instance
        connectivity = Connectivity(connectivityManager)

        // Setup method channel
        methodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, "network_watcher")
        methodCallHandler = CTMethodChannelHandler(connectivity!!)
        methodChannel.setMethodCallHandler(methodCallHandler)

        // Setup event channel for connectivity changes
        eventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "network_watcher/connectivity")
        connectivityReceiver = ConnectivityBroadcastReceiver(context, connectivity!!)
        eventChannel.setStreamHandler(connectivityReceiver)
    }

    private fun setupChannelsWithoutConnectivity(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        // Fallback method channel handler when connectivity manager is unavailable
        methodChannel = MethodChannel(flutterPluginBinding.binaryMessenger, "network_watcher")
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPlatformVersion" -> {
                    result.success("Android ${android.os.Build.VERSION.RELEASE}")
                }
                "check" -> {
                    result.error("UNAVAILABLE", "ConnectivityManager not available", null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }

        // Setup event channel but always return 'none'
        eventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "network_watcher/connectivity")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                events?.success(listOf("none"))
            }

            override fun onCancel(arguments: Any?) {
                // Nothing to cancel
            }
        })
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        // Clean up method channel
        if (::methodChannel.isInitialized) {
            methodChannel.setMethodCallHandler(null)
        }

        // Clean up event channel
        if (::eventChannel.isInitialized) {
            eventChannel.setStreamHandler(null)
        }

        // Clean up references
        connectivity = null
        connectivityReceiver = null
        methodCallHandler = null
    }
}
