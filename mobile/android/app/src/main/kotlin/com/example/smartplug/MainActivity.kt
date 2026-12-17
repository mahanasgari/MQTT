package com.example.smartplug

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var softApWifi: SoftApWifiPlugin? = null
    private var notify: NotifyPlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        softApWifi = SoftApWifiPlugin(this).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
        }
        notify = NotifyPlugin(this).also {
            it.attach(flutterEngine.dartExecutor.binaryMessenger)
            it.onIntent(intent) // opened by tapping an alert
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        notify?.onIntent(intent)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (softApWifi?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        if (notify?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onDestroy() {
        softApWifi?.detach()
        softApWifi = null
        notify?.detach()
        notify = null
        super.onDestroy()
    }
}
