package com.example.smartplug

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Phone restarted / app updated: start the alert connection again.
 * Every ~15 min: if Android stopped the connection, fetch missed alerts.
 */
class NotifyReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        if (!AaleNotify.configured(ctx)) return
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                AaleNotify.startService(ctx)
                AaleNotify.scheduleCatchUp(ctx)
            }
            ACTION_CATCH_UP -> {
                if (NotifyService.isRunning(ctx)) return
                AaleNotify.startService(ctx)
                val pending = goAsync()
                Thread {
                    try { AaleNotify.fetchPending(ctx) } catch (_: Exception) {} finally { pending.finish() }
                }.start()
            }
        }
    }

    companion object {
        const val ACTION_CATCH_UP = "ir.aale.smartplug.NOTIFY_CATCH_UP"
    }
}
