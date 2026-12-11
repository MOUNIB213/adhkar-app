package com.mounibdev.adhkar

import android.content.Context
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
    }
}
