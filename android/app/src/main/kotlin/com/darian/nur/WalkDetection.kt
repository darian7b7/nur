package com.darian.nur

import android.Manifest
import android.annotation.SuppressLint
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.SystemClock
import com.google.android.gms.location.ActivityRecognition
import com.google.android.gms.location.ActivityTransition
import com.google.android.gms.location.ActivityTransitionRequest
import com.google.android.gms.location.ActivityTransitionResult
import com.google.android.gms.location.DetectedActivity

/** When you start and stop walking or running, from Android's activity recognition (Google Play
 *  services), also while Nūr is closed: kept on the phone, the last two days, so that Nūr can tell a
 *  walk from steps around the house without Health Connect. On only while Nūr's outdoor filter is. */
object WalkDetection {
    private const val PREFS = "nur_walk_detection"
    private const val KEEP_MS = 48 * 3_600_000L
    private const val MAX = 400

    /** On: asks to be told (again: the same request replaces the last). False without the permission;
     *  "since" is kept once Google Play services has said yes. */
    @SuppressLint("MissingPermission")
    fun start(context: Context): Boolean {
        val app = context.applicationContext
        val prefs = app.getSharedPreferences(PREFS, 0)
        prefs.edit().putBoolean("wanted", true).apply()
        val permission = if (Build.VERSION.SDK_INT >= 29) Manifest.permission.ACTIVITY_RECOGNITION else "com.google.android.gms.permission.ACTIVITY_RECOGNITION"
        if (app.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) return false
        return try {
            val transitions = listOf(DetectedActivity.WALKING, DetectedActivity.RUNNING).flatMap { type ->
                listOf(ActivityTransition.ACTIVITY_TRANSITION_ENTER, ActivityTransition.ACTIVITY_TRANSITION_EXIT).map {
                    ActivityTransition.Builder().setActivityType(type).setActivityTransition(it).build()
                }
            }
            ActivityRecognition.getClient(app)
                .requestActivityTransitionUpdates(ActivityTransitionRequest(transitions), pendingIntent(app))
                .addOnSuccessListener { prefs.edit().putLong("since", System.currentTimeMillis()).apply() }
                .addOnFailureListener { prefs.edit().remove("since").apply() }
            true
        } catch (_: Throwable) {
            false
        }
    }

    /** Off: no longer told, and what was kept is forgotten. */
    fun stop(context: Context) {
        val app = context.applicationContext
        app.getSharedPreferences(PREFS, 0).edit().clear().apply()
        try { ActivityRecognition.getClient(app).removeActivityTransitionUpdates(pendingIntent(app)) } catch (_: Throwable) {}
    }

    /** After a reboot or an update Android has forgotten the request: asked again if it was on. */
    fun restart(context: Context) {
        if (context.applicationContext.getSharedPreferences(PREFS, 0).getBoolean("wanted", false)) start(context)
    }

    /** For Nūr: since when it is on (or null), and the events as [time, code, time, code, …]. */
    fun read(context: Context): Map<String, Any?> {
        val prefs = context.applicationContext.getSharedPreferences(PREFS, 0)
        val events = parse(prefs.getString("events", "").orEmpty()).flatMap { listOf(it.first, it.second.toLong()) }
        return mapOf("since" to (if (prefs.contains("since")) prefs.getLong("since", 0) else null), "events" to events)
    }

    /** Keeps what activity recognition told, with wall-clock times. */
    fun record(context: Context, intent: Intent) {
        val result = ActivityTransitionResult.extractResult(intent) ?: return
        val now = System.currentTimeMillis()
        val sinceBoot = SystemClock.elapsedRealtimeNanos()
        val add = result.transitionEvents.mapNotNull { e ->
            code(e.activityType, e.transitionType)?.let { now - (sinceBoot - e.elapsedRealTimeNanos) / 1_000_000 to it }
        }
        val prefs = context.applicationContext.getSharedPreferences(PREFS, 0)
        if (!prefs.getBoolean("wanted", false)) return
        prefs.edit().putString("events", merge(prefs.getString("events", "").orEmpty(), add, now)).apply()
    }

    /** 1 walking began, 2 walking ended, 3 running began, 4 running ended (lib/core/walk_timeline.dart's
     *  OnFoot); null for anything else. */
    fun code(activity: Int, transition: Int): Int? {
        val base = when (activity) {
            DetectedActivity.WALKING -> 1
            DetectedActivity.RUNNING -> 3
            else -> return null
        }
        return if (transition == ActivityTransition.ACTIVITY_TRANSITION_ENTER) base else base + 1
    }

    /** [stored] ("time:code,…") with [add]: in order, the last two days, at most [MAX]. */
    fun merge(stored: String, add: List<Pair<Long, Int>>, now: Long): String =
        (parse(stored) + add)
            .filter { it.first > now - KEEP_MS && it.first <= now + 60_000 && it.second in 1..4 }
            .distinct()
            .sortedBy { it.first }
            .takeLast(MAX)
            .joinToString(",") { "${it.first}:${it.second}" }

    fun parse(stored: String): List<Pair<Long, Int>> = stored.split(',').mapNotNull {
        val (t, c) = it.split(':').takeIf { p -> p.size == 2 } ?: return@mapNotNull null
        val time = t.toLongOrNull() ?: return@mapNotNull null
        val code = c.toIntOrNull() ?: return@mapNotNull null
        time to code
    }

    private fun pendingIntent(context: Context): PendingIntent = PendingIntent.getBroadcast(
        context,
        0,
        Intent(context, WalkDetectionReceiver::class.java),
        // Mutable: Google Play services adds the events to it.
        PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0),
    )
}

/** Where activity recognition tells, also while Nūr is closed. */
class WalkDetectionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try { WalkDetection.record(context, intent) } catch (_: Throwable) {}
    }
}
