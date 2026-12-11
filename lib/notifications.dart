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
/// - الآذان (v1.4.0): قناة منفصلة بصوت آذان كامل
///   (res/raw/adhan.mp3) واستعمال صوت «منبّه» (USAGE_ALARM) كي
///   يُسمَع حتى في الوضع الصامت عادةً. حدوده: إلغاء الإشعار أو
///   النقر عليه قد يقطع الصوت، و«عدم الإزعاج» قد يكتمه حسب
///   إعدادات الجهاز، وبعض الشركات تقطع أصوات القنوات الطويلة.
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
  String method = 'MWL',
  int asrFactor = 1,
  required int remindBeforeMinutes,
  required bool atTime,
  required bool before,
  int days = 7,
  Map<String, int> offsetsMinutes = const {},
  Set<String> disabledPrayers = const {},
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
      offsetsMinutes: offsetsMinutes,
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
}) {
  final isAtTimePrayer =
      !n.isBefore &&
      n.payload == n.prayerKey &&
      n.prayerKey != kahfPayload &&
      !n.prayerKey.startsWith('adhkar:');
  if (!isAtTimePrayer) return NotificationKind.normal;
  return adhanEnabled ? NotificationKind.adhan : NotificationKind.atTime;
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
  String method = 'MWL',
  int asrFactor = 1,
  required bool kahf,
  required bool morningAdhkar,
  required bool eveningAdhkar,
  int days = 7,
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
      final events = prayerEventsForDay(
        date: date,
        wilaya: wilaya,
        method: method,
        asrFactor: asrFactor,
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
           widgetChannel ?? const MethodChannel('com.mounibdev.adhkar/widget');

  static final PrayerNotificationService instance = PrayerNotificationService();

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _widgetChannel;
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
  static const String _adhanChannelId = 'adhan_at_time';
  static const String _adhanChannelName = 'الآذان عند دخول الوقت';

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
            wilaya: app.wilaya,
            method: app.method,
            asrFactor: app.asrFactor,
            remindBeforeMinutes: app.remindBefore,
            atTime: at,
            before: before,
            offsetsMinutes: app.prayerOffsets,
            disabledPrayers: app.disabledPrayerNotify,
          ),
        // الكهف/الأذكار بمفاتيحها المستقلة (v1.3.0).
        ...planExtraReminders(
          now: effectiveNow,
          wilaya: app.wilaya,
          method: app.method,
          asrFactor: app.asrFactor,
          kahf: kahfReminder(app.prefs),
          morningAdhkar: adhkarMorningReminder(app.prefs),
          eveningAdhkar: adhkarEveningReminder(app.prefs),
        ),
      ];
      if (planned.isEmpty) return;
      final adhanEnabled = adhanAtTime(app.prefs);
      // إذن الدقة يُطلب فقط عند تفعيل «عند الوقت» من الإعدادات.
      var exact = await canScheduleExact();
      if (requestPermission && at && app.remindersEnabled && !exact) {
        await requestExactAlarmsPermission();
        exact = await canScheduleExact();
      }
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
      // قناة الآذان: صوت كامل من res/raw، استعمال «منبّه» وأهمية
      // قصوى. ملاحظة: إعدادات القناة تُثبَّت عند أول إنشاء على
      // الجهاز؛ تغيير الصوت لاحقًا يحتاج معرّف قناة جديدًا.
      const adhanDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          _adhanChannelId,
          _adhanChannelName,
          channelDescription: 'يُسمَع الآذان كاملًا عند دخول وقت الصلاة',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          sound: RawResourceAndroidNotificationSound('adhan'),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: true,
        ),
      );
      for (final n in planned) {
        final kind = notificationKindFor(n, adhanEnabled: adhanEnabled);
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
          notificationDetails: kind == NotificationKind.adhan
              ? adhanDetails
              : details,
          // «عند الوقت»/الآذان دقيق إن مُنح الإذن، والباقي غير دقيق.
          androidScheduleMode: kind != NotificationKind.normal && exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          payload: n.payload,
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
    final effectiveNow = now ?? DateTime.now();
    final events = prayerEventsForDay(
      date: DateTime(effectiveNow.year, effectiveNow.month, effectiveNow.day),
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
    );
    await pushWidgetData(
      prayerName: next.info.name,
      timeText: next.timeText,
      wilayaName: app.wilaya.name,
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
