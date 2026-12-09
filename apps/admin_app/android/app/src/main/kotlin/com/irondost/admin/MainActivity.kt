package com.irondost.admin

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.irondost.admin/notifications",
        ).setMethodCallHandler { call, result ->
            if (call.method == "createChannel") {
                val id = call.argument<String>("id") ?: "order_updates"
                val name = call.argument<String>("name") ?: "Orders"
                val description = call.argument<String>("description")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val channel = NotificationChannel(
                        id,
                        name,
                        NotificationManager.IMPORTANCE_HIGH,
                    ).apply {
                        if (!description.isNullOrBlank()) {
                            this.description = description
                        }
                    }
                    val manager = getSystemService(NotificationManager::class.java)
                    manager?.createNotificationChannel(channel)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
    }
}
