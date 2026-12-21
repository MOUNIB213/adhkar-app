/// تنبيهات الصلاة المحلية (v1.2.0) + تحديث ودجت الشاشة الرئيسية،
/// وتذكيرات v1.3.0: سورة الكهف صباح الجمعة، وأذكار الصباح/المساء.
///
/// - التخطيط دالة نقية [planNotifications] قابلة للاختبار: 7 أيام،
///   الصلوات الخمس فقط (دون الشروق)، المستقبل فقط، معرّفات ثابتة.
/// - الجدولة بـflutter_local_notifications: تنبيهات «قبل» والكهف
///   والأذكار غير دقيقة ([AndroidScheduleMode.inexactAllowWhileIdle])
///   وقد تتأخر دقائق في توفير الطاقة. أما تنبيه «عند دخول الوقت»
///   (v1.4.0) فيُجدول دقيقًا ([AndroidScheduleMode.exactAllowWhileIdle])
///   إن مُنح إذن SCHEDULE_EXACT_ALARM — يُطلب من الإعدادات فقط —
///   وإلا رجع لغير الدقيق تلقائيًا دون كسر أي تنبيه.
/// - الآذان (v4.1.0): لم يعد صوت إشعار طويلًا فقط؛ فبعض الشركات
///   تقطع أصوات القنوات الطويلة أو تكتمها بإعدادات القناة. يُجدول
///   الآن منبّه أندرويد أصلي يوقظ خدمة أمامية تشغّل الملف كاملًا
///   بـUSAGE_ALARM مع زر إيقاف، ويُعاد بعد الإقلاع/تغيير الوقت.
///   إشعار flutter_local_notifications يبقى احتياطًا إن تعذّر الأصلي.
/// - إصلاح الصمت (v4.1.1): اختبار الأذان يتحقق من التشغيل الفعلي
///   بعد مهلة، وإن تعذّر الأصلي شغّل نسخة asset محلية بـaudioplayers
///   وأعاد نتيجة وصفية تعرضها الإعدادات. كل أصوات الأذان ملفات
///   داخل التطبيق (res/raw + assets/adhan) والجدولة والتشغيل
///   والاختبار بلا أي شبكة — الأذان يعمل دون إنترنت تمامًا.
/// - مفتاحا «قبل/عند» محفوظان هنا مباشرة في SharedPreferences
///   (لا في app_state) بمفتاحين خاصين، افتراضيًا مفعّلان.
/// - الودجت: قناة MethodChannel ترسل الصلاة القادمة للجانب الأصلي
///   الذي يحفظها ويطلب تحديث الودجت فورًا.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'app_state.dart';
import 'prayer.dart';
import 'prayer_times_source.dart';

/// تنبيه واحد مخطَّط (قبل الصلاة أو عند دخول وقتها).
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    required this.prayerKey,
    required this.isBefore,
    String? payload,
  }) : payload = payload ?? prayerKey;

  /// معرّف ثابت: نفس الصلاة/اليوم/النوع ⇒ نفس المعرّف عبر إعادة الجدولة.
  final int id;
  final String title;
  final String body;

  /// لحظة التنبيه كوقت جداري محلي (بتوقيت الجزائر كما يحسبه prayer.dart).
  final DateTime at;
  final String prayerKey;
  final bool isBefore;

  /// حمولة النقر: مفتاح صلاة، أو `kahf`، أو `adhkar:morning` /
  /// `adhkar:evening` (توجيهها في main.dart).
  final String payload;

  @override
  String toString() => 'PlannedNotification($id, $at, $title)';
}

/// تخطيط نقي لتنبيهات الأيام السبعة القادمة (اليوم + 6).
///
/// - الصلوات الخمس فقط؛ الشروق مستبعَد دائمًا.
/// - [before]: تنبيه قبل الصلاة بـ[remindBeforeMinutes] دقيقة؛
///   إن كانت الدقائق 0 لا يُنشأ تنبيه «قبل» (كان سيطابق «عند»).
/// - [atTime]: تنبيه عند دخول الوقت.
/// - المستقبل فقط بالنسبة إلى [now]، مرتّبة زمنيًا.
List<PlannedNotification> planNotifications({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  required int remindBeforeMinutes,
  required bool atTime,
  required bool before,
  int days = 7,
  Map<String, int> offsetsMinutes = const {},
  Set<String> disabledPrayers = const {},
  PrayerTimesCache? timesCache,
}) {
  final planned = <PlannedNotification>[];
  final today = DateTime(now.year, now.month, now.day);
  for (var offset = 0; offset < days; offset++) {
    final date = today.add(Duration(days: offset));
    // رقم اليوم منذ الحقبة: أساس المعرّف الثابت.
    final dayNumber = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(DateTime.utc(1970)).inDays;
    final events = resolvedPrayerEventsForDay(
      date: date,
      place: wilaya,
      method: method,
      asrFactor: asrFactor,
      offsetsMinutes: offsetsMinutes,
      cache: timesCache,
      now: now,
    );
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (!event.info.isPrayer) continue; // الشروق ليس صلاة.
      if (disabledPrayers.contains(event.info.key)) continue;
      final baseId = dayNumber * 20 + i * 2;
      if (before && remindBeforeMinutes > 0) {
        final at = event.at.subtract(Duration(minutes: remindBeforeMinutes));
        if (at.isAfter(now)) {
          planned.add(
            PlannedNotification(
              id: baseId,
              title: 'اقترب وقت صلاة ${event.info.name}',
              body:
                  'بعد $remindBeforeMinutes دقيقة • ${event.timeText} '
                  '— ${wilaya.name}',
              at: at,
              prayerKey: event.info.key,
              isBefore: true,
            ),
          );
        }
      }
      if (atTime && event.at.isAfter(now)) {
        planned.add(
          PlannedNotification(
            id: baseId + 1,
            title: 'حان وقت صلاة ${event.info.name}',
            body: '${wilaya.name} • ${event.timeText} — حيّ على الصلاة',
            at: event.at,
            prayerKey: event.info.key,
            isBefore: false,
          ),
        );
      }
    }
  }
  planned.sort((a, b) => a.at.compareTo(b.at));
  return planned;
}

