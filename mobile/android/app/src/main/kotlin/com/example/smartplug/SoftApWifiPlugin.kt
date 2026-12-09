package com.example.smartplug

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.location.LocationManager
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.NetworkRequest
import android.net.wifi.WifiInfo
import android.net.wifi.WifiManager
import android.net.wifi.WifiNetworkSpecifier
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Temporary local-only join to the plug SoftAP so HTTP to 192.168.4.1
 * works without a browser. Also scans nearby Wi‑Fi so the user picks
 * a home network instead of typing the SSID.
 */
class SoftApWifiPlugin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var callback: ConnectivityManager.NetworkCallback? = null
    private val main = Handler(Looper.getMainLooper())
    private var pendingScan: MethodChannel.Result? = null
    private var scanReceiver: BroadcastReceiver? = null
    private val scanHandler = Handler(Looper.getMainLooper())
    private var requestingScanPermission = false
    private var pendingJoin: MethodChannel.Result? = null

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "smartplug/softap_wifi")
        channel?.setMethodCallHandler(this)
    }

    fun detach() {
        disconnectInternal()
        channel?.setMethodCallHandler(null)
        channel = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "supportsInAppJoin" -> result.success(
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && hasWifiHardware(),
            )
            "connectToSsid" -> {
                val ssid = call.argument<String>("ssid")
                if (ssid.isNullOrBlank()) {
                    result.error("BAD_ARGS", "ssid required", null)
                } else {
                    connectToSsid(ssid, result)
                }
            }
            "disconnect" -> {
                disconnectInternal()
                result.success(null)
            }
            "hasInternet" -> result.success(hasValidatedInternet())
            "isVpnActive" -> result.success(isVpnActive())
            "isWifiEnabled" -> result.success(wifiManager().isWifiEnabled)
            "isLocationEnabled" -> result.success(isLocationEnabled())
            "openWifiPanel" -> {
                // Android 10+: a pop-up sheet over the app with the Wi-Fi switch.
                try {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q)
                        Intent(Settings.Panel.ACTION_WIFI)
                    else
                        Intent(Settings.ACTION_WIFI_SETTINGS)
                    activity.startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    try {
                        activity.startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                        result.success(null)
                    } catch (e2: Exception) {
                        result.error("SETTINGS", e2.message, null)
                    }
                }
            }
            "restoreInternet" -> {
                val preferred = call.argument<String>("preferredSsid")
                val timeoutMs = call.argument<Int>("timeoutMs") ?: 30_000
                restoreInternet(preferred, timeoutMs, result)
            }
            "currentSsid" -> result.success(currentSsid())
            "scanNetworks" -> scanNetworks(result)
            "openWifiSettings" -> {
                try {
                    val intent = Intent(Settings.ACTION_WIFI_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    activity.startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("SETTINGS", e.message, null)
                }
            }
            "openAppSettings" -> {
                try {
                    val uri = Uri.fromParts("package", activity.packageName, null)
                    activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, uri))
                    result.success(null)
                } catch (e: RuntimeException) {
                    result.error("SETTINGS", e.message, null)
                }
            }
            "openLocationSettings" -> {
                try {
                    val intent = Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    activity.startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    result.error("SETTINGS", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQ_SCAN) return false
        requestingScanPermission = false
        val pending = pendingScan ?: return true
        if (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }) {
            doScan(pending)
        } else {
            pendingScan = null
            pending.error(
                "PERMISSION",
                "Location / nearby Wi‑Fi permission is needed to list networks. You can still type a name.",
                null,
            )
        }
        return true
    }

    /** True when any VPN (e.g. v2ray) is up: it can swallow traffic to the plug. */
    private fun isVpnActive(): Boolean = try {
        val cm = connectivity()
        @Suppress("DEPRECATION")
        cm.allNetworks.any { n ->
            cm.getNetworkCapabilities(n)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
        }
    } catch (_: Exception) {
        false
    }

    private fun connectivity(): ConnectivityManager =
        activity.applicationContext.getSystemService(Activity.CONNECTIVITY_SERVICE)
            as ConnectivityManager

    private fun wifiManager(): WifiManager =
        activity.applicationContext.getSystemService(Activity.WIFI_SERVICE) as WifiManager

    private fun normalizeSsid(raw: String?): String? {
        val ssid = raw?.trim()?.trim('"') ?: return null
        return ssid.takeIf {
            it.isNotEmpty() &&
                it != "<unknown ssid>" &&
                !it.startsWith(SOFTAP_PREFIX, ignoreCase = true)
        }
    }

    private fun currentSsid(): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val cm = connectivity()
                val net = cm.activeNetwork
                val caps = net?.let { cm.getNetworkCapabilities(it) }
                val info = caps?.transportInfo as? WifiInfo
                normalizeSsid(info?.ssid)?.let { return it }
            }
            @Suppress("DEPRECATION")
            normalizeSsid(wifiManager().connectionInfo?.ssid)
        } catch (_: Exception) {
            null
        }
    }

    private fun scanPermissions(): Array<String> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(
                Manifest.permission.NEARBY_WIFI_DEVICES,
                Manifest.permission.ACCESS_COARSE_LOCATION,
                Manifest.permission.ACCESS_FINE_LOCATION,
            )
        } else {
            arrayOf(
                Manifest.permission.ACCESS_FINE_LOCATION,
                Manifest.permission.ACCESS_COARSE_LOCATION,
            )
        }
    }

    private fun hasScanPermission(): Boolean {
        return scanPermissions().all {
            ContextCompat.checkSelfPermission(activity, it) == PackageManager.PERMISSION_GRANTED
        }
    }

    private fun isLocationEnabled(): Boolean {
        return try {
            val lm = activity.applicationContext.getSystemService(Context.LOCATION_SERVICE)
                as LocationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                lm.isLocationEnabled
            } else {
                @Suppress("DEPRECATION")
                lm.isProviderEnabled(LocationManager.GPS_PROVIDER) ||
                    lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER)
            }
        } catch (_: Exception) {
            true
        }
    }

    private fun hasWifiHardware() =
        activity.packageManager.hasSystemFeature(PackageManager.FEATURE_WIFI)

    private fun scanNetworks(result: MethodChannel.Result) {
        if (!hasWifiHardware()) {
            result.error("UNSUPPORTED", "Wi‑Fi scanning is unavailable.", null)
            return
        }
        if (pendingScan != null || requestingScanPermission) {
            result.error("UNAVAILABLE", "A Wi‑Fi scan is already in progress.", null)
            return
        }
        pendingScan = result
        if (!hasScanPermission()) {
            requestingScanPermission = true
            try {
                ActivityCompat.requestPermissions(activity, scanPermissions(), REQ_SCAN)
            } catch (e: RuntimeException) {
                requestingScanPermission = false
                pendingScan = null
                result.error("UNAVAILABLE", e.message, null)
            }
            return
        }
        doScan(result)
    }

    private fun mappedScanResults(): List<HashMap<String, Any>> {
        @Suppress("DEPRECATION")
        val rows = wifiManager().scanResults ?: emptyList()
        return rows.map { ap ->
            val caps = ap.capabilities ?: ""
            hashMapOf(
                "ssid" to (ap.SSID ?: ""),
                "rssi" to ap.level,
                "frequency" to ap.frequency,
                "secure" to (
                    caps.contains("WEP") ||
                        caps.contains("PSK") ||
                        caps.contains("EAP") ||
                        caps.contains("SAE")
                    ),
            )
        }
    }

    private fun unregisterScanReceiver() {
        val receiver = scanReceiver ?: return
        scanReceiver = null
        try {
            activity.unregisterReceiver(receiver)
        } catch (_: Exception) {
        }
    }

    private fun clearScan() {
        pendingScan = null
        unregisterScanReceiver()
        scanHandler.removeCallbacksAndMessages(null)
    }

    private fun doScan(result: MethodChannel.Result, attemptsLeft: Int = 3) {
        val wifi = wifiManager()
        fun fail(code: String, message: String?) {
            clearScan()
            result.error(code, message, null)
        }
        fun checkSettings(): Boolean {
            if (!wifi.isWifiEnabled) {
                fail("WIFI_OFF", "Turn on Wi‑Fi, then scan again.")
                return false
            }
            if (!isLocationEnabled()) {
                fail("LOCATION_OFF", "Turn on Location, then scan again.")
                return false
            }
            return true
        }

        fun readResults(updated: Boolean) {
            if (pendingScan !== result) return
            unregisterScanReceiver()
            scanHandler.removeCallbacksAndMessages(null)
            try {
                if (!checkSettings()) return
                val rows = mappedScanResults()
                if (rows.any { !(it["ssid"] as? String).isNullOrBlank() }) {
                    clearScan()
                    result.success(rows)
                } else if (!updated) {
                    fail("UNAVAILABLE", "Wi‑Fi scan unavailable. Try again shortly.")
                } else if (attemptsLeft > 1) {
                    scanHandler.postDelayed({ doScan(result, attemptsLeft - 1) }, 700)
                } else {
                    fail("EMPTY", "No named Wi‑Fi networks found.")
                }
            } catch (e: SecurityException) {
                fail("PERMISSION", e.message)
            } catch (e: RuntimeException) {
                fail("UNAVAILABLE", e.message)
            }
        }

        try {
            if (!checkSettings()) return
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    if (scanReceiver !== this || intent?.action != WifiManager.SCAN_RESULTS_AVAILABLE_ACTION) return
                    readResults(intent.getBooleanExtra(WifiManager.EXTRA_RESULTS_UPDATED, true))
                }
            }
            scanReceiver = receiver
            val filter = IntentFilter(WifiManager.SCAN_RESULTS_AVAILABLE_ACTION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                activity.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                activity.registerReceiver(receiver, filter)
            }
            @Suppress("DEPRECATION")
            if (wifi.startScan()) {
                scanHandler.postDelayed({ readResults(false) }, 4500)
            } else {
                // Android can throttle scans. A named cached result is still usable.
                readResults(false)
            }
        } catch (e: SecurityException) {
            fail("PERMISSION", e.message)
        } catch (e: RuntimeException) {
            fail("UNAVAILABLE", e.message)
        }
    }

    /**
     * Leave SoftAP binding only. Do NOT call WifiManager.disconnect()/reconnect() here —
     * that tears down home Wi‑Fi when the user taps Back mid-connect.
     * Use [restoreInternet] after a successful SoftAP configure to rejoin home Wi‑Fi.
     */
    private fun disconnectInternal() {
        val pending = pendingScan
        clearScan()
        if (pending != null) {
            try {
                pending.error("CANCELLED", "Wi‑Fi scan cancelled", null)
            } catch (_: Exception) {
            }
        }
        pendingJoin?.error("UNAVAILABLE", "Wi‑Fi join cancelled.", null)
        pendingJoin = null
        val cm = connectivity()
        callback?.let {
            try {
                cm.unregisterNetworkCallback(it)
            } catch (_: Exception) {
            }
        }
        callback = null
        try {
            cm.bindProcessToNetwork(null)
        } catch (_: Exception) {
        }
    }

    private fun hasValidatedInternet(): Boolean {
        return try {
            val cm = connectivity()
            val net = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(net) ?: return false
            caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        } catch (_: Exception) {
            false
        }
    }

    /** Validated Wi‑Fi internet only (not cellular). Used after SoftAP restore. */
    private fun hasValidatedWifiInternet(): Boolean {
        return try {
            val cm = connectivity()
            val net = cm.activeNetwork ?: return false
            val caps = cm.getNetworkCapabilities(net) ?: return false
            caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        } catch (_: Exception) {
            false
        }
    }

    /**
     * Best-effort only on API &lt; 29. On Android 10+ third-party apps cannot
     * remove or prefer other apps' saved networks via WifiManager.
     */
    private fun forgetSoftApNetworks() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) return
        try {
            val wifi = wifiManager()
            @Suppress("DEPRECATION")
            val configs = wifi.configuredNetworks ?: return
            var removed = false
            for (c in configs) {
                val sid = c.SSID?.trim('"') ?: continue
                if (sid.startsWith(SOFTAP_PREFIX, ignoreCase = true)) {
                    @Suppress("DEPRECATION")
                    if (wifi.removeNetwork(c.networkId)) removed = true
                }
            }
            if (removed) {
                @Suppress("DEPRECATION")
                wifi.saveConfiguration()
            }
        } catch (_: Exception) {
        }
    }

    private fun enablePreferredHome(preferredSsid: String?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) return
        if (preferredSsid.isNullOrBlank()) return
        try {
            val wifi = wifiManager()
            @Suppress("DEPRECATION")
            val configs = wifi.configuredNetworks ?: return
            val match = configs.firstOrNull { it.SSID?.trim('"') == preferredSsid } ?: return
            @Suppress("DEPRECATION")
            wifi.enableNetwork(match.networkId, true)
        } catch (_: Exception) {
        }
    }

    /**
     * After SoftAP HTTP setup: drop SoftAP binding, reconnect home Wi‑Fi, and wait
     * until Wi‑Fi internet is validated (needed for cloud register / MQTT wait).
     */
    private fun restoreInternet(
        preferredSsid: String?,
        timeoutMs: Int,
        result: MethodChannel.Result,
    ) {
        disconnectInternal()
        forgetSoftApNetworks()
        enablePreferredHome(preferredSsid)
        try {
            @Suppress("DEPRECATION")
            wifiManager().reconnect()
        } catch (_: Exception) {
        }

        if (hasValidatedWifiInternet()) {
            result.success(true)
            return
        }

        val cm = connectivity()
        val replied = AtomicBoolean(false)
        lateinit var waitCb: ConnectivityManager.NetworkCallback
        fun finish(ok: Boolean) {
            if (replied.compareAndSet(false, true)) {
                try {
                    cm.unregisterNetworkCallback(waitCb)
                } catch (_: Exception) {
                }
                main.post { result.success(ok) }
            }
        }

        waitCb = object : ConnectivityManager.NetworkCallback() {
            override fun onCapabilitiesChanged(
                network: Network,
                networkCapabilities: NetworkCapabilities,
            ) {
                if (networkCapabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) &&
                    networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                    networkCapabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
                ) {
                    finish(true)
                }
            }

            override fun onAvailable(network: Network) {
                if (hasValidatedWifiInternet()) finish(true)
            }
        }

        try {
            val request = NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                .build()
            cm.registerNetworkCallback(request, waitCb)
        } catch (_: Exception) {
            result.success(hasValidatedWifiInternet())
            return
        }

        main.postDelayed({ finish(hasValidatedWifiInternet()) }, timeoutMs.toLong())
    }

    private fun connectToSsid(ssid: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error(
                "UNSUPPORTED",
                "Android 10 or newer is required to join the plug Wi‑Fi from the app.",
                null,
            )
            return
        }

        disconnectInternal()
        val specifier = WifiNetworkSpecifier.Builder()
            .setSsid(ssid)
            .build()
        val request = NetworkRequest.Builder()
            .addTransportType(NetworkCapabilities.TRANSPORT_WIFI)
            .removeCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
            .setNetworkSpecifier(specifier)
            .build()

        val cm = connectivity()
        lateinit var cb: ConnectivityManager.NetworkCallback
        cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                if (callback !== cb || pendingJoin !== result) return
                if (cm.bindProcessToNetwork(network)) {
                    pendingJoin = null
                    result.success(true)
                } else {
                    disconnectInternal()
                }
            }

            override fun onUnavailable() {
                if (callback !== cb) return
                callback = null
                pendingJoin = null
                result.error("UNAVAILABLE", "Could not join $ssid.", null)
            }

            override fun onLost(network: Network) {
                if (callback !== cb) return
                try {
                    cm.bindProcessToNetwork(null)
                } catch (_: Exception) {
                }
            }
        }
        callback = cb
        pendingJoin = result
        try {
            cm.requestNetwork(request, cb, main, 45_000)
        } catch (e: Exception) {
            callback = null
            pendingJoin = null
            val code = if (e is SecurityException) "PERMISSION" else "UNAVAILABLE"
            result.error(code, e.message ?: "Wi‑Fi request failed", null)
        }
    }

    companion object {
        private const val REQ_SCAN = 2401
        private const val SOFTAP_PREFIX = "SmartPlug-"
    }
}
