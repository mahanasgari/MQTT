package com.example.smartplug

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * Shared bits of the alert system: settings, notification channels, showing
 * an alert, and the 15-minute catch-up alarm. Alerts come from our own server
 * (no Google services), see [NotifyService].
 */
object AaleNotify {
    const val CH_FAULT = "aale_faults"
    const val CH_ALERT = "aale_alerts"
    const val CH_SERVICE = "aale_service"
    const val EXTRA_DEVICE = "aale_device_id"
    const val SERVICE_NOTIFICATION_ID = 7001
    private const val PREFS = "aale_notify"

    fun prefs(ctx: Context): SharedPreferences =
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun base(ctx: Context): String? = prefs(ctx).getString("base", null)
    fun token(ctx: Context): String? = prefs(ctx).getString("token", null)
    fun lastId(ctx: Context): Long = prefs(ctx).getLong("last_id", 0L)
    fun isFa(ctx: Context): Boolean = prefs(ctx).getString("lang", "fa") != "en"

    @Synchronized
    fun advanceLastId(ctx: Context, id: Long): Boolean {
        if (id <= lastId(ctx)) return false
        prefs(ctx).edit().putLong("last_id", id).apply()
        return true
    }

    fun configured(ctx: Context): Boolean = !token(ctx).isNullOrEmpty() && !base(ctx).isNullOrEmpty()

    fun ensureChannels(ctx: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        val nm = ctx.getSystemService(NotificationManager::class.java)
        val fa = isFa(ctx)
        nm.createNotificationChannel(
            NotificationChannel(CH_FAULT, if (fa) "خطای سوکت" else "Plug problems",
                NotificationManager.IMPORTANCE_HIGH).apply {
                description = if (fa) "وقتی سوکت خطا پیدا می‌کند و خاموش می‌شود" else "When a plug finds a problem and turns off"
                enableVibration(true)
            })
        nm.createNotificationChannel(
            NotificationChannel(CH_ALERT, if (fa) "اعلان‌های سوکت" else "Plug alerts",
                NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = if (fa) "آفلاین، آنلاین، روشن و خاموش" else "Offline, back online, on and off"
            })
        nm.createNotificationChannel(
            NotificationChannel(CH_SERVICE, if (fa) "اتصال اعلان‌ها" else "Alert connection",
                NotificationManager.IMPORTANCE_MIN).apply {
                description = if (fa) "برنامه برای دریافت اعلان‌ها وصل می‌ماند" else "Keeps the app connected to receive alerts"
                setShowBadge(false)
            })
    }

    fun openAppIntent(ctx: Context, deviceId: String?, requestCode: Int): PendingIntent {
        val i = Intent(ctx, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (deviceId != null) putExtra(EXTRA_DEVICE, deviceId)
        }
        return PendingIntent.getActivity(ctx, requestCode, i,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /** Shows one alert. [item] is the server's JSON (id, kind, device_id, title, body). */
    fun show(ctx: Context, item: JSONObject, localId: Int? = null) {
        if (!NotificationManagerCompat.from(ctx).areNotificationsEnabled()) return
        ensureChannels(ctx)
        val kind = item.optString("kind")
        val device = item.optString("device_id").takeIf { it.isNotEmpty() && it != "null" }
        val nid = localId ?: (item.optLong("id") % Int.MAX_VALUE).toInt()
        val body = item.optString("body")
        val n = NotificationCompat.Builder(ctx, if (kind == "fault") CH_FAULT else CH_ALERT)
            .setSmallIcon(R.drawable.ic_stat_plug)
            .setContentTitle(item.optString("title"))
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            .setPriority(if (kind == "fault") NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_DEFAULT)
            .setCategory(if (kind == "fault") NotificationCompat.CATEGORY_ALARM else NotificationCompat.CATEGORY_STATUS)
            .setContentIntent(openAppIntent(ctx, device, nid))
            .build()
        try {
            NotificationManagerCompat.from(ctx).notify(nid, n)
        } catch (_: SecurityException) {
            // permission revoked meanwhile
        }
    }

    // ------------------------------------------------ local (no internet) dedupe
    /** Remember that the phone already told the user about this, from the plug itself. */
    fun markLocal(ctx: Context, deviceId: String, kind: String) {
        prefs(ctx).edit().putLong("local_${kind}_$deviceId", System.currentTimeMillis()).apply()
    }

    fun shownLocallyRecently(ctx: Context, deviceId: String?, kind: String): Boolean {
        if (deviceId == null) return false
        val t = prefs(ctx).getLong("local_${kind}_$deviceId", 0L)
        return System.currentTimeMillis() - t < 15 * 60_000L
    }

    /** Handle one alert from the server: skip ones already shown, remember the id. */
    fun deliver(ctx: Context, item: JSONObject) {
        val id = item.optLong("id")
        if (!advanceLastId(ctx, id)) return
        val device = item.optString("device_id").takeIf { it.isNotEmpty() && it != "null" }
        val kind = item.optString("kind")
        if ((kind == "fault" || kind == "recovered") && shownLocallyRecently(ctx, device, kind)) return
        show(ctx, item)
    }

    // ------------------------------------------------ catch-up alarm
    fun scheduleCatchUp(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.setInexactRepeating(
            AlarmManager.ELAPSED_REALTIME_WAKEUP,
            SystemClock.elapsedRealtime() + AlarmManager.INTERVAL_FIFTEEN_MINUTES,
            AlarmManager.INTERVAL_FIFTEEN_MINUTES,
            catchUpIntent(ctx),
        )
    }

    fun cancelCatchUp(ctx: Context) {
        val am = ctx.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(catchUpIntent(ctx))
    }

    private fun catchUpIntent(ctx: Context): PendingIntent =
        PendingIntent.getBroadcast(ctx, 7002,
            Intent(ctx, NotifyReceiver::class.java).setAction(NotifyReceiver.ACTION_CATCH_UP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)

    /** Fetch alerts missed while the live connection was down (blocking; call off the main thread). */
    fun fetchPending(ctx: Context): Int {
        val base = base(ctx) ?: return 0
        val token = token(ctx) ?: return 0
        val conn = URL("$base/notify/pending?after=${lastId(ctx)}").openConnection() as HttpURLConnection
        conn.connectTimeout = 15_000
        conn.readTimeout = 20_000
        conn.setRequestProperty("X-Client-Token", token)
        try {
            if (conn.responseCode == 401) {
                clear(ctx)
                return 0
            }
            if (conn.responseCode != 200) return 0
            val items = JSONObject(conn.inputStream.bufferedReader().readText()).optJSONArray("items") ?: JSONArray()
            for (i in 0 until items.length()) deliver(ctx, items.getJSONObject(i))
            return items.length()
        } finally {
            conn.disconnect()
        }
    }

    fun startService(ctx: Context): Boolean {
        if (!configured(ctx)) return false
        return try {
            ContextCompat.startForegroundService(ctx, Intent(ctx, NotifyService::class.java))
            true
        } catch (_: Exception) {
            false // Android 12+ blocks starting it from the background; the alarm catches up
        }
    }

    /** Logged out or token rejected: forget everything and stop. */
    fun clear(ctx: Context) {
        prefs(ctx).edit().clear().apply()
        cancelCatchUp(ctx)
        ctx.stopService(Intent(ctx, NotifyService::class.java))
    }
}
