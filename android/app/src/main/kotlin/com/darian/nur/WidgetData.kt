package com.darian.nur

import android.content.SharedPreferences

/** What Nūr saved for the widgets (home_widget's preferences), read safely: a wrong or missing value
 *  gives the default. */
class WidgetData(prefs: SharedPreferences) {
    val all: Map<String, *> = try { prefs.all } catch (_: Throwable) { emptyMap<String, Any?>() }

    fun int(key: String, default: Int): Int = (all[key] as? Number)?.toInt() ?: default
    fun long(key: String): Long = (all[key] as? Number)?.toLong() ?: -1L
    fun bool(key: String): Boolean = all[key] as? Boolean ?: false
    fun string(key: String): String = all[key] as? String ?: ""

    companion object {
        const val PREFS = "HomeWidgetPreferences"
    }
}
