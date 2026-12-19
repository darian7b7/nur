package com.darian.nur

import android.content.Context
import org.json.JSONObject
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.asin
import kotlin.math.atan
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sign
import kotlin.math.sin
import kotlin.math.tan

/** One of the day's five prayers: [index] 0–4 is Fajr, Dhuhr, Asr, Maghrib, Isha. */
data class Prayer(val at: Long, val index: Int, val day: LocalDate)

/** How the times are worked out, as Nūr chose them (PrayerMethod, the Asr shadow and the user's
 *  minutes in sun_times.dart): Fajr and Isha angles, or Isha [ishaAfter] minutes after Maghrib
 *  ([ramadanIshaAfter] in Ramadan, 0: the same); the method's minutes for Fajr, sunrise, Dhuhr, Asr,
 *  Maghrib and Isha ([shift]); Asr at [asr] shadows; the user's minutes for the five ([adjust]). */
data class PrayerParams(
    val fajr: Double = 18.0,
    val isha: Double = 17.0,
    val ishaAfter: Int = 0,
    val ramadanIshaAfter: Int = 0,
    val shift: IntArray = intArrayOf(0, 0, 1, 0, 0, 0),
    val asr: Int = 1,
    val adjust: IntArray = intArrayOf(0, 0, 0, 0, 0),
) {
    companion object {
        /** From "fajr,isha,ishaAfter,ramadanIshaAfter,shift×6,asr,adjust×5" as Nūr saved it; the
         *  Muslim World League's (Nūr's default) if missing or unreadable. */
        fun parse(saved: String): PrayerParams = try {
            val v = saved.split(',').map { it.trim().toDouble() }
            require(v.size == 16)
            PrayerParams(
                v[0], v[1], v[2].toInt(), v[3].toInt(),
                IntArray(6) { v[4 + it].toInt() }, v[10].toInt(), IntArray(5) { v[11 + it].toInt() },
            )
        } catch (_: Throwable) {
            PrayerParams()
        }
    }
}

/** The prayer times, calculated here as Nūr does in lib/core/sun_times.dart, so the widget keeps
 *  going while Nūr is closed and the phone travels. */
object PrayerTimes {
    fun validPlace(lat: Double, lng: Double) = !lat.isNaN() && !lng.isNaN() && abs(lat) <= 90.0 && abs(lng) <= 180.0

