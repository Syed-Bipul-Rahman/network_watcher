package me.syedbipul.network_watcher.network_watcher

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.annotation.RequiresApi
import io.flutter.plugin.common.EventChannel

class ConnectivityBroadcastReceiver(
    private val context: Context,
    private val connectivity: Connectivity
) : BroadcastReceiver(), EventChannel.StreamHandler {

    private var events: EventChannel.EventSink? = null
    private val mainHandler = Handler(Looper.getMainLooper())
    private var networkCallback: ConnectivityManager.NetworkCallback? = null
    private var isRegistered = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        this.events = events

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            registerNetworkCallback()
        } else {
            registerBroadcastReceiver()
        }

        // Send initial connectivity status
        sendEvent(connectivity.networkTypes)
    }

    override fun onCancel(arguments: Any?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            unregisterNetworkCallback()
        } else {
            unregisterBroadcastReceiver()
        }

        events = null
    }

    @RequiresApi(Build.VERSION_CODES.N)
    private fun registerNetworkCallback() {
        networkCallback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                super.onAvailable(network)
                sendEvent(connectivity.getCapabilitiesFromNetwork(network))
            }

            override fun onCapabilitiesChanged(
                network: Network,
                networkCapabilities: NetworkCapabilities
            ) {
                super.onCapabilitiesChanged(network, networkCapabilities)
                sendEvent(connectivity.getCapabilitiesList(networkCapabilities))
            }

            override fun onLost(network: Network) {
                super.onLost(network)
                // Add delay to allow the system to update network state
                sendCurrentStatusWithDelay()
            }
        }

        try {
            connectivity.connectivityManager.registerDefaultNetworkCallback(networkCallback!!)
        } catch (e: Exception) {
            sendError("Failed to register network callback: ${e.message}")
        }
    }

    @RequiresApi(Build.VERSION_CODES.N)
    private fun unregisterNetworkCallback() {
        networkCallback?.let { callback ->
            try {
                connectivity.connectivityManager.unregisterNetworkCallback(callback)
            } catch (e: Exception) {
                // Callback may not be registered
            }
            networkCallback = null
        }
    }

    @Suppress("DEPRECATION")
    private fun registerBroadcastReceiver() {
        if (!isRegistered) {
            try {
                context.registerReceiver(this, IntentFilter(CONNECTIVITY_ACTION))
                isRegistered = true
            } catch (e: Exception) {
                sendError("Failed to register broadcast receiver: ${e.message}")
            }
        }
    }

    private fun unregisterBroadcastReceiver() {
        if (isRegistered) {
            try {
                context.unregisterReceiver(this)
                isRegistered = false
            } catch (e: Exception) {
                // Receiver may not be registered
            }
        }
    }

    override fun onReceive(context: Context?, intent: Intent?) {
        events?.let {
            sendEvent(connectivity.networkTypes)
        }
    }

    private fun sendEvent(networkTypes: MutableList<String?>) {
        events?.let { sink ->
            mainHandler.post {
                try {
                    sink.success(networkTypes)
                } catch (e: Exception) {
                    // Stream may be closed
                }
            }
        }
    }

    private fun sendCurrentStatusWithDelay() {
        events?.let { sink ->
            mainHandler.postDelayed({
                try {
                    sink.success(connectivity.networkTypes)
                } catch (e: Exception) {
                    // Stream may be closed
                }
            }, 500)
        }
    }

    private fun sendError(message: String) {
        events?.let { sink ->
            mainHandler.post {
                try {
                    sink.error("CONNECTIVITY_ERROR", message, null)
                } catch (e: Exception) {
                    // Stream may be closed
                }
            }
        }
    }

    companion object {
        @Suppress("DEPRECATION")
        const val CONNECTIVITY_ACTION: String = "android.net.conn.CONNECTIVITY_CHANGE"
    }
}