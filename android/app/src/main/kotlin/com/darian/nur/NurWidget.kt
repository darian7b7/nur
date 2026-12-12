package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** What both home screen widgets share: [render] draws them from what Nūr saved, and PrayerAlarms
 *  stays armed for as long as either is on the home screen. */
abstract class NurWidget(
    private val render: (Context, AppWidgetManager, IntArray, SharedPreferences) -> Unit,
) : HomeWidgetProvider() {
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
        /** The widget's background [image]: the theme's colour, as see-through as chosen. */
        fun paintBackground(views: RemoteViews, image: Int, data: WidgetData) {
            views.setInt(image, "setColorFilter", data.int("bg", 0xFF0E1430.toInt()))
            views.setInt(image, "setImageAlpha", data.int("bgAlpha", 255))
        }
    }
}