    /** Yesterday's to the day after tomorrow's prayers in order, or null without a place or today. */
    fun around(context: Context, data: WidgetData, today: LocalDate, zone: ZoneId = ZoneId.systemDefault()): List<Prayer>? {
        val (lat, lng) = placeOf(context, data) ?: return null
        val params = PrayerParams.parse(data.string("prayerParams"))
        val prayers = ArrayList<Prayer>(20)
        for (offset in -1L..2L) {
            val day = today.plusDays(offset)
            val times = forDay(day, lat, lng, zone, params)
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

    /** The UTC day whose noon at [lng] falls on [day] in [zone], as solarDayFor in sun_times.dart: mostly
     *  the same date; where the clocks run far from the sun (Samoa, Tonga, Kiribati, the Chatham
     *  Islands), the day before or after, so that Friday's Dhuhr is Friday's. */
    fun solarDay(day: LocalDate, lng: Double, zone: ZoneId): LocalDate {
        val utcMidnight = day.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
        val roughNoon = utcMidnight + roundAsDart(720.0 - 4.0 * lng) * 60_000
        val localNoon = day.atTime(12, 0).atZone(zone).toInstant().toEpochMilli()
        // Whole minutes (as Dart's inMinutes), then days; exactly 12 hours apart rounds as Dart does.
        val minutes = (localNoon - roughNoon) / 60_000
        return day.plusDays(roundAsDart(minutes / 1440.0))
    }

    /** Fajr, Dhuhr, Asr, Maghrib and Isha on [localDay] in [zone] (epoch ms), or null: as prayerTimesFor
     *  in sun_times.dart, step for step, so the widget and the alarms show what Nūr shows. */
    fun forDay(localDay: LocalDate, latitude: Double, lng: Double, zone: ZoneId = ZoneId.systemDefault(), p: PrayerParams = PrayerParams()): LongArray? {
        if (!validPlace(latitude, lng)) return null
        val day = solarDay(localDay, lng, zone)
        val midnight = day.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()
        fun moment(minutes: Double): Long = midnight + roundAsDart(minutes * 60_000.0)

        // Noon (minutes after the UTC day's midnight), with the equation of time at noon itself.
        var noon = 720.0 - 4.0 * lng
        repeat(2) { noon = 720.0 - 4.0 * lng - sunAt(moment(noon)).second }
        val noonDecl = sunAt(moment(noon)).first

        // Sunrise, noon, Asr and sunset each at least 15 minutes apart, with an hour of night.
        // Asr by either shadow: the latitude used, and so every other time, is the same whichever is chosen.
        fun distinct(lat: Double): Boolean {
            val rise = minutesFromNoon(noonDecl, lat, -0.833) ?: return false
            if (1440.0 - 2.0 * rise < 60.0) return false
            for (shadow in intArrayOf(1, 2)) {
                val asr = minutesFromNoon(noonDecl, lat, asrElevation(noonDecl, lat, shadow)) ?: return false
                if (asr < 15.0 || rise - 15.0 < asr) return false
            }
            return true
        }

        var lat = latitude
        while (!distinct(lat) && abs(lat) >= 1.0) lat -= sign(lat)
        if (!distinct(lat)) return null

        // When the sun is at [elevation] before ([side] -1) or after (+1) noon, the sun worked out again
        // at that moment; null if it doesn't get there.
        fun sunTime(elevation: Double, side: Int): Double? {
            var m = noon
            for (i in 0 until 3) {
                val (decl, eqTime) = sunAt(moment(m))
                val h = minutesFromNoon(decl, lat, elevation) ?: return if (i == 0) null else m
                m = 720.0 - 4.0 * lng - eqTime + side * h
            }
            return m
        }

        val rise = sunTime(-0.833, -1) ?: return null
        val set = sunTime(-0.833, 1) ?: return null
        val asr = sunTime(asrElevation(noonDecl, lat, p.asr), 1) ?: return null
        val night = 1440.0 - (set - rise)
        val fajrLimit = rise - night * 0.3
        val ishaLimit = set + night * 0.2833333333333333
        val fajr = maxOf(sunTime(-p.fajr, -1) ?: fajrLimit, fajrLimit)
        val maghrib = ceil(set + p.shift[4]) // the end of a fast: never shown early
        // Isha a fixed time after Maghrib (longer in Ramadan where the method says so), or by the angle.
        val after = if (p.ramadanIshaAfter > 0 && hijriMonth(localDay) == 9) p.ramadanIshaAfter else p.ishaAfter
        val isha = if (after > 0) minOf(maghrib + after, ishaLimit) else minOf(sunTime(-p.isha, 1) ?: ishaLimit, ishaLimit)

        // To the nearest minute (Maghrib is whole already).
        return longArrayOf(
            nearest(midnight, fajr + p.shift[0] + p.adjust[0]),
            nearest(midnight, noon + p.shift[2] + p.adjust[1]),
            nearest(midnight, asr + p.shift[3] + p.adjust[2]),
            nearest(midnight, maghrib + p.adjust[3]),
            nearest(midnight, isha + p.shift[5] + p.adjust[4]),
        )
    }

    /** The month (1–12) of [date] in the civil Islamic calendar, as hijriDate in hijri.dart. */
    fun hijriMonth(date: LocalDate): Int {
        val a = (14 - date.monthValue) / 12
        val y = date.year + 4800 - a
        val m = date.monthValue + 12 * a - 3
        val jd = date.dayOfMonth + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
        var l = jd - 1948440 + 10632
        val n = (l - 1) / 10631
        l = l - 10631 * n + 354
        val j = ((10985 - l) / 5316) * ((50 * l) / 17719) + (l / 5670) * ((43 * l) / 15238)
        l = l - ((30 - j) / 15) * ((17719 * j) / 50) - (j / 16) * ((15238 * j) / 43) + 29
        return (24 * l) / 709
    }

    /** The sun's declination (radians) and the equation of time (minutes) at [epochMs]: Meeus, as
     *  sunAt in sun_times.dart. */
    private fun sunAt(epochMs: Long): Pair<Double, Double> {
        val c = (epochMs / 86_400_000.0 + 2440587.5 - 2451545.0) / 36525.0
        val l0 = (280.46646 + c * (36000.76983 + c * 0.0003032)).mod(360.0)
        val m = 357.52911 + c * (35999.05029 - 0.0001537 * c)
        val e = 0.016708634 - c * (0.000042037 + 0.0000001267 * c)
        val centre = sin(rad(m)) * (1.914602 - c * (0.004817 + 0.000014 * c)) +
            sin(rad(2 * m)) * (0.019993 - 0.000101 * c) +
            sin(rad(3 * m)) * 0.000289
        val omega = 125.04 - 1934.136 * c
        val lambda = l0 + centre - 0.00569 - 0.00478 * sin(rad(omega))
        val obliquity = 23 + (26 + (21.448 - c * (46.815 + c * (0.00059 - c * 0.001813))) / 60) / 60 + 0.00256 * cos(rad(omega))
        val declination = asin(sin(rad(obliquity)) * sin(rad(lambda)))
        val y = tan(rad(obliquity) / 2).let { it * it }
        val eqTime = 4 * deg(
            y * sin(rad(2 * l0)) -
                2 * e * sin(rad(m)) +
                4 * e * y * sin(rad(m)) * cos(rad(2 * l0)) -
                0.5 * y * y * sin(rad(4 * l0)) -
                1.25 * e * e * sin(rad(2 * m)),
        )
        return declination to eqTime
    }

    private fun rad(deg: Double) = deg * PI / 180
    private fun deg(rad: Double) = rad * 180 / PI

    private fun minutesFromNoon(decl: Double, lat: Double, elevation: Double): Double? {
        val l = lat * PI / 180
        val c = (sin(elevation * PI / 180) - sin(decl) * sin(l)) / (cos(decl) * cos(l))
        if (c.isNaN() || c < -1.0 || c > 1.0) return null
        return acos(c) * 180 / PI * 4
    }

    private fun asrElevation(decl: Double, lat: Double, shadow: Int) = atan(1.0 / (tan(abs(lat * PI / 180 - decl)) + shadow)) * 180 / PI

    /** [minutes] after [midnight], rounded half away from zero as Dart does. */
    private fun nearest(midnight: Long, minutes: Double): Long = midnight + roundAsDart(minutes) * 60_000

    /** [x] rounded half away from zero, as Dart's round() (Kotlin's rounds halves up or to even). */
    private fun roundAsDart(x: Double): Long = if (x >= 0) floor(x + 0.5).toLong() else -floor(-x + 0.5).toLong()
}
