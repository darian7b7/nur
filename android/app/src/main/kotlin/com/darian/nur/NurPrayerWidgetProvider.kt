package com.darian.nur

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.Locale

/** The prayer times widget: the five prayers, and the next one counting down. Its times are calculated
 *  here (PrayerTimes), and PrayerAlarms wakes it at each prayer, so it stays right while Nūr is closed. */
class NurPrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        try { render(context, appWidgetManager, appWidgetIds, widgetData) } catch (_: Throwable) {}
        PrayerAlarms.schedule(context)
    }

    override fun onEnabled(context: Context) = PrayerAlarms.schedule(context)

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        PrayerAlarms.schedule(context)
    }

    private enum class Hero { COUNTDOWN, NOW, STALE }

    companion object {
        private val chips = intArrayOf(R.id.nur_prayer_chip_0, R.id.nur_prayer_chip_1, R.id.nur_prayer_chip_2, R.id.nur_prayer_chip_3, R.id.nur_prayer_chip_4)
        private val labels = intArrayOf(R.id.nur_prayer_label_0, R.id.nur_prayer_label_1, R.id.nur_prayer_label_2, R.id.nur_prayer_label_3, R.id.nur_prayer_label_4)
        private val times = intArrayOf(R.id.nur_prayer_time_0, R.id.nur_prayer_time_1, R.id.nur_prayer_time_2, R.id.nur_prayer_time_3, R.id.nur_prayer_time_4)
        private const val GOLD = 0xFFE8B95A.toInt()

        /** Prayer [index]'s name on [day]: Jumu'ah instead of Dhuhr on Fridays. */
        fun label(data: WidgetData, index: Int, day: LocalDate): String {
            if (index != 1) return data.string("prayerLabel$index")
            val dhuhr = data.string("prayerLabelDhuhr").ifEmpty { data.string("prayerLabel1") }
            if (day.dayOfWeek == DayOfWeek.FRIDAY) data.string("prayerLabelJumuah").ifEmpty { null }?.let { return it }
            return dhuhr
        }

        /** The times Nūr saved, for when they can't be calculated here. */
        fun saved(data: WidgetData, zone: ZoneId): List<Prayer> {
            val saved = ArrayList<Prayer>(6)
            for (i in 0 until 5) {
                val at = data.long("prayerAt$i")
                if (at > 0) saved += Prayer(at, i, Instant.ofEpochMilli(at).atZone(zone).toLocalDate())
            }
            val tomorrowFajr = data.long("prayerTomorrowFajrAt")
            if (tomorrowFajr > 0) saved += Prayer(tomorrowFajr, 0, Instant.ofEpochMilli(tomorrowFajr).atZone(zone).toLocalDate())
            return saved.sortedBy { it.at }
        }

        fun render(context: Context, manager: AppWidgetManager, ids: IntArray, prefs: SharedPreferences) {
            val data = WidgetData(prefs)
            val on = data.bool("prayerOn")
            val rtl = if (data.bool("rtl")) 1 else 0
            val font = data.int("font", 0xFFF4F1EA.toInt())
            val fontMuted = data.int("fontMuted", 0xB3F4F1EA.toInt())
            val now = System.currentTimeMillis()
            val zone = ZoneId.systemDefault()
            val today = Instant.ofEpochMilli(now).atZone(zone).toLocalDate()

            val names = Array(5) { label(data, it, today) }
            val clock = Array(5) { data.string("prayerTime$it") }
            val prayers: List<Prayer> = if (!on) {
                emptyList()
            } else {
                PrayerTimes.around(context, data, today)?.also { calculated ->
                    for (p in calculated) {
                        if (p.day != today) continue
                        val t = Instant.ofEpochMilli(p.at).atZone(zone)
                        clock[p.index] = String.format(Locale.ROOT, "%02d:%02d", t.hour, t.minute)
                    }
                } ?: saved(data, zone).also { for (i in 0 until 5) names[i] = data.string("prayerLabel$i") }
            }

            // The big line: a prayer that has just begun, or the next one counting down.
            var hero = Hero.STALE
            var heroName = label(data, 0, today)
            var highlight = 4
            var remaining = 0L
            if (on) {
                val justBegun = prayers.lastOrNull { now >= it.at && now - it.at < 300_000 }
                val next = prayers.firstOrNull { it.at > now }
                val current = prayers.lastOrNull { it.at <= now }
                val recent = prayers.lastOrNull { now >= it.at && now - it.at < 1_800_000 }
                when {
                    justBegun != null -> { hero = Hero.NOW; heroName = label(data, justBegun.index, justBegun.day); highlight = justBegun.index }
                    next != null && next.at - now <= 15_000 -> { hero = Hero.NOW; heroName = label(data, next.index, next.day); highlight = next.index }
                    next != null -> { hero = Hero.COUNTDOWN; heroName = label(data, next.index, next.day); highlight = current?.index ?: 4; remaining = next.at - now }
                    recent != null -> { hero = Hero.NOW; heroName = label(data, recent.index, recent.day); highlight = recent.index }
                }
            }

            val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.nur_prayer_widget)
                views.setOnClickPendingIntent(R.id.nur_prayer_widget_root, open)
                views.setInt(R.id.nur_prayer_widget_root, "setLayoutDirection", rtl)
                views.setInt(R.id.nur_prayer_widget_content, "setLayoutDirection", rtl)
                views.setInt(R.id.nur_prayer_widget_row, "setLayoutDirection", rtl)
                views.setInt(R.id.nur_prayer_widget_bg, "setColorFilter", data.int("bg", 0xFF0E1430.toInt()))
                views.setInt(R.id.nur_prayer_widget_bg, "setImageAlpha", data.int("bgAlpha", 255))
                views.setViewVisibility(R.id.nur_prayer_widget_content, if (on) View.VISIBLE else View.GONE)
                views.setViewVisibility(R.id.nur_prayer_widget_off, if (on) View.GONE else View.VISIBLE)
                if (on) {
                    views.setInt(R.id.nur_prayer_panel_bg, "setColorFilter", data.int("panel", 0xFF2A3263.toInt()))
                    views.setInt(R.id.nur_prayer_panel_bg, "setImageAlpha", data.int("panelAlpha", 153))
                    views.setTextViewText(R.id.nur_prayer_hero_caption, data.string("prayerHeroCaption"))
                    views.setTextColor(R.id.nur_prayer_hero_caption, fontMuted)
                    views.setTextViewText(R.id.nur_prayer_hero_name, heroName)
                    views.setTextColor(R.id.nur_prayer_hero_name, font)
                    when (hero) {
                        // Counts down by itself, with ten seconds' grace for the alarm that redraws it.
                        Hero.COUNTDOWN -> {
                            val format = data.string("prayerCountdownFormat").ifEmpty { "%s" }
                            views.setChronometer(R.id.nur_prayer_hero_countdown, SystemClock.elapsedRealtime() + remaining + 10_000, format, true)
                            views.setChronometerCountDown(R.id.nur_prayer_hero_countdown, true)
                        }
                        Hero.NOW -> views.setChronometer(R.id.nur_prayer_hero_countdown, SystemClock.elapsedRealtime(), data.string("prayerNowCaption"), false)
                        Hero.STALE -> views.setChronometer(R.id.nur_prayer_hero_countdown, SystemClock.elapsedRealtime(), "—", false)
                    }
                    views.setTextColor(R.id.nur_prayer_hero_countdown, GOLD)
                    views.setViewVisibility(R.id.nur_prayer_hero_countdown, View.VISIBLE)
                    for (i in 0 until 5) {
                        views.setTextViewText(labels[i], names[i])
                        views.setTextColor(labels[i], fontMuted)
                        views.setTextViewText(times[i], clock[i])
                        views.setTextColor(times[i], font)
                        views.setInt(chips[i], "setBackgroundResource", if (i == highlight) R.drawable.nur_widget_chip_highlight else 0)
                    }
                } else {
                    views.setTextViewText(R.id.nur_prayer_widget_off, data.string("prayerOffText"))
                    views.setTextColor(R.id.nur_prayer_widget_off, fontMuted)
                }
                try { manager.updateAppWidget(id, views) } catch (_: Throwable) {}
            }
        }
    }
}
