package com.lisan.lisan

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * ويدجيت Mada على الشاشة الرئيسية (الوحيد في قائمة الأدوات).
 * يرسم تصميم Mada الشامل 4×2؛ وأي ويدجيت قديم موضوع على الشاشة يتحوّل له تلقائيًا.
 */
class WordWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { MadaWidgetProvider.render(context, appWidgetManager, it, widgetData) }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        MadaWidgetProvider.forget(context, appWidgetIds)
    }
}
