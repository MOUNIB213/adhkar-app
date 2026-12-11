package com.mounibdev.adhkar

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/**
 * ودجت «الصلاة القادمة» (v1.2.0).
 *
 * النصوص تأتي من التطبيق عبر MethodChannel (MainActivity يحفظها في
 * SharedPreferences باسم [PREFS])؛ الودجت نفسه لا يحسب المواقيت.
 * يُحدَّث فورًا عند كل دفع من التطبيق، ودوريًا كل 30 دقيقة
 * (updatePeriodMillis في next_prayer_widget_info.xml) كي لا يبقى
 * عالقًا على صلاة مضت إن لم يُفتح التطبيق — لكن النص يبقى آخر
 * ما دفعه التطبيق حتى يُفتح من جديد.
 */
class NextPrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            updateWidget(context, appWidgetManager, id)
        }
    }

    companion object {
        const val PREFS = "adhkar_widget"
        const val KEY_PRAYER_NAME = "prayer_name"
        const val KEY_PRAYER_TIME = "prayer_time"
        const val KEY_WILAYA_NAME = "wilaya_name"
        const val KEY_TIMES = "times_line"
        const val KEY_HIJRI = "hijri_line"

        /** تحديث كل نسخ الودجت الآن (يستدعيها MainActivity بعد الحفظ). */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, NextPrayerWidgetProvider::class.java),
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val prayerName = prefs.getString(KEY_PRAYER_NAME, null)
            val prayerTime = prefs.getString(KEY_PRAYER_TIME, null)
            val wilayaName = prefs.getString(KEY_WILAYA_NAME, null)

            val views = RemoteViews(context.packageName, R.layout.widget_next_prayer)
            if (prayerName.isNullOrBlank() || prayerTime.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_prayer_name, "الصلاة القادمة")
                views.setTextViewText(R.id.widget_prayer_time, "--:--")
                views.setTextViewText(
                    R.id.widget_wilaya,
                    "افتح التطبيق لتحديث المواقيت",
                )
            } else {
                views.setTextViewText(R.id.widget_prayer_name, prayerName)
                views.setTextViewText(R.id.widget_prayer_time, prayerTime)
                views.setTextViewText(R.id.widget_wilaya, wilayaName ?: "")
                views.setTextViewText(
                    R.id.widget_times,
                    prefs.getString(KEY_TIMES, "") ?: "",
                )
                views.setTextViewText(
                    R.id.widget_hijri,
                    prefs.getString(KEY_HIJRI, "") ?: "",
                )
            }

            // النقر يفتح التطبيق.
            val intent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pending = PendingIntent.getActivity(
                context,
                widgetId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)

            manager.updateAppWidget(widgetId, views)
        }
    }
}
