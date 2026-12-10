package com.darian.nur

import android.app.ActivityManager
import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import java.time.Instant
import java.time.ZoneId
import java.util.TreeMap

/** Wakes NurPrayerAlarmReceiver around each prayer and after midnight, so the widgets never fall
 *  behind while Nūr is closed. Arms only what changed: the alarms, and why they were armed, are
 *  remembered as a signature. */
object PrayerAlarms {
    const val ACTION = "com.darian.nur.PRAYER_WIDGET_ALARM"
    private const val PREFS = "nur_widget_alarms"

    /** An alarm at [at]; [important] ones may use an alarm clock when the app is restricted. */
    private data class Alarm(val at: Long, val important: Boolean)

    fun schedule(context: Context) {
        val app = context.applicationContext
        try {
            val manager = AppWidgetManager.getInstance(app)
            fun added(provider: Class<*>) = try { manager.getAppWidgetIds(ComponentName(app, provider)).isNotEmpty() } catch (_: Throwable) { false }
            val prayerWidget = added(NurPrayerWidgetProvider::class.java)
            val walkWidget = added(NurWidgetProvider::class.java)
            val now = System.currentTimeMillis()
            val zone = ZoneId.systemDefault()
            val alarms = ArrayList<Alarm>()
            if (prayerWidget) alarms += aroundPrayers(app, now, zone)
            if (prayerWidget || walkWidget) alarms += afterMidnights(now, zone)
            arm(app, alarms, now)
        } catch (_: Throwable) {}
    }

    /** Just before each prayer, as it begins, and when "now" gives way to the countdown. */
    private fun aroundPrayers(context: Context, now: Long, zone: ZoneId): List<Alarm> {
        val data = WidgetData(context.getSharedPreferences(WidgetData.PREFS, 0))
        if (!data.bool("prayerOn")) return emptyList()
        val today = Instant.ofEpochMilli(now).atZone(zone).toLocalDate()
        val prayers = PrayerTimes.around(context, data, today) ?: NurPrayerWidgetProvider.saved(data, zone)
        return prayers.flatMap {
            listOf(
                Alarm(it.at - 15_000, true),
                Alarm(it.at - 10_000, false),
                Alarm(it.at + 30_000, false),
                Alarm(it.at + 300_000, true),
                Alarm(it.at + 330_000, false),
            )
        }
    }

    /** A new day for both widgets, the next two midnights. */
    private fun afterMidnights(now: Long, zone: ZoneId): List<Alarm> {
        val today = Instant.ofEpochMilli(now).atZone(zone).toLocalDate()
        return (1L..2L).flatMap {
            val midnight = today.plusDays(it).atStartOfDay(zone).toInstant().toEpochMilli()
            listOf(Alarm(midnight + 5_000, true), Alarm(midnight + 60_000, false))
        }
    }

    private fun arm(context: Context, alarms: List<Alarm>, now: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        // The next 36 hours, one alarm per moment (important if any at that moment is).
        val due = TreeMap<Long, Boolean>()
        for (a in alarms) {
            if (a.at > now + 1_000 && a.at < now + 129_600_000) due[a.at] = (due[a.at] ?: false) || a.important
        }
        val restricted = Build.VERSION.SDK_INT >= 28 &&
            try { (context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager)?.isBackgroundRestricted ?: false } catch (_: Throwable) { false }
        val exact = Build.VERSION.SDK_INT < 31 || alarmManager.canScheduleExactAlarms()
        val updated = try { context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime } catch (_: Throwable) { 0L }
        val signature = buildString {
            append(updated).append('|').append(restricted).append('|').append(exact).append('|')
            for ((at, important) in due) append(at).append(if (important) "!," else ",")
        }

        val prefs = context.getSharedPreferences(PREFS, 0)
        val last = due.keys.lastOrNull()
        if (signature == prefs.getString("signature", null) && (last == null || intent(context, last, false) != null)) return

        for (at in prefs.getString("armed", "").orEmpty().split(',').mapNotNull { it.toLongOrNull() }) {
            if (at in due) continue
            intent(context, at, false)?.let { alarmManager.cancel(it); it.cancel() }
        }
        // Restricted in the background: an alarm clock is the one alarm Android still delivers.
        val show = if (!restricted) null else try {
            PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        } catch (_: Throwable) {
            null
        }
        for ((at, important) in due) {
            val wake = intent(context, at, true) ?: continue
            try {
                when {
                    important && show != null -> try {
                        alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), wake)
                    } catch (_: SecurityException) {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
                    }
                    exact -> alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
                    else -> alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, wake)
                }
            } catch (_: IllegalStateException) {
            } catch (_: SecurityException) {}
        }
        prefs.edit().putString("signature", signature).putString("armed", due.keys.joinToString(",")).apply()
    }

    /** The alarm for [at]; with [create] false, only if it is still armed. */
    private fun intent(context: Context, at: Long, create: Boolean): PendingIntent? {
        val intent = Intent(context, NurPrayerAlarmReceiver::class.java)
            .setAction(ACTION)
            .setData(Uri.fromParts("nur-prayer", at.toString(), null))
        val flags = (if (create) PendingIntent.FLAG_UPDATE_CURRENT else PendingIntent.FLAG_NO_CREATE) or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, (at xor (at ushr 32)).toInt(), intent, flags)
    }
}