/// نوع التنبيه عند الجدولة: عادي، أو «عند الوقت»، أو آذان كامل.
enum NotificationKind { normal, atTime, adhan }

/// تصنيف نقي قابل للاختبار: الآذان لتنبيه «عند دخول الوقت» فقط
/// (لا «قبل» ولا الكهف/الأذكار) وإن كان مفتاحه مفعّلًا.
NotificationKind notificationKindFor(
  PlannedNotification n, {
  required bool adhanEnabled,
  Set<String>? adhanPrayers,
  bool soundEnabled = true,
}) {
  final isAtTimePrayer =
      !n.isBefore &&
      n.payload == n.prayerKey &&
      n.prayerKey != kahfPayload &&
      !n.prayerKey.startsWith('adhkar:');
  if (!isAtTimePrayer) return NotificationKind.normal;
  final prayerEnabled = adhanPrayers?.contains(n.prayerKey) ?? true;
  return adhanEnabled && prayerEnabled && soundEnabled
      ? NotificationKind.adhan
      : NotificationKind.atTime;
}

/// صوت أذان قابل للاختيار. المصادر والتراخيص موثقة في
/// ADHAN_SOUNDS.md؛ لا صوت مولّد ولا من مصدر محمي.
class AdhanSound {
  const AdhanSound({
    required this.id,
    required this.name,
    required this.description,
    required this.resource,
    required this.channelId,
    this.filePath,
    this.downloadUrl,
  });
  final String id;
  final String name;
  final String description;

  /// اسم ملف res/raw دون امتداد، أو null لخيار التنبيه فقط.
  final String? resource;

  /// قناة مستقلة لكل صوت (قنوات أندرويد لا تبدّل صوتها بعد الإنشاء).
  final String channelId;

  /// مسار ملف منزَّل من الإنترنت (v5.2.0) داخل مستندات التطبيق.
  final String? filePath;

  /// رابط التحميل في الكتالوج (لأصوات لم تُنزَّل بعد).
  final String? downloadUrl;

  bool get isSilent => resource == null && filePath == null;
  bool get isDownloaded => filePath != null;

  /// ما يُمرَّر للخدمة الأصلية: مسار الملف أو اسم مورد raw.
  String? get nativeKey => filePath ?? resource;

  /// نسخة asset المحلية للتشغيل الاحتياطي داخل التطبيق (v4.1.1):
  /// نفس ملف res/raw تمامًا، بلا أي شبكة.
  String? get assetPath => resource == null ? null : 'adhan/$resource.mp3';
}

/// نتيجة اختبار/معاينة الأذان (v4.1.1): وصفية لا مجرد true/false،
/// كي تعرض الإعدادات ما حدث فعلًا بدل الصمت المربك.
enum AdhanTestOutcome { native, fallback, failed, silent }

class AdhanTestResult {
  const AdhanTestResult(this.outcome, {this.error});
  final AdhanTestOutcome outcome;

  /// سبب فشل التشغيل الأصلي باختصار (إن وُجد).
  final String? error;

  bool get ok =>
      outcome == AdhanTestOutcome.native ||
      outcome == AdhanTestOutcome.fallback;

  String get message => switch (outcome) {
    AdhanTestOutcome.native => 'الأذان يعمل الآن',
    AdhanTestOutcome.fallback =>
      'تعذّر التشغيل الأصلي${error == null ? '' : ' ($error)'}، '
          'شُغّل احتياطيًا من داخل التطبيق',
    AdhanTestOutcome.silent => 'الصوت الحالي: بدون صوت — تنبيه فقط',
    AdhanTestOutcome.failed =>
      'تعذّر تشغيل الأذان${error == null ? '' : ': $error'}',
  };
}

