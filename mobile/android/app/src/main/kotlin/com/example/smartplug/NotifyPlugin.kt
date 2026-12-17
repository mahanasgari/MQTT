package com.example.smartplug

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/** Dart <-> alert service bridge (channel "aale/notify"). */
class NotifyPlugin(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private var channel: MethodChannel? = null
    private var permissionResult: MethodChannel.Result? = null
    var launchDevice: String? = null

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "aale/notify").also { it.setMethodCallHandler(this) }
    }

    fun detach() {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    /** A notification was tapped: tell Dart which plug to open. */
    fun onIntent(intent: Intent?) {
        val id = intent?.getStringExtra(AaleNotify.EXTRA_DEVICE) ?: return
        intent.removeExtra(AaleNotify.EXTRA_DEVICE)
        launchDevice = id
        channel?.invokeMethod("openDevice", id)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val ctx = activity.applicationContext
        when (call.method) {
            "start" -> {
                val p = AaleNotify.prefs(ctx).edit()
                    .putString("base", call.argument<String>("base"))
                    .putString("token", call.argument<String>("token"))
                    .putString("lang", call.argument<String>("lang") ?: "fa")
                val after = call.argument<Number>("after")?.toLong()
                if (after != null && after > AaleNotify.lastId(ctx)) p.putLong("last_id", after)
                p.apply()
                AaleNotify.ensureChannels(ctx)
                AaleNotify.scheduleCatchUp(ctx)
                result.success(AaleNotify.startService(ctx))
            }
            "resume" -> { // app opened: make sure the connection runs
                result.success(AaleNotify.configured(ctx) && AaleNotify.startService(ctx))
            }
            "stop" -> {
                val token = AaleNotify.token(ctx)
                val base = AaleNotify.base(ctx)
                AaleNotify.clear(ctx)
                if (call.argument<Boolean>("revoke") == true && token != null && base != null) {
                    Thread {
                        try {
                            val c = URL("$base/notify/clients").openConnection() as HttpURLConnection
                            c.requestMethod = "DELETE"
                            c.connectTimeout = 10_000
                            c.readTimeout = 10_000
                            c.setRequestProperty("X-Client-Token", token)
                            c.responseCode
                            c.disconnect()
                        } catch (_: Exception) {}
                    }.start()
                }
                result.success(true)
            }
            "status" -> result.success(mapOf(
                "configured" to AaleNotify.configured(ctx),
                "running" to NotifyService.isRunning(ctx),
                "allowed" to NotificationManagerCompat.from(ctx).areNotificationsEnabled(),
                "unrestricted" to unrestricted(),
                "base" to AaleNotify.base(ctx),
            ))
            "setLocal" -> {
                val plugs = JSONArray()
                (call.argument<List<Map<String, Any?>>>("plugs") ?: emptyList()).forEach {
                    plugs.put(JSONObject(it))
                }
                val prefs = JSONObject(call.argument<Map<String, Any?>>("prefs") ?: emptyMap<String, Any?>())
                val e = AaleNotify.prefs(ctx).edit().putString("local_plugs", plugs.toString())
                if (prefs.length() > 0) e.putString("local_prefs", prefs.toString())
                call.argument<String>("lang")?.let { e.putString("lang", it) }
                e.apply()
                result.success(true)
            }
            "requestPermission" -> {
                if (Build.VERSION.SDK_INT < 33 ||
                    ActivityCompat.checkSelfPermission(activity, Manifest.permission.POST_NOTIFICATIONS) ==
                    PackageManager.PERMISSION_GRANTED) {
                    result.success(NotificationManagerCompat.from(ctx).areNotificationsEnabled())
                } else {
                    permissionResult?.success(false)
                    permissionResult = result
                    ActivityCompat.requestPermissions(activity,
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_NOTIFY)
                }
            }
            "openNotificationSettings" -> {
                val i = if (Build.VERSION.SDK_INT >= 26)
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                        .putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)
                else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${ctx.packageName}"))
                activity.startActivity(i)
                result.success(true)
            }
            "openBatterySettings" -> {
                try {
                    activity.startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:${ctx.packageName}")))
                } catch (_: Exception) {
                    activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:${ctx.packageName}")))
                }
                result.success(true)
            }
            "openUrl" -> {
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url"))))
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }
            "takeLaunchDevice" -> {
                result.success(launchDevice)
                launchDevice = null
            }
            else -> result.notImplemented()
        }
    }

    private fun unrestricted(): Boolean {
        val pm = activity.getSystemService(PowerManager::class.java)
        return pm.isIgnoringBatteryOptimizations(activity.packageName)
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQ_NOTIFY) return false
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
        return true
    }

    companion object {
        const val REQ_NOTIFY = 4711
    }
}
