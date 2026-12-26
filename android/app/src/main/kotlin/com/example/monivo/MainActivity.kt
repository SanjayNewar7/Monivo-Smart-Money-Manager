package com.sanjaya.monivo

import android.content.ComponentName
import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private var eventSink: EventChannel.EventSink? = null
        private var currentActivity: MainActivity? = null
        fun notifyPending() {
            currentActivity?.runOnUiThread { eventSink?.success("pending") }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        currentActivity = this
        val store = AlertStore(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "money/sms_channels")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isGranted" -> {
                        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: ""
                        val component = ComponentName(this, TransactionListener::class.java).flattenToString()
                        result.success(enabled.split(':').any { it == component })
                    }
                    "openAccessSettings" -> {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        result.success(null)
                    }
                    "setEnabled" -> { store.setEnabled(call.argument<Boolean>("enabled") == true); result.success(null) }
                    "getEnabled" -> result.success(store.isEnabled())
                    "getChannels" -> result.success(store.channels().sorted())
                    "addChannel" -> result.success(store.addChannel(call.argument<String>("sender") ?: ""))
                    "removeChannel" -> { store.removeChannel(call.argument<String>("sender") ?: ""); result.success(null) }
                    "getPending" -> result.success(store.pending())
                    "acknowledge" -> { store.acknowledge(call.argument<String>("id") ?: ""); result.success(null) }
                    else -> result.notImplemented()
                }
            }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "money/sms_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, sink: EventChannel.EventSink?) { eventSink = sink }
                override fun onCancel(arguments: Any?) { eventSink = null }
            })
    }

    override fun onDestroy() {
        if (currentActivity === this) { currentActivity = null; eventSink = null }
        super.onDestroy()
    }
}
