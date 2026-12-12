package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import java.util.TimeZone

/** Redraws both widgets at the alarms PrayerAlarms arms, and after a reboot, an update, or a change of
 *  clock, time zone or exact-alarm permission; then arms the next alarms. */
class NurPrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == Intent.ACTION_TIMEZONE_CHANGED) TimeZone.setDefault(null)
        // Anything but our own alarm: arm everything again, whatever was armed before.
        if (intent.action != PrayerAlarms.ACTION) {
            try { context.applicationContext.getSharedPreferences(PrayerAlarms.PREFS, 0).edit().remove("signature").apply() } catch (_: Throwable) {}
            // A reboot or an update ends activity recognition's request: ask again if it was on.
            try { WalkDetection.restart(context) } catch (_: Throwable) {}
        }
        redraw(context, NurWidgetProvider::class.java, NurWidgetProvider::render)
        redraw(context, NurPrayerWidgetProvider::class.java, NurPrayerWidgetProvider::render)
        PrayerAlarms.schedule(context)
    }

    private fun redraw(
        context: Context,
        provider: Class<*>,
        render: (Context, AppWidgetManager, IntArray, android.content.SharedPreferences) -> Unit,
    ) {
        try {
            val app = context.applicationContext
            val manager = AppWidgetManager.getInstance(app) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(app, provider))
            if (ids.isNotEmpty()) render(app, manager, ids, app.getSharedPreferences(WidgetData.PREFS, 0))
        } catch (_: Throwable) {}
    }
}
