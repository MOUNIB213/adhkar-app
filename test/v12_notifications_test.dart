// اختبارات v1.2.0 (الجزء ب): تخطيط تنبيهات الصلاة، إعدادات
// قبل/عند الافتراضية، وقناة الودجت.
import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final algiers = wilayaByCode(16);
  // منتصف الليل: كل صلوات اليوم الخمس في المستقبل.
  final midnight = DateTime(2026, 12, 11);

  List<PlannedNotification> plan({
    DateTime? now,
    int remindBeforeMinutes = 10,
    bool atTime = true,
    bool before = true,
  }) => planNotifications(
    now: now ?? midnight,
    wilaya: algiers,
    remindBeforeMinutes: remindBeforeMinutes,
    atTime: atTime,
    before: before,
  );

  group('planNotifications', () {
    test('7 أيام × 5 صلوات × (قبل+عند) = 70 من منتصف الليل', () {
      expect(plan(), hasLength(70));
    });

    test('المستقبل فقط ومرتّبة زمنيًا', () {
      final now = DateTime(2026, 12, 11, 13, 30);
      final planned = plan(now: now);
      expect(planned, isNotEmpty);
      for (final n in planned) {
        expect(n.at.isAfter(now), isTrue, reason: '$n');
      }
      for (var i = 1; i < planned.length; i++) {
        expect(planned[i].at.isBefore(planned[i - 1].at), isFalse);
      }
    });

    test('الشروق مستبعَد دائمًا', () {
      expect(plan().any((n) => n.prayerKey == 'sunrise'), isFalse);
      expect(plan().map((n) => n.prayerKey).toSet(), {
        'fajr',
        'dhuhr',
        'asr',
        'maghrib',
        'isha',
      });
    });

    test('أزواج قبل/عند: قبل يسبق عند بـ10 دقائق بالضبط', () {
      final planned = plan();
      final befores = planned.where((n) => n.isBefore).toList();
      final ats = planned.where((n) => !n.isBefore).toList();
      expect(befores, hasLength(35));
      expect(ats, hasLength(35));
      for (var i = 0; i < befores.length; i++) {
        expect(befores[i].prayerKey, ats[i].prayerKey);
        expect(
          ats[i].at.difference(befores[i].at),
          const Duration(minutes: 10),
        );
        expect(befores[i].title, contains('اقترب'));
        expect(ats[i].title, contains('حان'));
      }
    });

    test('remindBefore = 0: لا تنبيهات قبل (لا تكرار لعند)', () {
      final planned = plan(remindBeforeMinutes: 0);
      expect(planned, hasLength(35));
      expect(planned.any((n) => n.isBefore), isFalse);
    });

    test('إطفاء أحد النوعين يبقي الآخر فقط', () {
      expect(plan(before: false).every((n) => !n.isBefore), isTrue);
      expect(plan(before: false), hasLength(35));
      expect(plan(atTime: false).every((n) => n.isBefore), isTrue);
      expect(plan(atTime: false), hasLength(35));
      expect(plan(atTime: false, before: false), isEmpty);
    });

    test('المعرّفات فريدة وثابتة عبر إعادة التخطيط', () {
      final a = plan();
      final b = plan();
      expect(a.map((n) => n.id).toSet(), hasLength(a.length));
      expect(a.map((n) => n.id).toList(), b.map((n) => n.id).toList());
      // إعادة التخطيط بعد ساعة لا تغيّر معرّفات ما بقي مستقبلًا.
      final later = plan(now: midnight.add(const Duration(hours: 1)));
      final aIds = a.map((n) => n.id).toSet();
      expect(later.every((n) => aIds.contains(n.id)), isTrue);
    });

    test('تنبيه قبل مضى وقته يُحذف ولو الصلاة قادمة', () {
      final fajr = prayerEventsForDay(date: midnight, wilaya: algiers).first;
      // قبل الفجر بـ5 دقائق: تنبيه «قبل 10» مضى، «عند» باقٍ.
      final now = fajr.at.subtract(const Duration(minutes: 5));
      final planned = plan(now: now);
      // أول تنبيه قادم هو «عند» الفجر نفسه، لا «قبل»ه الذي مضى.
      expect(planned.first.prayerKey, 'fajr');
      expect(planned.first.isBefore, isFalse);
      expect(planned.first.at, fajr.at);
    });
  });

  group('إعدادات قبل/عند', () {
    test('الافتراضي: كلاهما مفعّل', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerNotificationService();
      expect(service.notifyBefore(prefs), isTrue);
      expect(service.notifyAt(prefs), isTrue);
    });

    test('الحفظ والقراءة', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerNotificationService();
      await service.setNotifyBefore(prefs, false);
      await service.setNotifyAt(prefs, false);
      expect(service.notifyBefore(prefs), isFalse);
      expect(service.notifyAt(prefs), isFalse);
      await service.setNotifyBefore(prefs, true);
      expect(service.notifyBefore(prefs), isTrue);
    });
  });

  group('الودجت', () {
    test('nextActualPrayer يتخطى الشروق', () {
      final events = prayerEventsForDay(date: midnight, wilaya: algiers);
      final sunrise = events[1];
      // قبل الشروق بدقيقة (وبعد الفجر): القادمة هي الظهر لا الشروق.
      final now = sunrise.at.subtract(const Duration(minutes: 1));
      final next = nextActualPrayer(now: now, wilaya: algiers);
      expect(next.info.key, 'dhuhr');
    });

    test('pushWidgetData يرسل النصوص عبر القناة', () async {
      const channel = MethodChannel('com.mounibdev.adhkar/widget');
      MethodCall? received;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            received = call;
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final service = PrayerNotificationService(widgetChannel: channel);
      await service.pushWidgetData(
        prayerName: 'المغرب',
        timeText: '17:45',
        wilayaName: 'الجزائر العاصمة',
      );
      expect(received?.method, 'updateWidget');
      expect(received?.arguments, {
        'prayerName': 'المغرب',
        'timeText': '17:45',
        'wilayaName': 'الجزائر العاصمة',
        'timesLine': '',
        'hijriLine': '',
      });
    });

    test('updateWidgetData من AppController يدفع الصلاة القادمة', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      const channel = MethodChannel('com.mounibdev.adhkar/widget');
      MethodCall? received;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            received = call;
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );

      final service = PrayerNotificationService(widgetChannel: channel);
      await service.updateWidgetData(app, now: midnight);
      final args = received?.arguments as Map;
      expect(args['prayerName'], 'الفجر');
      expect(args['wilayaName'], 'الجزائر العاصمة');
      expect(args['timeText'], matches(RegExp(r'^\d{2}:\d{2}$')));
    });
  });
}
