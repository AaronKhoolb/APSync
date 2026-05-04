package com.khoolb.apsync

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Renders today's classes onto the home-screen widget as a stack of cards.
 *
 * Data is pushed from Dart via the home_widget package into SharedPreferences:
 *   - "today_header_date": String. e.g. "4 May"
 *   - "today_header_day":  String. e.g. "Monday"
 *   - "today_entries":     String. One entry per line, fields separated by '|':
 *                          "08:30|10:30|AAPP002-4-2-IAI-T-13|B-08-09"
 */
class TodayWidgetProvider : AppWidgetProvider() {

    private data class Slot(
        val rowId: Int,
        val startId: Int,
        val endId: Int,
        val modIdViewId: Int,
        val roomId: Int,
    )

    private val slots = listOf(
        Slot(R.id.slot_1, R.id.slot_1_start, R.id.slot_1_end, R.id.slot_1_modid, R.id.slot_1_room),
        Slot(R.id.slot_2, R.id.slot_2_start, R.id.slot_2_end, R.id.slot_2_modid, R.id.slot_2_room),
        Slot(R.id.slot_3, R.id.slot_3_start, R.id.slot_3_end, R.id.slot_3_modid, R.id.slot_3_room),
        Slot(R.id.slot_4, R.id.slot_4_start, R.id.slot_4_end, R.id.slot_4_modid, R.id.slot_4_room),
    )

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)
        val now = Date()
        val headerDate = prefs.getString("today_header_date", null)
            ?: SimpleDateFormat("d MMM", Locale.getDefault()).format(now)
        val headerDay = prefs.getString("today_header_day", null)
            ?: SimpleDateFormat("EEEE", Locale.getDefault()).format(now)
        val rawEntries = prefs.getString("today_entries", null).orEmpty()

        val entries = rawEntries
            .split('\n')
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .map { it.split('|') }
            .filter { it.size >= 4 }

        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.today_widget)
            views.setTextViewText(R.id.widget_header_date, headerDate)
            views.setTextViewText(R.id.widget_header_day, headerDay)

            if (entries.isEmpty()) {
                views.setTextViewText(
                    R.id.widget_empty,
                    context.getString(R.string.widget_no_classes)
                )
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_empty, View.GONE)
            }

            slots.forEachIndexed { index, slot ->
                val entry = entries.getOrNull(index)
                if (entry == null) {
                    views.setViewVisibility(slot.rowId, View.GONE)
                } else {
                    views.setViewVisibility(slot.rowId, View.VISIBLE)
                    views.setTextViewText(slot.startId, entry[0])
                    views.setTextViewText(slot.endId, entry[1])
                    views.setTextViewText(slot.modIdViewId, entry[2])
                    views.setTextViewText(slot.roomId, entry[3])
                }
            }

            val intent = Intent(Intent.ACTION_VIEW, Uri.parse("apsync://home")).apply {
                setClassName(context.packageName, "com.khoolb.apsync.MainActivity")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val pi = PendingIntent.getActivity(
                context,
                id,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            views.setOnClickPendingIntent(R.id.widget_root, pi)

            manager.updateAppWidget(id, views)
        }
    }

    companion object {
        /** Trigger a manual refresh from anywhere in native code. */
        fun refreshAll(context: Context) {
            val intent = Intent(context, TodayWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            }
            val ids = AppWidgetManager.getInstance(context).getAppWidgetIds(
                ComponentName(context, TodayWidgetProvider::class.java)
            )
            intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            context.sendBroadcast(intent)
        }
    }
}
