package com.mounibdev.adhkar

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import java.io.File

/**
 * خدمة أمامية تشغّل الأذان كاملًا بـUSAGE_ALARM حتى والتطبيق مغلق.
 *
 * v4.1.1 (إصلاح الصمت): كل خطوة داخل try/catch مع تسجيل بوسم
 * [TAG]، والتشغيل بثلاثة مسارات متتالية (URI ثم MediaPlayer.create
 * ثم openRawResourceFd مع فحص null) لأن المورد المضغوط في APK يجعل
 * openRawResourceFd يعيد null فينهار التشغيل بصمت. تُرفع درجة صوت
 * المنبه إن كانت صفرًا، وتُحفظ الحالة في [isPlayingState]/[lastError]
 * ليستعلم عنها Flutter ويشغّل احتياطيًا عند الفشل. الإيقاف عبر
 * BroadcastReceiver لا PendingIntent.getService (قيود الخلفية).
 * كل الأصوات ملفات محلية في res/raw — لا شبكة إطلاقًا.
 *
 * v5.0.0 (فشل مؤكد على Infinix X6528/أندرويد 13 رغم نجاح الاحتياطي):
 * الاحتياطي الذي عمل يشغّل ملفًا مستخرجًا من مسار ملف، بينما
 * المسارات الأصلية كلها من مورد raw مضغوط. صار المسار الأول نسخ
 * المورد إلى كاش التطبيق والتشغيل من ملف فعلي، والتشغيل كله على
 * خيط خلفي بعد startForeground حتى لا يحجب prepare() البطيء على
 * معالج Unisoc الخيط الرئيسي فيُقتل/يتأخر بدء الخدمة.
 */
class AdhanService : Service() {
    private var player: MediaPlayer? = null

