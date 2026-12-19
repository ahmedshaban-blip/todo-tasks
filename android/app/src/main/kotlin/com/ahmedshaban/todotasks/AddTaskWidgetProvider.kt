package com.ahmedshaban.todotasks

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * The one home-screen widget: a button that opens the app with the quick add
 * field focused.
 *
 * It shows no tasks and reads nothing. A widget that listed tasks would need
 * its own copy of the data and a background sync, which is a second app in
 * disguise; a tap that lands in the real quick add field is the whole job.
 */
class AddTaskWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_add_task)
            views.setTextViewText(
                R.id.widget_add_task_label,
                context.getString(R.string.widget_add_task),
            )
            val intent = Intent(context, MainActivity::class.java).apply {
                action = MainActivity.ACTION_QUICK_ADD
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_add_task_root, pending)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
