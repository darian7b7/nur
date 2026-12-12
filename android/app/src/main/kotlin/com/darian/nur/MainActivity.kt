package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// A fragment activity: Health Connect asks for permission through registerForActivityResult.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // The Qibla turns true north into magnetic north with the field where you are.
        MethodChannel(messenger, "nur/declination").setMethodCallHandler { call, result ->
            if (call.method != "declination") return@setMethodCallHandler result.notImplemented()
            val lat = call.argument<Double>("lat") ?: 0.0
            val lng = call.argument<Double>("lng") ?: 0.0
            result.success(GeomagneticField(lat.toFloat(), lng.toFloat(), 0f, System.currentTimeMillis()).declination.toDouble())
        }

        // Whether the prayer times widget is on the home screen, and asking the launcher to add it.
        MethodChannel(messenger, "nur/widgets").setMethodCallHandler { call, result ->
            val manager = AppWidgetManager.getInstance(applicationContext)
            val prayerWidget = ComponentName(applicationContext, NurPrayerWidgetProvider::class.java)
            when (call.method) {
                "isPrayerWidgetAdded" -> result.success(
                    try { manager.getAppWidgetIds(prayerWidget).isNotEmpty() } catch (_: Throwable) { false },
                )
                "pinPrayerWidget" -> result.success(
                    try {
                        manager.isRequestPinAppWidgetSupported && manager.requestPinAppWidget(prayerWidget, null, null)
                    } catch (_: Throwable) {
                        false
                    },
                )
                else -> result.notImplemented()
            }
        }

        // When you walked, also while Nūr is closed (activity recognition): on, off, and what it saw.
        MethodChannel(messenger, "nur/walking").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> result.success(WalkDetection.start(applicationContext))
                "stop" -> result.success(false.also { WalkDetection.stop(applicationContext) })
                "events" -> result.success(WalkDetection.read(applicationContext))
                else -> result.notImplemented()
            }
        }
    }
}
