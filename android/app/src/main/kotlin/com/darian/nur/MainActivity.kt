package com.darian.nur

import android.app.WallpaperManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import androidx.core.content.FileProvider
import java.io.File
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.asin
import kotlin.math.sqrt

// A fragment activity: Health Connect asks for permission through registerForActivityResult.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // The Qibla turns true north into magnetic north with the field where you are, and compares the
        // field the phone measures with Earth's there, its strength (µT) and its dip (degrees, downward
        // positive): far off, something disturbs the compass.
        MethodChannel(messenger, "nur/declination").setMethodCallHandler { call, result ->
            val lat = call.argument<Double>("lat") ?: 0.0
            val lng = call.argument<Double>("lng") ?: 0.0
            val field = GeomagneticField(lat.toFloat(), lng.toFloat(), 0f, System.currentTimeMillis())
            when (call.method) {
                "declination" -> result.success(field.declination.toDouble())
                "field" -> result.success(listOf(field.fieldStrength / 1000.0, field.inclination.toDouble()))
                else -> result.notImplemented()
            }
        }

        // The magnetometer while the Qibla is open, five times a second: how sure Android is of it
        // (0 unreliable, 1 low, 2 medium, 3 high), the strength of the field it measures (µT), and its dip
        // below the horizon by gravity (degrees, downward positive; null until gravity is known). Steel in
        // walls and floors can bend the field's direction and leave its strength: the dip shows it.
        EventChannel(messenger, "nur/magnetometer").setStreamHandler(object : EventChannel.StreamHandler {
            private var listener: SensorEventListener? = null
            private val sensors get() = getSystemService(Context.SENSOR_SERVICE) as SensorManager

            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val magnetometer = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) ?: return
                val down = sensors.getDefaultSensor(Sensor.TYPE_GRAVITY) ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                var up: DoubleArray? = null // which way is up, steadied (the sensor points up at rest)
                var last = 0L
                listener = object : SensorEventListener {
                    override fun onSensorChanged(e: SensorEvent) {
                        if (e.sensor.type != Sensor.TYPE_MAGNETIC_FIELD) {
                            val g = up ?: DoubleArray(3) { e.values[it].toDouble() }
                            up = DoubleArray(3) { g[it] + (e.values[it] - g[it]) * 0.2 }
                            return
                        }
                        val now = SystemClock.elapsedRealtime()
                        if (now - last < 200) return
                        last = now
                        val (x, y, z) = Triple(e.values[0].toDouble(), e.values[1].toDouble(), e.values[2].toDouble())
                        val strength = sqrt(x * x + y * y + z * z)
                        val dip = up?.let { (ux, uy, uz) ->
                            val g = sqrt(ux * ux + uy * uy + uz * uz)
                            if (g < 1.0 || strength < 1.0) null
                            else Math.toDegrees(asin((-(x * ux + y * uy + z * uz) / (g * strength)).coerceIn(-1.0, 1.0)))
                        }
                        events.success(listOf(e.accuracy.toDouble(), strength, dip))
                    }

                    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) {} // the next reading has it
                }.also {
                    sensors.registerListener(it, magnetometer, SensorManager.SENSOR_DELAY_UI)
                    if (down != null) sensors.registerListener(it, down, SensorManager.SENSOR_DELAY_UI)
                }
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { sensors.unregisterListener(it) }
                listener = null
            }
        })

        // The phone's time zone ("Europe/Istanbul"): the prayer times' method of the area.
        MethodChannel(messenger, "nur/zone").setMethodCallHandler { call, result ->
            if (call.method == "zone") result.success(java.time.ZoneId.systemDefault().id) else result.notImplemented()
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

        // A picture (a light on a sky): shared through Android's share sheet, or set as the wallpaper.
        MethodChannel(messenger, "nur/share").setMethodCallHandler { call, result ->
            val png = call.argument<ByteArray>("png") ?: return@setMethodCallHandler result.error("png", "no picture", null)
            when (call.method) {
                "shareImage" -> result.success(
                    try {
                        // In the cache, where share_paths.xml lets FileProvider hand it to the app chosen.
                        val file = File(File(cacheDir, "shared").apply { mkdirs() }, "nur.png").apply { writeBytes(png) }
                        val uri = FileProvider.getUriForFile(this, "$packageName.share", file)
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "image/png"
                            putExtra(Intent.EXTRA_STREAM, uri)
                            call.argument<String>("text")?.takeIf { it.isNotEmpty() }?.let { putExtra(Intent.EXTRA_TEXT, it) }
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(send, null))
                        true
                    } catch (_: Throwable) {
                        false
                    },
                )
                "setWallpaper" -> {
                    val flags = when (call.argument<String>("where")) {
                        "home" -> WallpaperManager.FLAG_SYSTEM
                        "lock" -> WallpaperManager.FLAG_LOCK
                        else -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                    }
                    // Setting it takes a moment: off the main thread, the answer back on it.
                    Thread {
                        val done = try {
                            val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size)
                            WallpaperManager.getInstance(applicationContext).setBitmap(bitmap, null, true, flags)
                            true
                        } catch (_: Throwable) {
                            false
                        }
                        runOnUiThread { result.success(done) }
                    }.start()
                }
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
