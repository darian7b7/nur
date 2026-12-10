package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.LocalDate

/** The home screen widget for today's walk: how far, and what's next. */
class NurWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        try { render(context, appWidgetManager, appWidgetIds, widgetData) } catch (_: Throwable) {}
        PrayerAlarms.schedule(context)
    }

    override fun onEnabled(context: Context) = PrayerAlarms.schedule(context)

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        PrayerAlarms.schedule(context)
    }

    companion object {
        fun render(context: Context, manager: AppWidgetManager, ids: IntArray, prefs: SharedPreferences) {
            val data = WidgetData(prefs)
            val font = data.int("font", 0xFFF4F1EA.toInt())
            val fontMuted = data.int("fontMuted", 0xB3F4F1EA.toInt())
            // Past midnight without Nūr opened: the new day's text Nūr left ready.
            val walkDay = data.string("walkDay")
            val newDay = walkDay.isNotEmpty() && walkDay != LocalDate.now().toString() && data.string("walkNewDayDistance").isNotEmpty()
            val label = data.string(if (newDay) "walkNewDayLabel" else "label")
            val distance = data.string(if (newDay) "walkNewDayDistance" else "distance")
            val sub = data.string(if (newDay) "walkNewDaySub" else "sub")
            val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.nur_widget)
                views.setOnClickPendingIntent(R.id.nur_widget_root, open)
                views.setInt(R.id.nur_widget_root, "setLayoutDirection", if (data.bool("rtl")) 1 else 0)
                views.setInt(R.id.nur_widget_bg, "setColorFilter", data.int("bg", 0xFF0E1430.toInt()))
                views.setInt(R.id.nur_widget_bg, "setImageAlpha", data.int("bgAlpha", 255))
                views.setTextViewText(R.id.nur_widget_label, label)
                views.setTextColor(R.id.nur_widget_label, fontMuted)
                views.setTextViewText(R.id.nur_widget_distance, distance)
                views.setTextColor(R.id.nur_widget_distance, font)
                views.setTextViewText(R.id.nur_widget_sub, sub)
                views.setTextColor(R.id.nur_widget_sub, fontMuted)
                try { manager.updateAppWidget(id, views) } catch (_: Throwable) {}
            }
        }
    }
}
