package com.lisan.lisan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** ويدجت «كلمة اليوم» على الشاشة الرئيسية للهاتف */
class WordWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.word_widget).apply {
                setTextViewText(R.id.w_word, widgetData.getString("word", "Mada"))
                setTextViewText(R.id.w_ar, widgetData.getString("ar", "كلمة اليوم"))
                setTextViewText(R.id.w_ex, widgetData.getString("ex", ""))
                setOnClickPendingIntent(R.id.w_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
