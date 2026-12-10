package com.darian.nur

import android.content.Context
import org.json.JSONObject
import java.time.LocalDate
import java.time.ZoneOffset
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.atan
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sign
import kotlin.math.sin
import kotlin.math.tan

/** One of the day's five prayers: [index] 0–4 is Fajr, Dhuhr, Asr, Maghrib, Isha. */
data class Prayer(val at: Long, val index: Int, val day: LocalDate)

/** The prayer times, calculated here as Nūr does in lib/core/sun_times.dart, so the widget keeps
 *  going while Nūr is closed and the phone travels. */
object PrayerTimes {
    fun validPlace(lat: Double, lng: Double) = !lat.isNaN() && !lng.isNaN() && abs(lat) <= 90.0 && abs(lng) <= 180.0

    /** Yesterday's to the day after tomorrow's prayers in order, or null without a place or today. */
    fun around(context: Context, data: WidgetData, today: LocalDate): List<Prayer>? {
        val (lat, lng) = placeOf(context, data) ?: return null
        val prayers = ArrayList<Prayer>(20)
        for (offset in -1L..2L) {
            val day = today.plusDays(offset)
            val times = forDay(day, lat, lng)
            if (times == null) {
                if (offset == 0L) return null
                continue
            }
            for (i in 0 until 5) prayers += Prayer(times[i], i, day)
        }
        return prayers.sortedBy { it.at }
    }

    /** The widget's place, or the one Nūr saved for itself. */
    private fun placeOf(context: Context, data: WidgetData): Pair<Double, Double>? {
        val lat = data.string("prayerLat").toDoubleOrNull()
        val lng = data.string("prayerLng").toDoubleOrNull()
        if (lat != null && lng != null) return if (validPlace(lat, lng)) lat to lng else null
        return try {
            val saved = context.applicationContext.getSharedPreferences("FlutterSharedPreferences", 0)
                .getString("flutter.nur.v1", null) ?: return null
            val j = JSONObject(saved)
            if (j.isNull("lat") || j.isNull("lng")) return null
            val (savedLat, savedLng) = j.getDouble("lat") to j.getDouble("lng")
            if (validPlace(savedLat, savedLng)) savedLat to savedLng else null
        } catch (_: Throwable) {
            null
        }
    }

    /** Fajr, Dhuhr, Asr, Maghrib and Isha on [day] (epoch ms), or null. */
    private fun forDay(day: LocalDate, latitude: Double, lng: Double): LongArray? {
        if (latitude.isNaN() || lng.isNaN() || abs(latitude) > 90.0) return null
        val g = (day.dayOfYear - 1) * 0.01721420632103996
        val eqTime = (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g)) * 229.18
        val decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) +
            0.000907 * sin(2 * g) - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        val noon = 720.0 - 4.0 * lng - eqTime

        var lat = latitude
        while (true) {
            val rise = minutesFromNoon(decl, lat, -0.833)
            val asr = minutesFromNoon(decl, lat, asrElevation(decl, lat))
            if ((rise != null && asr != null && asr >= 15.0 && asr <= rise - 15.0) || abs(lat) < 1.0) break
            lat -= sign(lat)
        }
        val rise = minutesFromNoon(decl, lat, -0.833) ?: return null
        val asr = minutesFromNoon(decl, lat, asrElevation(decl, lat)) ?: return null
        val night = 1440.0 - 2.0 * rise
        val fajr = minOf(minutesFromNoon(decl, lat, -18.0) ?: Double.MAX_VALUE, rise + 0.3 * night)
        val isha = minOf(minutesFromNoon(decl, lat, -17.0) ?: Double.MAX_VALUE, rise + 0.2833333333333333 * night)

        val midnight = day.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
        return longArrayOf(at(midnight, noon - fajr), at(midnight, noon), at(midnight, noon + asr), at(midnight, noon + rise), at(midnight, noon + isha))
    }

    private fun minutesFromNoon(decl: Double, lat: Double, elevation: Double): Double? {
        val l = lat * PI / 180
        val c = (sin(elevation * PI / 180) - sin(decl) * sin(l)) / (cos(decl) * cos(l))
        if (c < -1.0 || c > 1.0) return null
        return acos(c) * 180 / PI * 4
    }

    private fun asrElevation(decl: Double, lat: Double) = atan(1.0 / (tan(abs(lat * PI / 180 - decl)) + 1.0)) * 180 / PI

    /** [minutes] after [midnight], rounded half away from zero as Dart does. */
    private fun at(midnight: Long, minutes: Double): Long {
        val rounded = if (minutes >= 0) floor(minutes + 0.5).toLong() else -floor(-minutes + 0.5).toLong()
        return midnight + rounded * 60_000
    }
}
