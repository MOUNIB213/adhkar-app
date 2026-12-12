package com.mounibdev.adhkar

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/** خدمة أمامية تشغّل الأذان كاملًا بـUSAGE_ALARM حتى والتطبيق مغلق. */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopPlayback()
            return START_NOT_STICKY
        }
        val sound = intent?.getStringExtra("sound") ?: "adhan"
        val title = intent?.getStringExtra("title") ?: "حان وقت الصلاة"
        val body = intent?.getStringExtra("body") ?: "حيّ على الصلاة"
        startForegroundWith(title, body)
        play(sound)
        return START_NOT_STICKY
    }

    private fun startForegroundWith(title: String, body: String) {
        val manager = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID, "تشغيل الأذان", NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "إشعار أثناء سماع الأذان مع زر إيقاف"
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(channel)
        }
        val open = PendingIntent.getActivity(
            this, 9101, Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stop = PendingIntent.getService(
            this, 9102,
            Intent(this, AdhanService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION") Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(open)
            .setOngoing(true)
            .setCategory(Notification.CATEGORY_ALARM)
            .addAction(android.R.drawable.ic_media_pause, "إيقاف الأذان", stop)
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(
                NOTIFICATION_ID, notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun play(sound: String) {
        stopPlayerOnly()
        val resId = resources.getIdentifier(sound, "raw", packageName)
            .takeIf { it != 0 }
            ?: resources.getIdentifier("adhan", "raw", packageName)
        if (resId == 0) { stopPlayback(); return }
        val power = getSystemService(PowerManager::class.java)
        wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "adhkar:adhan")
            .apply { acquire(10 * 60 * 1000L) }
        player = MediaPlayer().apply {
            setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            val afd = resources.openRawResourceFd(resId)
            setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            setOnCompletionListener { stopPlayback() }
            setOnErrorListener { _, _, _ -> stopPlayback(); true }
            prepare()
            start()
        }
    }

    private fun stopPlayerOnly() {
        try { player?.stop() } catch (_: Exception) {}
        player?.release()
        player = null
        try { if (wakeLock?.isHeld == true) wakeLock?.release() } catch (_: Exception) {}
        wakeLock = null
    }

    private fun stopPlayback() {
        stopPlayerOnly()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    override fun onDestroy() {
        stopPlayerOnly()
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "adhan_playback_v2"
        private const val NOTIFICATION_ID = 9100
        const val ACTION_STOP = "com.mounibdev.adhkar.STOP_ADHAN"

        fun start(context: Context, sound: String, title: String, body: String) {
            val intent = Intent(context, AdhanService::class.java).apply {
                putExtra("sound", sound)
                putExtra("title", title)
                putExtra("body", body)
            }
            if (Build.VERSION.SDK_INT >= 26) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            try {
                context.startService(
                    Intent(context, AdhanService::class.java)
                        .setAction(ACTION_STOP),
                )
            } catch (_: Exception) {
                // الخدمة غير مشغّلة أصلًا.
            }
        }
    }
}
