package com.mounibdev.adhkar

import android.content.Context

/**
 * أصوات الأذان المحلية (res/raw) — إشارات مباشرة R.raw.* عمدًا:
 * الوصول بالاسم فقط (resources.getIdentifier) جعل تقليص الموارد في
 * بناء الإصدار يحذف الملفات لأن لا مرجع مباشرًا لها في الكود، فظهر
 * على جهاز المستخدم: raw resource missing: adhan_andrewler.
 * الإشارة المباشرة تُبقي المورد في الـAPK دائمًا.
 */
object AdhanSounds {
    private val byName: Map<String, Int> = mapOf(
        "adhan" to R.raw.adhan,
        "adhan_azeez" to R.raw.adhan_azeez,
        "adhan_andrewler" to R.raw.adhan_andrewler,
        "adhan_makkah" to R.raw.adhan_makkah,
        "adhan_aishatu" to R.raw.adhan_aishatu,
    )

    /** معرّف مورد الصوت، أو الأذان الافتراضي، أو 0 إن تعذّر كل شيء. */
    fun resId(context: Context, sound: String): Int {
        byName[sound]?.let { return it }
        // احتياط أخير لأي اسم مستقبلي غير معروف هنا.
        val id = context.resources.getIdentifier(sound, "raw", context.packageName)
        return if (id != 0) id else (byName["adhan"] ?: 0)
    }
}