/// مشغّل احتياطي قابل للحقن في الاختبارات؛ يعيد true إن بدأ الصوت.
typedef AdhanFallbackPlay = Future<bool> Function(AdhanSound sound);
typedef AdhanFallbackStop = Future<void> Function();

const List<AdhanSound> adhanSounds = [
  AdhanSound(
    id: 'beautiful',
    name: 'الأذان الحالي',
    description: 'Beautiful adhan — Adam-synagda (CC0)',
    resource: 'adhan',
    channelId: 'adhan_at_time_v2_beautiful',
  ),
  AdhanSound(
    id: 'azeez',
    name: 'أذان قصير — عاقب عزيز',
    description: 'The Adhan — Aaqib Azeez / Atcovi (CC0)',
    resource: 'adhan_azeez',
    channelId: 'adhan_at_time_v2_azeez',
  ),
  AdhanSound(
    id: 'andrewler',
    name: 'أذان هادئ — أندرولر',
    description: 'Azan.ogg — Andrewler (CC BY-SA 4.0)',
    resource: 'adhan_andrewler',
    channelId: 'adhan_at_time_v2_andrewler',
  ),
  AdhanSound(
    id: 'makkah',
    name: 'أذان الحرم المكي',
    description: 'Adhan, Great Mosque of Mecca — Seyfula Islam (CC BY 3.0)',
    resource: 'adhan_makkah',
    channelId: 'adhan_at_time_v2_makkah',
  ),
  AdhanSound(
    id: 'aishatu',
    name: 'أذان قصير — عائشة',
    description: 'Adhan — Aishatu98 (CC0)',
    resource: 'adhan_aishatu',
    channelId: 'adhan_at_time_v2_aishatu',
  ),
  AdhanSound(
    id: 'silent',
    name: 'بدون صوت — تنبيه فقط',
    description: 'إشعار عند دخول الوقت دون تشغيل أذان',
    resource: null,
    channelId: 'prayer_reminders',
  ),
];

/// أصوات نزّلها المستخدم من الإنترنت (v5.2.0) — تُسجَّل عند
/// الإقلاع من التفضيلات (انظر downloads.dart).
final List<AdhanSound> downloadedAdhanSounds = [];

void registerDownloadedAdhanSounds(List<AdhanSound> list) {
  downloadedAdhanSounds
    ..clear()
    ..addAll(list.where((s) => !adhanSounds.any((b) => b.id == s.id)));
}

/// كل الأصوات: المدمجة + المنزَّلة.
List<AdhanSound> get allAdhanSounds => [
  ...adhanSounds.where((s) => !s.isSilent),
  ...downloadedAdhanSounds,
  ...adhanSounds.where((s) => s.isSilent),
];

AdhanSound adhanSoundById(String? id) => allAdhanSounds.firstWhere(
  (sound) => sound.id == id,
  orElse: () => adhanSounds.first,
);

const List<String> adhanPrayerKeys = [
  'fajr',
  'dhuhr',
  'asr',
  'maghrib',
  'isha',
];

/// منبّهات الأذان الأصلية المخططة (نقية وقابلة للاختبار).
List<PlannedNotification> planAdhanAlarms({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
  required bool globalEnabled,
  required Set<String> enabledPrayers,
  required AdhanSound sound,
  int days = 7,
  PrayerTimesCache? timesCache,
}) {
  if (!globalEnabled || sound.isSilent || enabledPrayers.isEmpty) {
    return const [];
  }
  return planNotifications(
    now: now,
    wilaya: wilaya,
    method: method,
    asrFactor: asrFactor,
    remindBeforeMinutes: 0,
    atTime: true,
    before: false,
    days: days,
    offsetsMinutes: offsetsMinutes,
    timesCache: timesCache,
  ).where((n) => enabledPrayers.contains(n.prayerKey)).toList();
}

/// حالة أذونات الأذان لعرضها في الإعدادات.
class AdhanPermissionStatus {
  const AdhanPermissionStatus({
    required this.notifications,
    required this.exactAlarms,
    required this.batteryUnrestricted,
  });
  final bool notifications;
  final bool exactAlarms;
  final bool batteryUnrestricted;
}

/// حمولات نقر تذكيرات v1.3.0.
const String kahfPayload = 'kahf';
const String adhkarMorningPayload = 'adhkar:morning';
const String adhkarEveningPayload = 'adhkar:evening';

