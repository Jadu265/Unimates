package com.example.unimatesapps

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews

class UnimatesWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "com.example.unimatesapps.widget"
        private const val KEY_CLASSES_COUNT = "classes_count"
        private const val KEY_ASSIGNMENTS_COUNT = "assignments_count"
        private const val KEY_TIMER_STATUS = "timer_status"

        fun updateAppWidget(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

            val classesCount = prefs.getInt(KEY_CLASSES_COUNT, 0)
            val assignmentsCount = prefs.getInt(KEY_ASSIGNMENTS_COUNT, 0)
            val timerStatus = prefs.getString(KEY_TIMER_STATUS, "Inactive") ?: "Inactive"

            // Create an Intent to launch MainActivity
            val intent = Intent(context, MainActivity::class.java)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            // Construct the RemoteViews object
            val views = RemoteViews(context.packageName, R.layout.widget_unimates).apply {
                setTextViewText(R.id.widget_title, "Uni Mate")
                setTextViewText(R.id.widget_classes_count, classesCount.toString())
                setTextViewText(R.id.widget_assignments_count, assignmentsCount.toString())
                setTextViewText(R.id.widget_timer_status, timerStatus)
                setOnClickPendingIntent(R.id.widget_container, pendingIntent)
            }

            // Instruct the widget manager to update the widget
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        fun updateWidgetData(context: Context, classesCount: Int, assignmentsCount: Int, timerStatus: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putInt(KEY_CLASSES_COUNT, classesCount)
                .putInt(KEY_ASSIGNMENTS_COUNT, assignmentsCount)
                .putString(KEY_TIMER_STATUS, timerStatus)
                .apply()

            // Update all widgets
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val componentName = android.content.ComponentName(context, UnimatesWidgetProvider::class.java)
            val appWidgetIds = appWidgetManager.getAppWidgetIds(componentName)

            for (appWidgetId in appWidgetIds) {
                updateAppWidget(context, appWidgetManager, appWidgetId)
            }
        }
    }
}
