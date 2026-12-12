package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import java.time.LocalDate

/** The home screen widget for today's walk: how far, and what's next. */
class NurWidgetProvider : NurWidget(::render) {
    companion object {
        fun render(context: Context, manager: AppWidgetManager, ids: IntArray, prefs: SharedPreferences) {
            val data = WidgetData(prefs)
            val (font, fontMuted) = data.font to data.fontMuted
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
                NurWidget.paintBackground(views, R.id.nur_widget_bg, data)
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
