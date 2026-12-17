package com.example.smartplug

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.net.Network
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * Keeps one light connection to our server (server-sent events) and turns
 * each alert into a phone notification. Runs as a foreground service so
 * Android keeps it alive; it shows a quiet "watching your plugs" notification.
 *
 * No internet but the plugs are on the same Wi-Fi: it asks each plug directly
 * (http://plug/v1/info) every 20 s and tells the user about problems itself.
 */
class NotifyService : Service() {
    @Volatile private var running = false
    @Volatile private var cloudOkAt = 0L
    private var worker: Thread? = null
    private var localWorker: Thread? = null
    private val wake = Object()
    private var netCallback: ConnectivityManager.NetworkCallback? = null
    @Volatile private var openConn: HttpURLConnection? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        AaleNotify.ensureChannels(this)
        val fa = AaleNotify.isFa(this)
        val n = NotificationCompat.Builder(this, AaleNotify.CH_SERVICE)
            .setSmallIcon(R.drawable.ic_stat_plug)
            .setContentTitle(if (fa) "اعلان‌های آله فعال است" else "AALE alerts are on")
            .setContentText(if (fa) "برای خبر دادن از خطا و قطعی سوکت‌ها" else "To tell you about plug problems and power cuts")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setContentIntent(AaleNotify.openAppIntent(this, null, 7000))
            .build()
        ServiceCompat.startForeground(
            this, AaleNotify.SERVICE_NOTIFICATION_ID, n,
            if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0,
        )
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!AaleNotify.configured(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (!running) {
            running = true
            watchNetwork()
            worker = Thread({ streamLoop() }, "aale-notify").also { it.start() }
            localWorker = Thread({ localLoop() }, "aale-local").also { it.start() }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        running = false
        netCallback?.let {
            try { getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(it) } catch (_: Exception) {}
        }
        openConn?.disconnect()
        synchronized(wake) { wake.notifyAll() }
        super.onDestroy()
    }

    private fun watchNetwork() {
        val cb = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) {
                synchronized(wake) { wake.notifyAll() } // retry now, not after the back-off
            }
        }
        try {
            getSystemService(ConnectivityManager::class.java).registerDefaultNetworkCallback(cb)
            netCallback = cb
        } catch (_: Exception) {}
    }

    private fun pause(ms: Long) {
        synchronized(wake) { if (running) wake.wait(ms) }
    }

    // ------------------------------------------------------------ server stream
    private fun streamLoop() {
        var backoff = 5_000L
        while (running) {
            val base = AaleNotify.base(this)
            val token = AaleNotify.token(this)
            if (base == null || token == null) break
            try {
                val conn = URL("$base/notify/stream?after=${AaleNotify.lastId(this)}")
                    .openConnection() as HttpURLConnection
                openConn = conn
                conn.connectTimeout = 15_000
                conn.readTimeout = 70_000 // server pings every 25 s
                conn.setRequestProperty("X-Client-Token", token)
                conn.setRequestProperty("Accept", "text/event-stream")
                val code = conn.responseCode
                if (code == 401) {
                    AaleNotify.clear(this)
                    break
                }
                if (code != 200) throw IllegalStateException("HTTP $code")
                backoff = 5_000L
                val data = StringBuilder()
                conn.inputStream.bufferedReader().use { r ->
                    while (running) {
                        val line = r.readLine() ?: break
                        cloudOkAt = System.currentTimeMillis()
                        when {
                            line.startsWith("data:") -> data.append(line.substring(5).trim())
                            line.isEmpty() && data.isNotEmpty() -> {
                                try { AaleNotify.deliver(this, JSONObject(data.toString())) } catch (_: Exception) {}
                                data.setLength(0)
                            }
                        }
                    }
                }
            } catch (_: Exception) {
                // no internet, server restart, proxy timeout: try again
            } finally {
                openConn?.disconnect()
                openConn = null
            }
            if (!running) break
            pause(backoff)
            backoff = (backoff * 2).coerceAtMost(60_000L)
        }
        if (!AaleNotify.configured(this)) stopSelf()
    }

    // ------------------------------------------------------------ plugs on this Wi-Fi
    private val lastFault = HashMap<String, String>()

    private fun localLoop() {
        while (running) {
            pause(20_000)
            if (!running) break
            if (System.currentTimeMillis() - cloudOkAt < 60_000) {
                lastFault.clear() // the server is reachable and does the telling
                continue
            }
            try { checkLocalPlugs() } catch (_: Exception) {}
        }
    }

    private fun checkLocalPlugs() {
        val p = AaleNotify.prefs(this)
        val plugs = JSONArray(p.getString("local_plugs", "[]"))
        val opts = JSONObject(p.getString("local_prefs", "{}"))
        val muted = opts.optJSONArray("muted_devices") ?: JSONArray()
        val mutedSet = (0 until muted.length()).map { muted.getString(it) }.toSet()
        val fa = AaleNotify.isFa(this)
        for (i in 0 until plugs.length()) {
            val plug = plugs.getJSONObject(i)
            val id = plug.optString("id")
            val ip = plug.optString("ip")
            if (id.isEmpty() || ip.isEmpty() || id in mutedSet) continue
            val fault = readFault(ip) ?: continue
            val before = lastFault.put(id, fault) ?: continue // first look is the baseline
            val name = plug.optString("name").ifEmpty { id.take(8) }
            if (fault == "error" && before != "error" && opts.optBoolean("ev_fault", true)) {
                AaleNotify.markLocal(this, id, "fault")
                AaleNotify.show(this, JSONObject()
                    .put("kind", "fault").put("device_id", id)
                    .put("title", if (fa) "⚠️ $name: خطا – سوکت خاموش شد" else "⚠️ $name: problem – plug turned off")
                    .put("body", if (fa) "سوکت مشکلی پیدا کرد و برای ایمنی خودش را خاموش کرد. (از وای‌فای خانه، بدون اینترنت)"
                        else "The plug found a problem and turned itself off for safety. (From home Wi‑Fi, no internet)"),
                    localId = ("fault$id").hashCode())
            } else if (fault == "ok" && before != "ok" && opts.optBoolean("ev_recovered", true)) {
                AaleNotify.markLocal(this, id, "recovered")
                AaleNotify.show(this, JSONObject()
                    .put("kind", "recovered").put("device_id", id)
                    .put("title", if (fa) "✅ $name: خطا برطرف شد" else "✅ $name: problem cleared")
                    .put("body", if (fa) "سوکت به حالت قبل برگشت." else "The plug is back to how it was."),
                    localId = ("ok$id").hashCode())
            }
        }
    }

    private fun readFault(ip: String): String? {
        val conn = URL("http://$ip/v1/info").openConnection() as HttpURLConnection
        conn.connectTimeout = 3_000
        conn.readTimeout = 3_000
        return try {
            if (conn.responseCode != 200) null
            else JSONObject(conn.inputStream.bufferedReader().readText()).optString("fault").ifEmpty { null }
                ?.takeIf { it == "ok" || it == "error" || it == "recovering" }
        } catch (_: Exception) {
            null
        } finally {
            conn.disconnect()
        }
    }

    companion object {
        fun isRunning(ctx: Context): Boolean {
            @Suppress("DEPRECATION")
            val am = ctx.getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            @Suppress("DEPRECATION")
            return am.getRunningServices(50).any { it.service.className == NotifyService::class.java.name }
        }
    }
}
