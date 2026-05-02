package com.khoolb.apsync

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Renders today's classes onto the home-screen widget.
 *
 * Data is pushed from Dart via the home_widget package into SharedPreferences:
 *   - "today_body": String. Multi-line "08:30 — DV101 · A101"
 *   - "today_date": String. e.g. "Fri, 2 May"
 */
class TodayWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        manager: AppWidgetManager,
        ids: IntArray
    ) {
        val prefs: SharedPreferences = HomeWidgetPlugin.getData(context)
        val body = prefs.getString("today_body", null)
            ?: context.getString(R.string.widget_no_classes)
        val date = prefs.getString("today_date", null)
            ?: SimpleDateFormat("EEE, d MMM", Locale.getDefault()).format(Date())

        for (id in ids) {
            val views = RemoteViews(context.packageName, R.layout.today_widget)
            views.setTextViewText(R.id.widget_body, body)
            views.setTextViewText(R.id.widget_date, date)

            // Tap widget → open app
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