    // AudioFocusRequest موجود من API 26 فقط؛ يُحفظ كـAny ويُحوَّل
    // داخل فرع SDK>=26 حتى لا يُلمس النوع على أجهزة أقدم.
    private var focusRequest: Any? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        instance = this
        Log.d(TAG, "onCreate")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        instance = this
        val sound = intent?.getStringExtra("sound") ?: "adhan"
        val title = intent?.getStringExtra("title") ?: "حان وقت الصلاة"
        val body = intent?.getStringExtra("body") ?: "حيّ على الصلاة"
        Log.d(TAG, "onStartCommand action=${intent?.action} sound=$sound")
        if (intent?.action == ACTION_STOP) {
            stoppedByUser = true
            stopPlayback()
            return START_NOT_STICKY
        }
        stoppedByUser = false
        lastError = null
        volumeRaised = false
        isPlayingState = false
        try {
            // فشل الإشعار/المقدمة لا يجب أن يمنع الصوت نفسه.
            startForegroundWith(title, body)
            // التشغيل على خيط خلفي: prepare() المتزامن على الخيط
            // الرئيسي قد يحجبه ثوانيَ على أجهزة بطيئة (Unisoc) فيتأخر
            // ردّ isPlaying أو تُقتل الخدمة قبل ثبوت الصوت.
            Thread {
                try {
                    ensureAlarmVolume()
                    val ok = play(sound)
                    isPlayingState = ok
                    if (!ok) {
                        if (lastError == null) {
                            lastError = "playback did not start"
                        }
                        Log.e(TAG, "playback failed: $lastError")
                        stopPlayback()
                    } else {
                        Log.d(TAG, "adhan playing sound=$sound")
                    }
                } catch (e: Exception) {
                    lastError =
                        "play thread: ${e.javaClass.simpleName}: ${e.message}"
                    Log.e(TAG, "play thread failed", e)
                    stopPlayback()
                }
            }.start()
        } catch (e: Exception) {
            lastError = "onStartCommand: ${e.javaClass.simpleName}: ${e.message}"
            Log.e(TAG, "onStartCommand failed", e)
            try {
                stopPlayback()
            } catch (e2: Exception) {
                Log.e(TAG, "stopPlayback after failure also failed", e2)
            }
        }
        return START_NOT_STICKY
    }

    /** إن كان صوت المنبه صفرًا فالأذان صامت مهما صحّ التشغيل: ارفعه. */
    private fun ensureAlarmVolume() {
        try {
            val audio = getSystemService(AudioManager::class.java)
            val current = audio.getStreamVolume(AudioManager.STREAM_ALARM)
            val max = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            Log.d(TAG, "alarm volume=$current/$max")
            if (current == 0 && max > 0) {
                val target = maxOf(1, (max * 3 + 4) / 5) // ~60%
                audio.setStreamVolume(AudioManager.STREAM_ALARM, target, 0)
                volumeRaised = true
                Log.d(TAG, "alarm volume was 0, raised to $target/$max")
            }
        } catch (e: Exception) {
            // وضع «عدم الإزعاج» قد يمنع التغيير؛ لا نوقف الأذان بسببه.
            Log.e(TAG, "ensureAlarmVolume failed", e)
        }
    }

    private fun startForegroundWith(title: String, body: String): Boolean {
        return try {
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
            // الإيقاف عبر Broadcast: getService من إشعار قد يصطدم
            // بقيود بدء الخدمة من الخلفية فيُبتلع بصمت.
            val stop = PendingIntent.getBroadcast(
                this, 9102,
                Intent(this, AdhanStopReceiver::class.java).setAction(ACTION_STOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val builder = if (Build.VERSION.SDK_INT >= 26) {
                Notification.Builder(this, CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION") Notification.Builder(this)
            }
            val notification = builder
                // لا R.mipmap.ic_launcher: أيقونة تكيفية (anydpi-v26)
                // قد يرفضها النظام كأيقونة صغيرة فيسقط startForeground
                // قبل أي صوت. أيقونة نظام مضمونة الصلاحية.
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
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
            Log.d(TAG, "startForeground ok")
            true
        } catch (e: Exception) {
            // نسجّل ونكمل نحو التشغيل: الصوت أهم من الإشعار.
            Log.e(TAG, "startForeground failed, continuing to playback", e)
            if (lastError == null) {
                lastError = "startForeground: ${e.javaClass.simpleName}: ${e.message}"
            }
            false
        }
    }

    private fun alarmAttributes(): AudioAttributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()

    private fun requestAudioFocus(attrs: AudioAttributes) {
        try {
            val audio = getSystemService(AudioManager::class.java)
            val result = if (Build.VERSION.SDK_INT >= 26) {
                val request = AudioFocusRequest.Builder(
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                ).setAudioAttributes(attrs).build()
                focusRequest = request
                audio.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                audio.requestAudioFocus(
                    null, AudioManager.STREAM_ALARM,
                    AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
                )
            }
            Log.d(TAG, "audio focus result=$result")
        } catch (e: Exception) {
            Log.e(TAG, "requestAudioFocus failed (continuing)", e)
        }
    }

    private fun abandonAudioFocus() {
        try {
            val audio = getSystemService(AudioManager::class.java)
            if (Build.VERSION.SDK_INT >= 26) {
                (focusRequest as? AudioFocusRequest)?.let {
                    audio.abandonAudioFocusRequest(it)
                }
            } else {
                @Suppress("DEPRECATION") audio.abandonAudioFocus(null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "abandonAudioFocus failed", e)
        }
        focusRequest = null
    }

    private fun attachListeners(p: MediaPlayer) {
        p.setOnCompletionListener {
            Log.d(TAG, "playback completed")
            isPlayingState = false
            stopPlayback()
        }
        p.setOnErrorListener { _, what, extra ->
            lastError = "MediaPlayer error what=$what extra=$extra"
            Log.e(TAG, lastError ?: "MediaPlayer error")
            isPlayingState = false
            stopPlayback()
            true
        }
    }

    /** يجرّب المسارات الثلاثة حتى يثبت isPlaying فعليًا. */
    private fun play(sound: String): Boolean {
        stopPlayerOnly()
        // v5.2.0: صوت منزَّل من الإنترنت — مسار ملف مطلق داخل
        // مستندات التطبيق؛ يُشغَّل من الملف مباشرة دون إنترنت.
        if (sound.startsWith("/")) {
            val file = File(sound)
            if (!file.exists() || file.length() == 0L) {
                lastError = "downloaded adhan file missing: $sound"
                Log.e(TAG, lastError ?: "downloaded adhan missing")
                return false
            }
            val attrs = alarmAttributes()
            requestAudioFocus(attrs)
            return try {
                val p = MediaPlayer()
                p.setAudioAttributes(attrs)
                p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
                p.setDataSource(file.absolutePath)
                attachListeners(p)
                p.prepare()
                p.start()
                if (p.isPlaying) {
                    player = p
                    Log.d(TAG, "playing downloaded adhan file")
                    true
                } else {
                    lastError = "downloaded file not playing after start"
                    p.release()
                    false
                }
            } catch (e: Exception) {
                lastError = "downloaded file: ${e.javaClass.simpleName}: ${e.message}"
                Log.e(TAG, "downloaded adhan failed", e)
                false
            }
        }
        // إشارة مباشرة R.raw.* عبر AdhanSounds: getIdentifier وحده
        // جعل تقليص الموارد يحذف ملفات الأذان من بناء الإصدار.
        val resId = AdhanSounds.resId(this, sound)
        if (resId == 0) {
            lastError = "raw resource missing: $sound"
            Log.e(TAG, lastError ?: "raw resource missing")
            return false
        }
        Log.d(TAG, "play sound=$sound resId=$resId")
        val attrs = alarmAttributes()
        requestAudioFocus(attrs)

        // المسار 0 (v5.0.0، الأول): نسخ المورد إلى كاش التطبيق
        // والتشغيل من ملف فعلي — نفس ما يفعله الاحتياطي الناجح على
        // Infinix X6528، بينما فشلت مسارات مورد raw المضغوط هناك.
        try {
            val file = extractToCache(sound, resId)
            if (file != null) {
                val p = MediaPlayer()
                p.setAudioAttributes(attrs)
                p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
                p.setDataSource(file.absolutePath)
                attachListeners(p)
                p.prepare()
                p.start()
                if (p.isPlaying) {
                    player = p
                    Log.d(TAG, "playing via cache file ${file.name}")
                    return true
                }
                Log.e(TAG, "cache file path: isPlaying=false after start")
                lastError = "cache file path not playing after start"
                p.release()
            }
        } catch (e: Exception) {
            lastError = "cache file path: ${e.javaClass.simpleName}: ${e.message}"
            Log.e(TAG, "cache file path failed", e)
        }

        // المسار 1: URI android.resource — يعمل حتى لو كان المورد
        // مضغوطًا داخل APK (سبب الصمت المرجّح في v4.1.0).
        try {
            val p = MediaPlayer()
            p.setAudioAttributes(attrs)
            p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
            val uri = Uri.parse("android.resource://$packageName/$resId")
            p.setDataSource(this, uri)
            attachListeners(p)
            p.prepare()
            p.start()
            if (p.isPlaying) {
                player = p
                Log.d(TAG, "playing via android.resource URI")
                return true
            }
            Log.e(TAG, "URI path: start() returned but isPlaying=false")
            lastError = "URI path not playing after start"
            p.release()
        } catch (e: Exception) {
            lastError = "URI path: ${e.javaClass.simpleName}: ${e.message}"
            Log.e(TAG, "URI path failed", e)
        }

        // المسار 2: MediaPlayer.create الجاهز.
        try {
            val p = MediaPlayer.create(this, resId)
            if (p == null) {
                Log.e(TAG, "MediaPlayer.create returned null")
                lastError = "MediaPlayer.create returned null"
            } else {
                try {
                    p.setAudioAttributes(attrs)
                } catch (e: Exception) {
                    Log.e(TAG, "setAudioAttributes after create failed", e)
                }
                try {
                    p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
                } catch (e: Exception) {
                    Log.e(TAG, "setWakeMode after create failed", e)
                }
                attachListeners(p)
                p.start()
                if (p.isPlaying) {
                    player = p
                    Log.d(TAG, "playing via MediaPlayer.create")
                    return true
                }
                Log.e(TAG, "create path: isPlaying=false after start")
                lastError = "create path not playing after start"
                p.release()
            }
        } catch (e: Exception) {
            lastError = "create path: ${e.javaClass.simpleName}: ${e.message}"
            Log.e(TAG, "create path failed", e)
        }

        // المسار 3: openRawResourceFd مع فحص null صريح (قد يعيد
        // null للمورد المضغوط — كان ينهار هنا بصمت في v4.1.0).
        try {
            val afd = resources.openRawResourceFd(resId)
            if (afd == null) {
                Log.e(TAG, "openRawResourceFd returned null (compressed resource?)")
                lastError = "openRawResourceFd returned null"
            } else {
                val p = MediaPlayer()
                p.setAudioAttributes(attrs)
                p.setWakeMode(this, PowerManager.PARTIAL_WAKE_LOCK)
                p.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                attachListeners(p)
                p.prepare()
                p.start()
                if (p.isPlaying) {
                    player = p
                    Log.d(TAG, "playing via openRawResourceFd")
                    return true
                }
                Log.e(TAG, "afd path: isPlaying=false after start")
                lastError = "afd path not playing after start"
                p.release()
            }
        } catch (e: Exception) {
            lastError = "afd path: ${e.javaClass.simpleName}: ${e.message}"
            Log.e(TAG, "afd path failed", e)
        }
        abandonAudioFocus()
        return false
    }

    /** نسخ مورد raw إلى كاش التطبيق مرة واحدة (يُعاد إن تغيّر الحجم). */
    private fun extractToCache(sound: String, resId: Int): File? {
        return try {
            val file = File(cacheDir, "adhan_$sound.mp3")
            val expected = resources.openRawResourceFd(resId)?.length ?: -1L
            if (file.exists() && file.length() > 0 &&
                (expected <= 0 || file.length() == expected)
            ) {
                Log.d(TAG, "cache file ready: ${file.name} ${file.length()}B")
                return file
            }
            resources.openRawResource(resId).use { input ->
                file.outputStream().use { output -> input.copyTo(output) }
            }
            Log.d(TAG, "extracted $sound to cache: ${file.length()}B")
            if (file.length() > 0) file else null
        } catch (e: Exception) {
            Log.e(TAG, "extractToCache failed", e)
            if (lastError == null) {
                lastError = "extract: ${e.javaClass.simpleName}: ${e.message}"
            }
            null
        }
    }

    private fun stopPlayerOnly() {
        try {
            player?.stop()
        } catch (e: Exception) {
            Log.d(TAG, "player.stop ignored: ${e.message}")
        }
        try {
            player?.release()
        } catch (e: Exception) {
            Log.d(TAG, "player.release ignored: ${e.message}")
        }
        player = null
        abandonAudioFocus()
    }

    private fun stopPlayback() {
        Log.d(TAG, "stopPlayback")
        isPlayingState = false
        stopPlayerOnly()
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (e: Exception) {
            Log.e(TAG, "stopForeground failed", e)
        }
        stopSelf()
    }

    override fun onDestroy() {
        Log.d(TAG, "onDestroy")
        isPlayingState = false
        stopPlayerOnly()
        if (instance === this) instance = null
        super.onDestroy()
    }

    companion object {
        const val TAG = "AdhanDebug"
        private const val CHANNEL_ID = "adhan_playback_v2"
        private const val NOTIFICATION_ID = 9100
        const val ACTION_STOP = "com.mounibdev.adhkar.STOP_ADHAN"

        /** حالة قابلة للاستعلام من Flutter (MethodChannel isPlaying). */
        @Volatile var isPlayingState: Boolean = false
        @Volatile var lastError: String? = null
        @Volatile var volumeRaised: Boolean = false

        /** إيقاف مقصود من المستخدم: يمنع إشعار الاحتياط وقت الصلاة. */
        @Volatile var stoppedByUser: Boolean = false

        @Volatile private var instance: AdhanService? = null

        /** يعيد null عند نجاح بدء الخدمة، أو وصف الخطأ. */
        fun start(context: Context, sound: String, title: String, body: String): String? {
            return try {
                Log.d(TAG, "start service sound=$sound")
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
                null
            } catch (e: Exception) {
                // منها ForegroundServiceStartNotAllowedException (API 31+).
                lastError = "start service: ${e.javaClass.simpleName}: ${e.message}"
                Log.e(TAG, "start service failed", e)
                lastError
            }
        }

        /** إيقاف عبر Broadcast صريح للمستقبِل المسجّل في المانيفست. */
        fun stop(context: Context) {
            stoppedByUser = true
            try {
                Log.d(TAG, "sending stop broadcast")
                context.sendBroadcast(
                    Intent(context, AdhanStopReceiver::class.java)
                        .setAction(ACTION_STOP),
                )
            } catch (e: Exception) {
                Log.e(TAG, "stop broadcast failed", e)
            }
        }

        fun stopFromReceiver() {
            val service = instance
            if (service == null) {
                Log.d(TAG, "stop received but service not running")
                isPlayingState = false
                return
            }
            service.stopPlayback()
        }
    }
}

/** مستقبِل إيقاف الأذان (من إشعار الخدمة أو من Flutter). */
class AdhanStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(AdhanService.TAG, "stop broadcast received")
        AdhanService.stoppedByUser = true
        AdhanService.stopFromReceiver()
    }
}
