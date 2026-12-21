package com.mounibdev.adhkar

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * جدولة أذان أصلية: AlarmManager + خدمة تشغيل، لا صوت قناة طويل.
 * كل شيء محلي (منبّه نظام + ملف res/raw) — يعمل دون إنترنت تمامًا.
 * إن لم يثبت تشغيل الخدمة بعد ثوانٍ يُنشر إشعار بقناة صوت الأذان
 * احتياطًا حتى لا يمر وقت الصلاة بصمت (v4.1.1).
 */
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
        try {
            val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                .getString(KEY_ALARMS, "[]") ?: "[]"
            val alarms = try { JSONArray(raw) } catch (_: Exception) { JSONArray() }
            val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val now = System.currentTimeMillis()
            var scheduled = 0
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
                    scheduled++
                } catch (e: SecurityException) {
                    Log.e(AdhanService.TAG, "exact alarm denied, inexact fallback", e)
                    manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
                    scheduled++
                }
            }
            Log.d(AdhanService.TAG, "scheduled $scheduled adhan alarms")
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "scheduleStored failed", e)
            throw e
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
        val sound = intent.getStringExtra("sound") ?: "adhan"
        val title = intent.getStringExtra("title") ?: "حان وقت الصلاة"
        val body = intent.getStringExtra("body") ?: "حيّ على الصلاة"
        Log.d(AdhanService.TAG, "alarm fired sound=$sound title=$title")
        val startError = AdhanService.start(context, sound, title, body)
        // تحقق بعد مهلة قصيرة: إن لم يعمل الأصلي ولم يوقفه المستخدم
        // عمدًا، انشر إشعار قناة الصوت احتياطًا (ملف محلي، بلا شبكة).
        val pending = goAsync()
        Handler(Looper.getMainLooper()).postDelayed({
            try {
                if (!AdhanService.isPlayingState && !AdhanService.stoppedByUser) {
                    Log.e(
                        AdhanService.TAG,
                        "native adhan not playing (startError=$startError " +
                            "lastError=${AdhanService.lastError}); backup notification",
                    )
                    showBackupNotification(context, sound, title, body)
                } else {
                    Log.d(
                        AdhanService.TAG,
                        "native adhan ok playing=${AdhanService.isPlayingState} " +
                            "stoppedByUser=${AdhanService.stoppedByUser}",
                    )
                }
            } catch (e: Exception) {
                Log.e(AdhanService.TAG, "backup check failed", e)
            } finally {
                pending.finish()
            }
        }, 4500L) // v5: التشغيل على خيط خلفي قد يثبت أبطأ على أجهزة ضعيفة
    }

    private fun showBackupNotification(
        context: Context,
        sound: String,
        title: String,
        body: String,
    ) {
        try {
            // v5.2.0: صوت منزَّل = مسار ملف مطلق.
            val soundUri: Uri? = if (sound.startsWith("/")) {
                Uri.fromFile(java.io.File(sound))
            } else {
                val resId = AdhanSounds.resId(context, sound)
                if (resId != 0) {
                    Uri.parse("android.resource://${context.packageName}/$resId")
                } else {
                    null
                }
            }
            val manager = context.getSystemService(NotificationManager::class.java)
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                .build()
            // قناة لكل صوت: قنوات أندرويد لا تبدّل صوتها بعد الإنشاء.
            val channelId = BACKUP_CHANNEL_ID + "_" +
                sound.substringAfterLast("/").substringBefore(".")
            if (Build.VERSION.SDK_INT >= 26) {
                val channel = NotificationChannel(
                    channelId, "الآذان عند دخول الوقت (احتياطي)",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "يُسمَع الآذان إن تعذّر تشغيله بالخدمة الأصلية"
                    if (soundUri != null) setSound(soundUri, attrs)
                    enableVibration(true)
                }
                manager.createNotificationChannel(channel)
            }
            val open = PendingIntent.getActivity(
                context, 9104, Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(context, channelId)
            } else {
                @Suppress("DEPRECATION") Notification.Builder(context).apply {
                    if (soundUri != null) {
                        @Suppress("DEPRECATION")
                        setSound(soundUri, AudioManager.STREAM_ALARM)
                    }
                }
            }
            val notification = builder
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(open)
                .setAutoCancel(true)
                .setCategory(Notification.CATEGORY_ALARM)
                .build()
            manager.notify(BACKUP_NOTIFICATION_ID, notification)
            Log.d(AdhanService.TAG, "backup notification posted sound=$sound")
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "backup notification failed", e)
        }
    }

    companion object {
        private const val BACKUP_CHANNEL_ID = "adhan_backup_v1"
        private const val BACKUP_NOTIFICATION_ID = 9103
    }
}

/** إعادة الجدولة بعد الإقلاع/تحديث التطبيق/تغيير الوقت أو المنطقة. */
class AdhanBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(AdhanService.TAG, "boot/time receiver: ${intent.action}")
        try {
            AdhanAlarmScheduler.scheduleStored(context)
        } catch (e: Exception) {
            Log.e(AdhanService.TAG, "reschedule after boot failed", e)
        }
    }
}
