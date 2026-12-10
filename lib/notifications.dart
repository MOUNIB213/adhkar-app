/// تنبيهات الصلاة المحلية (v1.2.0) + تحديث ودجت الشاشة الرئيسية.
///
/// - التخطيط دالة نقية [planNotifications] قابلة للاختبار: 7 أيام،
///   الصلوات الخمس فقط (دون الشروق)، المستقبل فقط، معرّفات ثابتة.
/// - الجدولة بـflutter_local_notifications بوضع
///   [AndroidScheduleMode.inexactAllowWhileIdle]: لا يحتاج إذن
///   المنبّهات الدقيقة (SCHEDULE_EXACT_ALARM) الذي تقيّده أندرويد 14+،
///   مقابل احتمال تأخّر التنبيه دقائق قليلة في وضع توفير الطاقة.
///   هذا مقصود وموثّق هنا؛ التنبيه «قبل» يغطّي هامش التأخّر عمليًا.
/// - مفتاحا «قبل/عند» محفوظان هنا مباشرة في SharedPreferences
///   (لا في app_state) بمفتاحين خاصين، افتراضيًا مفعّلان.
/// - الودجت: قناة MethodChannel ترسل الصلاة القادمة للجانب الأصلي
///   الذي يحفظها ويطلب تحديث الودجت فورًا.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'app_state.dart';
import 'prayer.dart';

/// تنبيه واحد مخطَّط (قبل الصلاة أو عند دخول وقتها).
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
    required this.prayerKey,
    required this.isBefore,
  });

  /// معرّف ثابت: نفس الصلاة/اليوم/النوع ⇒ نفس المعرّف عبر إعادة الجدولة.
  final int id;
  final String title;
  final String body;

  /// لحظة التنبيه كوقت جداري محلي (بتوقيت الجزائر كما يحسبه prayer.dart).
  final DateTime at;
  final String prayerKey;
  final bool isBefore;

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
  String method = 'MWL',
  int asrFactor = 1,
  required int remindBeforeMinutes,
  required bool atTime,
  required bool before,
  int days = 7,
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
    final events = prayerEventsForDay(
      date: date,
      wilaya: wilaya,
      method: method,
      asrFactor: asrFactor,
    );
    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      if (!event.info.isPrayer) continue; // الشروق ليس صلاة.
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

/// الصلاة القادمة فعليًا (تخطّي الشروق) — للودجت.
PrayerEvent nextActualPrayer({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'MWL',
  int asrFactor = 1,
}) {
  final today = DateTime(now.year, now.month, now.day);
  for (final offset in [0, 1]) {
    final date = today.add(Duration(days: offset));
    for (final e in prayerEventsForDay(
      date: date,
      wilaya: wilaya,
      method: method,
      asrFactor: asrFactor,
    )) {
      if (e.info.isPrayer && e.at.isAfter(now)) return e;
    }
  }
  // لا يحدث عمليًا: فجر الغد دائمًا بعد الآن.
  return prayerEventsForDay(
    date: today.add(const Duration(days: 1)),
    wilaya: wilaya,
    method: method,
    asrFactor: asrFactor,
  ).first;
}

class PrayerNotificationService {
  PrayerNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    MethodChannel? widgetChannel,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _widgetChannel =
           widgetChannel ?? const MethodChannel('com.adhkar.app/widget');

  static final PrayerNotificationService instance = PrayerNotificationService();

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _widgetChannel;
  bool _initialized = false;

  static const String notifyBeforeKey = 'adhkar:notifyBefore';
  static const String notifyAtKey = 'adhkar:notifyAt';
  static const String _channelId = 'prayer_reminders';
  static const String _channelName = 'تذكيرات الصلاة';

  // ---- مفتاحا قبل/عند (افتراضيًا مفعّلان) ----

  bool notifyBefore(SharedPreferences prefs) =>
      prefs.getBool(notifyBeforeKey) ?? true;

  bool notifyAt(SharedPreferences prefs) => prefs.getBool(notifyAtKey) ?? true;

  Future<void> setNotifyBefore(SharedPreferences prefs, bool value) =>
      prefs.setBool(notifyBeforeKey, value);

  Future<void> setNotifyAt(SharedPreferences prefs, bool value) =>
      prefs.setBool(notifyAtKey, value);

  // ---- التهيئة والإذن ----

  Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _initialized = true;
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
      if (!app.remindersEnabled || (!before && !at)) return;
      final planned = planNotifications(
        now: now ?? DateTime.now(),
        wilaya: app.wilaya,
        method: app.method,
        asrFactor: app.asrFactor,
        remindBeforeMinutes: app.remindBefore,
        atTime: at,
        before: before,
      );
      // المواقيت وقت جداري جزائري: نبني TZDateTime من مكوّنات الجدار
      // في منطقة Africa/Algiers كي تصحّ اللحظة حتى لو منطقة الجهاز مختلفة.
      final algiers = tz.getLocation('Africa/Algiers');
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: 'تنبيه قبل الصلاة وعند دخول وقتها',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );
      for (final n in planned) {
        await _plugin.zonedSchedule(
          id: n.id,
          title: n.title,
          body: n.body,
          scheduledDate: tz.TZDateTime(
            algiers,
            n.at.year,
            n.at.month,
            n.at.day,
            n.at.hour,
            n.at.minute,
          ),
          notificationDetails: details,
          // غير دقيق عمدًا: بلا إذن منبّهات دقيقة (انظر ترويسة الملف).
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: n.prayerKey,
        );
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
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
    );
    await pushWidgetData(
      prayerName: next.info.name,
      timeText: next.timeText,
      wilayaName: app.wilaya.name,
    );
  }

  /// إرسال نصوص الودجت للجانب الأصلي (يحفظها ويحدّث الودجت فورًا).
  Future<void> pushWidgetData({
    required String prayerName,
    required String timeText,
    required String wilayaName,
  }) async {
    try {
      await _widgetChannel.invokeMethod<void>('updateWidget', {
        'prayerName': prayerName,
        'timeText': timeText,
        'wilayaName': wilayaName,
      });
    } on MissingPluginException {
      // غير أندرويد/اختبارات: لا ودجت.
    } catch (e) {
      debugPrint('PrayerNotificationService.pushWidgetData: $e');
    }
  }
}
