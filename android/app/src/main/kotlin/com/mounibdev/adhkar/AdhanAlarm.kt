package com.mounibdev.adhkar

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/** جدولة أذان أصلية: AlarmManager + خدمة تشغيل، لا صوت قناة طويل. */
object AdhanAlarmScheduler {
    const val PREFS = "adhan_alarms"
    private const val KEY_ALARMS = "alarms_json"

    fun scheduleAll(context: Context, alarms: JSONArray) {
        cancelStored(context)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString(KEY_ALARMS, alarms.toString()).apply()
        scheduleStored(context)
    }

    fun scheduleStored(context: Context) {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_ALARMS, "[]") ?: "[]"
        val alarms = try { JSONArray(raw) } catch (_: Exception) { JSONArray() }
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        for (i in 0 until alarms.length()) {
            val alarm = alarms.optJSONObject(i) ?: continue
            val at = alarm.optLong("atMillis")
            if (at <= now) continue
            val pending = pendingIntent(context, alarm)
            val exact = Build.VERSION.SDK_INT < 31 || manager.canScheduleExactAlarms()
            try {
                if (exact) {
                    val show = PendingIntent.getActivity(
                        context, alarm.optInt("id"),
                        Intent(context, MainActivity::class.java),
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                    manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), pending)
                } else {
                    // بلا إذن دقة: أقرب ما يمكن دون إسقاط الأذان.
                    manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                }
            } catch (_: SecurityException) {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            }
        }
    }

    private fun cancelStored(context: Context) {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_ALARMS, "[]") ?: "[]"
        val alarms = try { JSONArray(raw) } catch (_: Exception) { JSONArray() }
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (i in 0 until alarms.length()) {
            val alarm = alarms.optJSONObject(i) ?: continue
            val pending = pendingIntent(context, alarm)
            manager.cancel(pending)
            pending.cancel()
        }
    }

    private fun pendingIntent(context: Context, alarm: JSONObject): PendingIntent {
        val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            putExtra("title", alarm.optString("title", "حان وقت الصلاة"))
            putExtra("body", alarm.optString("body", "حيّ على الصلاة"))
            putExtra("sound", alarm.optString("sound", "adhan"))
            putExtra("prayerKey", alarm.optString("prayerKey", ""))
        }
        return PendingIntent.getBroadcast(
            context,
            alarm.optInt("id"),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}

class AdhanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AdhanService.start(
            context,
            intent.getStringExtra("sound") ?: "adhan",
            intent.getStringExtra("title") ?: "حان وقت الصلاة",
            intent.getStringExtra("body") ?: "حيّ على الصلاة",
        )
    }
}

/** إعادة الجدولة بعد الإقلاع/تحديث التطبيق/تغيير الوقت أو المنطقة. */
class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AdhanAlarmScheduler.scheduleStored(context)
    }
}
