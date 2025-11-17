package me.syedbipul.network_watcher.network_watcher

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import androidx.annotation.NonNull
import androidx.annotation.RequiresApi

class Connectivity(val connectivityManager: ConnectivityManager) {

    val networkTypes: MutableList<String?>
        get() {
            return try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val network = connectivityManager.activeNetwork
                    getCapabilitiesFromNetwork(network)
                } else {
                    networkTypesLegacy
                }
            } catch (e: Exception) {
                mutableListOf(CONNECTIVITY_NONE)
            }
        }

    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    fun getCapabilitiesFromNetwork(network: Network?): MutableList<String?> {
        return try {
            val capabilities = connectivityManager.getNetworkCapabilities(network)
            getCapabilitiesList(capabilities)
        } catch (e: Exception) {
            mutableListOf(CONNECTIVITY_NONE)
        }
    }

    @NonNull
    @RequiresApi(Build.VERSION_CODES.LOLLIPOP)
    fun getCapabilitiesList(capabilities: NetworkCapabilities?): MutableList<String?> {
        val types: MutableList<String?> = ArrayList()

        if (capabilities == null) {
            types.add(CONNECTIVITY_NONE)
            return types
        }

        // Check for internet capability
        if (!capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
            types.add(CONNECTIVITY_NONE)
            return types
        }

        // Check all transport types
        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) ||
            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI_AWARE))
        ) {
            types.add(CONNECTIVITY_WIFI)
        }

        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)) {
            types.add(CONNECTIVITY_MOBILE)
        }

        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET)) {
            types.add(CONNECTIVITY_ETHERNET)
        }

        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN)) {
            types.add(CONNECTIVITY_VPN)
        }

        if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH)) {
            types.add(CONNECTIVITY_BLUETOOTH)
        }

        // If we have internet capability but no recognized transport type
        if (types.isEmpty() && capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
            types.add(CONNECTIVITY_OTHER)
        }

        // Fallback to none
        if (types.isEmpty()) {
            types.add(CONNECTIVITY_NONE)
        }

        return types
    }

    @get:Suppress("DEPRECATION")
    private val networkTypesLegacy: MutableList<String?>
        get() {
            val types: MutableList<String?> = ArrayList()

            return try {
                val info = connectivityManager.activeNetworkInfo

                if (info == null || !info.isConnected) {
                    types.add(CONNECTIVITY_NONE)
                    return types
                }

                when (info.type) {
                    ConnectivityManager.TYPE_BLUETOOTH -> types.add(CONNECTIVITY_BLUETOOTH)
                    ConnectivityManager.TYPE_ETHERNET -> types.add(CONNECTIVITY_ETHERNET)
                    ConnectivityManager.TYPE_WIFI, ConnectivityManager.TYPE_WIMAX -> {
                        types.add(CONNECTIVITY_WIFI)
                    }
                    ConnectivityManager.TYPE_VPN -> types.add(CONNECTIVITY_VPN)
                    ConnectivityManager.TYPE_MOBILE,
                    ConnectivityManager.TYPE_MOBILE_DUN,
                    ConnectivityManager.TYPE_MOBILE_HIPRI -> {
                        types.add(CONNECTIVITY_MOBILE)
                    }
                    else -> types.add(CONNECTIVITY_OTHER)
                }
                types
            } catch (e: Exception) {
                types.add(CONNECTIVITY_NONE)
                types
            }
        }

    companion object {
        const val CONNECTIVITY_NONE: String = "none"
        const val CONNECTIVITY_WIFI: String = "wifi"
        const val CONNECTIVITY_MOBILE: String = "mobile"
        const val CONNECTIVITY_ETHERNET: String = "ethernet"
        const val CONNECTIVITY_BLUETOOTH: String = "bluetooth"
        const val CONNECTIVITY_VPN: String = "vpn"
        const val CONNECTIVITY_OTHER: String = "other"
    }
}