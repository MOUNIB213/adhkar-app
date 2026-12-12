package com.mounibdev.adhkar

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.PowerManager
import android.provider.Settings
import org.json.JSONArray
import org.json.JSONObject
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // قناة ودجت الصلاة القادمة: التطبيق يدفع النصوص،
        // نحفظها في SharedPreferences ونحدّث الودجت فورًا.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mounibdev.adhkar/widget",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    val prefs = getSharedPreferences(
                        NextPrayerWidgetProvider.PREFS,
                        Context.MODE_PRIVATE,
                    )
                    prefs.edit()
                        .putString(
                            NextPrayerWidgetProvider.KEY_PRAYER_NAME,
                            call.argument<String>("prayerName"),
                        )
                        .putString(
                            NextPrayerWidgetProvider.KEY_PRAYER_TIME,
                            call.argument<String>("timeText"),
                        )
                        .putString(
                            NextPrayerWidgetProvider.KEY_WILAYA_NAME,
                            call.argument<String>("wilayaName"),
                        )
                        .putString(
                            NextPrayerWidgetProvider.KEY_TIMES,
                            call.argument<String>("timesLine"),
                        )
                        .putString(
                            NextPrayerWidgetProvider.KEY_HIJRI,
                            call.argument<String>("hijriLine"),
                        )
                        .apply()
                    NextPrayerWidgetProvider.updateAll(this)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        // قناة الأذان الأصلي: جدولة/اختبار/إيقاف/حالة البطارية.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.mounibdev.adhkar/adhan",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "schedule" -> {
                    // false عند الفشل كي يجدول Dart إشعار القناة احتياطًا.
                    try {
                        val list = call.argument<List<Map<String, Any?>>>("alarms")
                            ?: emptyList()
                        val array = JSONArray()
                        for (item in list) array.put(JSONObject(item))
                        AdhanAlarmScheduler.scheduleAll(this, array)
                        result.success(true)
                    } catch (e: Exception) {
                        android.util.Log.e(AdhanService.TAG, "schedule failed", e)
                        result.success(false)
                    }
                }
                "playNow" -> {
                    // ok تعني بدء الخدمة فقط؛ يتحقق Dart من التشغيل
                    // الفعلي بـisPlaying بعد مهلة قصيرة (v4.1.1).
                    val error = AdhanService.start(
                        this,
                        call.argument<String>("sound") ?: "adhan",
                        call.argument<String>("title") ?: "اختبار الأذان",
                        call.argument<String>("body") ?: "",
                    )
                    result.success(mapOf("ok" to (error == null), "error" to error))
                }
                "isPlaying" -> {
                    result.success(
                        mapOf(
                            "playing" to AdhanService.isPlayingState,
                            "error" to AdhanService.lastError,
                            "volumeRaised" to AdhanService.volumeRaised,
                        ),
                    )
                }
                "stop" -> {
                    AdhanService.stop(this)
                    result.success(true)
                }
                "status" -> {
                    val power = getSystemService(PowerManager::class.java)
                    result.success(
                        mapOf(
                            "batteryUnrestricted" to
                                power.isIgnoringBatteryOptimizations(packageName),
                            "playing" to AdhanService.isPlayingState,
                            "error" to AdhanService.lastError,
                        ),
                    )
                }
                "requestBatteryUnrestricted" -> {
                    try {
                        startActivity(
                            Intent(
                                Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    } catch (_: Exception) {
                        startActivity(
                            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
                        )
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