/// تخطيط نقي لتذكيرات الكهف والأذكار (v1.3.0).
///
/// - الكهف: الجمعة 09:00 وقتًا جداريًا محليًا؛ يُبحث عن أول جمعة
///   قادمة ضمن [days]+1 يومًا كي توجد دائمًا واحدة مجدولة حتى لو
///   كان اليوم جمعة بعد التاسعة (أفق الصلاة 7 أيام قد يفوّتها).
/// - أذكار الصباح: الفجر +30 دقيقة؛ أذكار المساء: العصر +30 دقيقة،
///   لكل يوم في الأفق، المستقبل فقط.
/// - المعرّفات في خانات اليوم نفسها: الصلاة تستخدم 0..11، وهذه
///   12 (كهف) و13 (صباح) و14 (مساء) — بلا تصادم.
List<PlannedNotification> planExtraReminders({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  required bool kahf,
  required bool morningAdhkar,
  required bool eveningAdhkar,
  int days = 7,
  Map<String, int> offsetsMinutes = const {},
  PrayerTimesCache? timesCache,
}) {
  final planned = <PlannedNotification>[];
  final today = DateTime(now.year, now.month, now.day);

  int dayNumberOf(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;

  if (kahf) {
    for (var offset = 0; offset <= days; offset++) {
      final date = today.add(Duration(days: offset));
      if (date.weekday != DateTime.friday) continue;
      final at = DateTime(date.year, date.month, date.day, 9);
      if (!at.isAfter(now)) continue;
      planned.add(
        PlannedNotification(
          id: dayNumberOf(date) * 20 + 12,
          title: 'سورة الكهف — نورٌ ما بين الجمعتين',
          body: 'اقرأ سورة الكهف اليوم، واضغط لفتحها في المصحف',
          at: at,
          prayerKey: kahfPayload,
          isBefore: false,
          payload: kahfPayload,
        ),
      );
      break; // أول جمعة قادمة فقط؛ تُجدَّد عند كل فتح للتطبيق.
    }
  }

  if (morningAdhkar || eveningAdhkar) {
    for (var offset = 0; offset < days; offset++) {
      final date = today.add(Duration(days: offset));
      final events = resolvedPrayerEventsForDay(
        date: date,
        place: wilaya,
        method: method,
        asrFactor: asrFactor,
        offsetsMinutes: offsetsMinutes,
        cache: timesCache,
        now: now,
      );
      for (final event in events) {
        final isMorning = event.info.key == 'fajr' && morningAdhkar;
        final isEvening = event.info.key == 'asr' && eveningAdhkar;
        if (!isMorning && !isEvening) continue;
        final at = event.at.add(const Duration(minutes: 30));
        if (!at.isAfter(now)) continue;
        planned.add(
          PlannedNotification(
            id: dayNumberOf(date) * 20 + (isMorning ? 13 : 14),
            title: isMorning ? 'أذكار الصباح' : 'أذكار المساء',
            body: isMorning
                ? 'حصّن يومك بأذكار الصباح — اضغط للفتح'
                : 'حصّن ليلتك بأذكار المساء — اضغط للفتح',
            at: at,
            prayerKey: isMorning ? adhkarMorningPayload : adhkarEveningPayload,
            isBefore: false,
            payload: isMorning ? adhkarMorningPayload : adhkarEveningPayload,
          ),
        );
      }
    }
  }

  planned.sort((a, b) => a.at.compareTo(b.at));
  return planned;
}

/// الصلاة القادمة فعليًا (تخطّي الشروق) — للودجت.
PrayerEvent nextActualPrayer({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
  PrayerTimesCache? timesCache,
}) {
  final today = DateTime(now.year, now.month, now.day);
  for (final offset in [0, 1]) {
    final date = today.add(Duration(days: offset));
    for (final e in resolvedPrayerEventsForDay(
      date: date,
      place: wilaya,
      method: method,
      asrFactor: asrFactor,
      offsetsMinutes: offsetsMinutes,
      cache: timesCache,
      now: now,
    )) {
      if (e.info.isPrayer && e.at.isAfter(now)) return e;
    }
  }
  // لا يحدث عمليًا: فجر الغد دائمًا بعد الآن.
  return resolvedPrayerEventsForDay(
    date: today.add(const Duration(days: 1)),
    place: wilaya,
    method: method,
    asrFactor: asrFactor,
    offsetsMinutes: offsetsMinutes,
    cache: timesCache,
    now: now,
  ).first;
}

class PrayerNotificationService {
  PrayerNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    MethodChannel? widgetChannel,
    MethodChannel? adhanChannel,
    AdhanFallbackPlay? fallbackPlay,
    AdhanFallbackStop? fallbackStop,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _widgetChannel =
           widgetChannel ?? const MethodChannel('com.mounibdev.adhkar/widget'),
       _adhanChannel =
           adhanChannel ?? const MethodChannel('com.mounibdev.adhkar/adhan'),
       _fallbackPlayOverride = fallbackPlay,
       _fallbackStopOverride = fallbackStop;

  static final PrayerNotificationService instance = PrayerNotificationService();

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _widgetChannel;
  final MethodChannel _adhanChannel;
  final AdhanFallbackPlay? _fallbackPlayOverride;
  final AdhanFallbackStop? _fallbackStopOverride;

  /// مشغّل الاحتياطي داخل التطبيق (يُنشأ عند الحاجة فقط).
  AudioPlayer? _fallbackPlayer;
  bool _initialized = false;

  static const String notifyBeforeKey = notifyBeforePrefKey;
  static const String notifyAtKey = notifyAtPrefKey;
  static const String adhanKey = adhanAtTimePrefKey;
  static const String kahfKey = kahfReminderPrefKey;
  static const String adhkarMorningKey = adhkarMorningPrefKey;
  static const String adhkarEveningKey = adhkarEveningPrefKey;

  /// معالج نقر الإشعارات (يضبطه MainShell): يستقبل الحمولة ويوجّه
  /// التبويب/الشاشة. إن نُقر قبل ضبطه تُحفظ الحمولة في [_pendingPayload].
  static void Function(String payload)? onPayload;
  static String? _pendingPayload;

  /// حمولة نقر وصلت قبل جاهزية الواجهة (إقلاع بارد من إشعار).
  static String? takePendingPayload() {
    final payload = _pendingPayload;
    _pendingPayload = null;
    return payload;
  }

  static void _routePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final handler = onPayload;
    if (handler != null) {
      handler(payload);
    } else {
      _pendingPayload = payload;
    }
  }

  static const String _channelId = 'prayer_reminders';
  static const String _channelName = 'تذكيرات الصلاة';
  static const String _adhanChannelName = 'الآذان عند دخول الوقت';
  static const String adhanSoundKey = 'adhkar:adhan:sound';
  static String adhanPrayerKey(String prayerKey) =>
      'adhkar:adhan:prayer:$prayerKey';

  // ---- مفتاحا قبل/عند (افتراضيًا مفعّلان) ----

  bool notifyBefore(SharedPreferences prefs) =>
      prefs.getBool(notifyBeforeKey) ?? true;

  bool notifyAt(SharedPreferences prefs) => prefs.getBool(notifyAtKey) ?? true;

  Future<void> setNotifyBefore(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, notifyBeforeKey, value);

  Future<void> setNotifyAt(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, notifyAtKey, value);

  /// الآذان الكامل عند دخول الوقت (v1.4.0، افتراضيًا مفعّل).
  bool adhanAtTime(SharedPreferences prefs) => prefs.getBool(adhanKey) ?? true;

  Future<void> setAdhanAtTime(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, adhanKey, value);

  /// أذان كل صلاة مستقلًا (افتراضيًا مفعّل للخمس).
  bool adhanForPrayer(SharedPreferences prefs, String prayerKey) =>
      prefs.getBool(adhanPrayerKey(prayerKey)) ?? true;

  Set<String> adhanEnabledPrayers(SharedPreferences prefs) => {
    for (final key in adhanPrayerKeys)
      if (adhanForPrayer(prefs, key)) key,
  };

  Future<void> setAdhanForPrayer(
    SharedPreferences prefs,
    String prayerKey,
    bool value,
  ) => _setToggle(prefs, adhanPrayerKey(prayerKey), value);

  AdhanSound adhanSound(SharedPreferences prefs) =>
      adhanSoundById(prefs.getString(adhanSoundKey));

  Future<void> setAdhanSound(SharedPreferences prefs, AdhanSound sound) async {
    await prefs.setString(adhanSoundKey, sound.id);
    await prefs.setInt(
      syncSettingsUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  // ---- مفاتيح v1.3.0: الكهف وأذكار الصباح/المساء (افتراضيًا مفعّلة،
  // مستقلة عن مفتاح تذكيرات الصلاة الرئيسي) ----

  bool kahfReminder(SharedPreferences prefs) => prefs.getBool(kahfKey) ?? true;

  bool adhkarMorningReminder(SharedPreferences prefs) =>
      prefs.getBool(adhkarMorningKey) ?? true;

  bool adhkarEveningReminder(SharedPreferences prefs) =>
      prefs.getBool(adhkarEveningKey) ?? true;

  Future<void> setKahfReminder(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, kahfKey, value);

  Future<void> setAdhkarMorningReminder(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, adhkarMorningKey, value);

  Future<void> setAdhkarEveningReminder(SharedPreferences prefs, bool value) =>
      _setToggle(prefs, adhkarEveningKey, value);

  /// حفظ مفتاح + ختم وقت الإعدادات لمزامنة الحساب (الأحدث يفوز).
  Future<void> _setToggle(
    SharedPreferences prefs,
    String key,
    bool value,
  ) async {
    await prefs.setBool(key, value);
    await prefs.setInt(
      syncSettingsUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  // ---- التهيئة والإذن ----

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) =>
          _routePayload(response.payload),
    );
    _initialized = true;
    // إقلاع بارد بنقر إشعار: الحمولة تُوجَّه عند جاهزية الواجهة.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _routePayload(launch?.notificationResponse?.payload);
      }
    } catch (_) {
      // منصة بلا دعم: لا حمولة إقلاع.
    }
  }

  /// طلب إذن POST_NOTIFICATIONS (أندرويد 13+). يرجع true إن مُنح
  /// أو إن لم يكن مطلوبًا على هذه المنصة/الإصدار.
  Future<bool> requestPermission() async {
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.requestNotificationsPermission() ?? true;
    } catch (e) {
      debugPrint('PrayerNotificationService.requestPermission: $e');
      return false;
    }
  }

  /// هل يُسمح بالمنبّهات الدقيقة؟ (أندرويد 12+؛ قبلها دائمًا true
  /// من النظام، وعلى غير أندرويد نرجع false فيُستخدم غير الدقيق.)
  Future<bool> canScheduleExact() async {
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// فتح شاشة إذن المنبّهات الدقيقة في إعدادات النظام.
  /// يُستدعى من الإعدادات فقط عند تفعيل الآذان/«عند الوقت».
  Future<void> requestExactAlarmsPermission() async {
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('PrayerNotificationService.requestExactAlarms: $e');
    }
  }

  Future<bool> notificationsEnabled() async {
    try {
      await initialize();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<AdhanPermissionStatus> adhanPermissionStatus() async {
    var battery = true;
    try {
      final status = await _adhanChannel.invokeMapMethod<String, Object?>(
        'status',
      );
      battery = status?['batteryUnrestricted'] == true;
    } catch (_) {
      // غير أندرويد/اختبارات.
    }
    return AdhanPermissionStatus(
      notifications: await notificationsEnabled(),
      exactAlarms: await canScheduleExact(),
      batteryUnrestricted: battery,
    );
  }

  Future<void> requestBatteryUnrestricted() async {
    try {
      await _adhanChannel.invokeMethod<void>('requestBatteryUnrestricted');
    } catch (e) {
      debugPrint('PrayerNotificationService.battery: $e');
    }
  }

  /// اختبار/معاينة فورية (v4.1.1): الخدمة الأصلية نفسها المستخدمة
  /// وقت الصلاة، ثم تحقق من التشغيل الفعلي بعد [verifyDelay]، وإن
  /// لم يعمل شُغّلت نسخة asset المحلية احتياطيًا بـaudioplayers.
  /// يعيد نتيجة وصفية لتعرضها الواجهة — لا صمت بلا تفسير بعد اليوم.
  /// كل المسارات محلية: لا شبكة في الاختبار ولا الجدولة ولا التشغيل.
  Future<AdhanTestResult> testAdhan(
    AdhanSound sound, {
    // مهلة تحقق كلية تُستطلع خلالها الحالة: بدء الخدمة على أجهزة
    // بطيئة (Infinix/Unisoc) قد يتجاوز فحصًا واحدًا بعد 800ms
    // فيُحكم بالفشل زورًا بينما الصوت في طريقه (v5.0.0).
    Duration verifyDelay = const Duration(milliseconds: 3200),
  }) async {
    if (sound.isSilent) {
      return const AdhanTestResult(AdhanTestOutcome.silent);
    }
    await _stopFallback();
    String? nativeError;
    try {
      final started = await _adhanChannel.invokeMapMethod<String, Object?>(
        'playNow',
        {
          'sound': sound.nativeKey,
          'title': 'اختبار الأذان',
          'body': sound.name,
        },
      );
      if (started?['ok'] == true) {
        final deadline = DateTime.now().add(verifyDelay);
        while (true) {
          final state = await _adhanChannel.invokeMapMethod<String, Object?>(
            'isPlaying',
          );
          if (state?['playing'] == true) {
            return const AdhanTestResult(AdhanTestOutcome.native);
          }
          nativeError = state?['error']?.toString() ?? 'لم يبدأ التشغيل الأصلي';
          if (!DateTime.now().isBefore(deadline)) break;
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      } else {
        nativeError = started?['error']?.toString() ?? 'تعذّر بدء خدمة الأذان';
      }
    } catch (e) {
      // قناة مفقودة/غير أندرويد/خطأ منصة: جرّب الاحتياطي.
      nativeError = e.toString();
      debugPrint('PrayerNotificationService.testAdhan native: $e');
    }
    try {
      final fallbackOk = await (_fallbackPlayOverride ?? _playFallback)(sound);
      if (fallbackOk) {
        return AdhanTestResult(AdhanTestOutcome.fallback, error: nativeError);
      }
    } catch (e) {
      debugPrint('PrayerNotificationService.testAdhan fallback: $e');
      nativeError = '$nativeError؛ الاحتياطي: $e';
    }
    return AdhanTestResult(AdhanTestOutcome.failed, error: nativeError);
  }

  /// تشغيل احتياطي من asset محلي بـUsage منبه حتى يُسمَع ولو كان
  /// مستوى صوت الوسائط منخفضًا. يعيد true إن ثبتت حالة التشغيل.
  Future<bool> _playFallback(AdhanSound sound) async {
    final asset = sound.assetPath;
    if (asset == null && sound.filePath == null) return false;
    final player = _fallbackPlayer ??= AudioPlayer();
    try {
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            usageType: AndroidUsageType.alarm,
            contentType: AndroidContentType.music,
            audioFocus: AndroidAudioFocus.gainTransient,
            stayAwake: true,
          ),
        ),
      );
    } catch (e) {
      // سياق الصوت تحسين لا شرط: أكمل بالافتراضي إن رفضته المنصة.
      debugPrint('PrayerNotificationService.fallbackContext: $e');
    }
    await player.play(
      sound.filePath != null
          ? DeviceFileSource(sound.filePath!)
          : AssetSource(asset!),
    );
    await Future<void>.delayed(const Duration(milliseconds: 400));
    return player.state == PlayerState.playing;
  }

  Future<void> _stopFallback() async {
    final override = _fallbackStopOverride;
    if (override != null) {
      try {
        await override();
      } catch (_) {}
      return;
    }
    try {
      await _fallbackPlayer?.stop();
    } catch (_) {}
  }

  /// إيقاف الأذان الأصلي والاحتياطي معًا.
  Future<void> stopAdhan() async {
    try {
      await _adhanChannel.invokeMethod<void>('stop');
    } catch (_) {}
    await _stopFallback();
  }

  Future<bool> _scheduleNativeAdhan(
    List<PlannedNotification> alarms,
    AdhanSound sound,
    tz.Location location,
  ) async {
    try {
      return await _adhanChannel.invokeMethod<bool>('schedule', {
            'alarms': [
              for (final n in alarms)
                {
                  'id': n.id,
                  'atMillis': tz.TZDateTime(
                    location,
                    n.at.year,
                    n.at.month,
                    n.at.day,
                    n.at.hour,
                    n.at.minute,
                  ).millisecondsSinceEpoch,
                  'title': n.title,
                  'body': n.body,
                  'sound': sound.nativeKey,
                  'prayerKey': n.prayerKey,
                },
            ],
          }) ??
          false;
    } catch (e) {
      debugPrint('PrayerNotificationService.nativeAdhan: $e');
      return false;
    }
  }

  // ---- الجدولة ----

  /// إلغاء الكل وإعادة الجدولة حسب إعدادات [app] الحالية،
  /// وتحديث الودجت دائمًا (حتى لو التنبيهات مطفأة).
  ///
  /// [requestPermission] يُمرَّر true فقط عند تفعيل المستخدم للتنبيهات
  /// من الإعدادات، كي لا يظهر طلب الإذن فجأة عند فتح التطبيق.
  /// على المنسّق استدعاؤها عند بدء التطبيق لتجديد أفق الـ7 أيام.
  Future<void> applySettings(
    AppController app, {
    bool requestPermission = false,
    DateTime? now,
  }) async {
    await updateWidgetData(app, now: now);
    try {
      await initialize();
      if (requestPermission) await this.requestPermission();
      await _plugin.cancelAll();
      final before = notifyBefore(app.prefs);
      final at = notifyAt(app.prefs);
      final effectiveNow = now ?? DateTime.now();
      final planned = <PlannedNotification>[
        // تنبيهات الصلاة خلف مفتاحها الرئيسي كما في v1.2.0.
        if (app.remindersEnabled && (before || at))
          ...planNotifications(
            now: effectiveNow,
            wilaya: app.place,
            method: app.method,
            asrFactor: app.asrFactor,
            remindBeforeMinutes: app.remindBefore,
            atTime: at,
            before: before,
            offsetsMinutes: app.prayerOffsets,
            disabledPrayers: app.disabledPrayerNotify,
            timesCache: app.prayerTimesCache,
          ),
        // الكهف/الأذكار بمفاتيحها المستقلة (v1.3.0).
        ...planExtraReminders(
          now: effectiveNow,
          wilaya: app.place,
          method: app.method,
          asrFactor: app.asrFactor,
          kahf: kahfReminder(app.prefs),
          morningAdhkar: adhkarMorningReminder(app.prefs),
          eveningAdhkar: adhkarEveningReminder(app.prefs),
          offsetsMinutes: app.prayerOffsets,
          timesCache: app.prayerTimesCache,
        ),
      ];
      final adhanEnabled = adhanAtTime(app.prefs);
      final enabledAdhanPrayers = adhanEnabledPrayers(app.prefs);
      final sound = adhanSound(app.prefs);
      var exact = await canScheduleExact();
      if (requestPermission && (at || adhanEnabled) && !exact) {
        await requestExactAlarmsPermission();
        exact = await canScheduleExact();
      }
      final algiers = tz.getLocation('Africa/Algiers');
      // الأذان مستقل عن مفتاحي التذكيرات و«عند الوقت»: إطفاء تنبيه
      // عادي لا يجب أن يلغي الأذان بصمت (سبب خفي لعدم الأذان).
      final adhanAlarms = planAdhanAlarms(
        now: effectiveNow,
        wilaya: app.place,
        method: app.method,
        asrFactor: app.asrFactor,
        offsetsMinutes: app.prayerOffsets,
        globalEnabled: adhanEnabled,
        enabledPrayers: enabledAdhanPrayers,
        sound: sound,
        timesCache: app.prayerTimesCache,
      );
      final nativeScheduled = await _scheduleNativeAdhan(
        adhanAlarms,
        sound,
        algiers,
      );
      final nativeIds = nativeScheduled
          ? adhanAlarms.map((n) => n.id).toSet()
          : const <int>{};
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'تنبيه قبل الصلاة وعند دخول وقتها',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      // احتياط فقط إن تعذّرت الخدمة الأصلية: قناة مستقلة لكل صوت.
      final adhanDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          sound.channelId,
          _adhanChannelName,
          channelDescription: 'يُسمَع الآذان كاملًا عند دخول وقت الصلاة',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          sound: sound.filePath != null
              ? UriAndroidNotificationSound('file://${sound.filePath}')
              : sound.resource == null
              ? null
              : RawResourceAndroidNotificationSound(sound.resource!),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: !sound.isSilent,
        ),
      );
      // إن كان «عند الوقت» مطفأً وتعذّر الأصلي، أضف احتياط الأذان.
      final toSchedule = <PlannedNotification>[
        ...planned.where((n) => !nativeIds.contains(n.id)),
        if (!nativeScheduled)
          ...adhanAlarms.where(
            (alarm) => !planned.any((n) => n.id == alarm.id),
          ),
      ];
      for (final n in toSchedule) {
        final kind = notificationKindFor(
          n,
          adhanEnabled: adhanEnabled,
          adhanPrayers: enabledAdhanPrayers,
          soundEnabled: !sound.isSilent,
        );
        final scheduledDate = tz.TZDateTime(
          algiers,
          n.at.year,
          n.at.month,
          n.at.day,
          n.at.hour,
          n.at.minute,
        );
        Future<void> schedule(AndroidScheduleMode mode) =>
            _plugin.zonedSchedule(
              id: n.id,
              title: n.title,
              body: n.body,
              scheduledDate: scheduledDate,
              notificationDetails: kind == NotificationKind.adhan
                  ? adhanDetails
                  : details,
              androidScheduleMode: mode,
              payload: n.payload,
            );
        try {
          await schedule(
            kind != NotificationKind.normal && exact
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
          );
        } catch (e) {
          // فشل تنبيه واحد (مثل سحب إذن الدقة) لا يلغي الباقي.
          debugPrint('schedule ${n.id}: $e');
          try {
            await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
          } catch (e2) {
            debugPrint('schedule fallback ${n.id}: $e2');
          }
        }
      }
    } catch (e) {
      // منصة بلا دعم/قناة مفقودة: لا نُسقط التطبيق بسبب تنبيه.
      debugPrint('PrayerNotificationService.applySettings: $e');
    }
  }

  /// اسم بديل مختصر لـ[applySettings] (إعادة جدولة).
  Future<void> reschedule(AppController app, {DateTime? now}) =>
      applySettings(app, now: now);

  // ---- الودجت ----

  /// حساب الصلاة القادمة من إعدادات [app] ودفعها إلى الودجت.
  /// آمن على أي منصة (يتجاهل غياب القناة الأصلية).
  Future<void> updateWidgetData(AppController app, {DateTime? now}) async {
    final next = nextActualPrayer(
      now: now ?? DateTime.now(),
      wilaya: app.place,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
      timesCache: app.prayerTimesCache,
    );
    final effectiveNow = now ?? DateTime.now();
    final events = app.prayerEvents(
      DateTime(effectiveNow.year, effectiveNow.month, effectiveNow.day),
    );
    await pushWidgetData(
      prayerName: next.info.name,
      timeText: next.timeText,
      wilayaName: app.place.name,
      timesLine: events
          .where((e) => e.info.isPrayer)
          .map((e) => '${e.info.name} ${e.timeText}')
          .join('  •  '),
      hijriLine: hijriString(effectiveNow),
    );
  }

  /// إرسال نصوص الودجت للجانب الأصلي (يحفظها ويحدّث الودجت فورًا).
  Future<void> pushWidgetData({
    required String prayerName,
    required String timeText,
    required String wilayaName,
    String timesLine = '',
    String hijriLine = '',
  }) async {
    try {
      await _widgetChannel.invokeMethod<void>('updateWidget', {
        'prayerName': prayerName,
        'timeText': timeText,
        'wilayaName': wilayaName,
        'timesLine': timesLine,
        'hijriLine': hijriLine,
      });
    } on MissingPluginException {
      // غير أندرويد/اختبارات: لا ودجت.
    } catch (e) {
      debugPrint('PrayerNotificationService.pushWidgetData: $e');
    }
  }
}
