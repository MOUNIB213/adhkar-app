import 'dart:math' as math;

import 'package:adhkar_app/adhkar_data.dart';
import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/auth.dart';
import 'package:adhkar_app/config.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:adhkar_app/quran_data.dart';
import 'package:adhkar_app/screens/login_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('حساب المواقيت (منقول من prayer.js)', () {
    test('الجزائر العاصمة 2026-12-09 MWL: فجر 06:16 ومغرب 17:32', () {
      // نفس قيم اختبارات البوت (tests/prayer-reminders.test.mjs).
      final times = computePrayerTimesForDate(
        year: 2026,
        month: 12,
        day: 9,
        lat: 36.7538,
        lng: 3.0588,
        tzOffsetHours: 1,
        method: 'MWL',
        asrFactor: 1,
      );
      expect(formatTime(times['fajr']!), '06:16');
      expect(formatTime(times['maghrib']!), '17:32');
      final order = [for (final p in prayers) times[p.key]!];
      expect(order, [...order]..sort());
    });

    test('58 ولاية برموز فريدة 1..58 وإحداثيات صالحة', () {
      expect(wilayas.length, 58);
      expect(wilayas.map((w) => w.code).toSet().length, 58);
      for (final w in wilayas) {
        expect(w.lat, inInclusiveRange(-90, 90));
        expect(w.lng, inInclusiveRange(-180, 180));
        expect(w.name, isNotEmpty);
      }
      expect(wilayaByCode(16).name, 'الجزائر العاصمة');
    });

    test('كل الطرق تنتج مواقيت منتهية، والعصر الحنفي بعد الجمهور', () {
      for (final m in calcMethods) {
        final times = computePrayerTimesForDate(
          year: 2026,
          month: 6,
          day: 15,
          lat: 36.7538,
          lng: 3.0588,
          method: m.key,
        );
        for (final p in prayers) {
          expect(times[p.key]!.isFinite, isTrue, reason: '${m.key}.${p.key}');
        }
      }
      final shafii = computePrayerTimesForDate(
        year: 2026,
        month: 12,
        day: 9,
        lat: 36.7538,
        lng: 3.0588,
      );
      final hanafi = computePrayerTimesForDate(
        year: 2026,
        month: 12,
        day: 9,
        lat: 36.7538,
        lng: 3.0588,
        asrFactor: 2,
      );
      expect(hanafi['asr']!, greaterThan(shafii['asr']!));
    });

    test('الصلاة القادمة بعد العشاء هي فجر الغد', () {
      final next = nextPrayerEvent(
        now: DateTime(2026, 12, 9, 23, 30),
        wilaya: wilayaByCode(16),
      );
      expect(next.info.key, 'fajr');
      expect(next.date.day, 10);
    });

    test('التاريخ الهجري: 2026-12-10 يقابل جمادى الآخرة 1448 تقريبًا', () {
      final h = gregorianToHijri(DateTime(2026, 12, 10));
      expect(h.year, 1448);
      expect(h.month, 6);
      expect(h.day, inInclusiveRange(28, 30)); // حسابي، قد يختلف يومًا
      // مرساة معروفة: 1 رمضان 1445 = 11 مارس 2024
      final ramadan = gregorianToHijri(DateTime(2024, 3, 11));
      expect((ramadan.year, ramadan.month, ramadan.day), (1445, 9, 1));
      expect(hijriString(DateTime(2026, 12, 10)), contains('جمادى الآخرة'));
    });
  });

  group('الأذكار والمسبحة', () {
    test('الأقسام الخمسة ببيانات الـMini App', () {
      expect(adhkarSections.map((s) => s.key), [
        'morning',
        'evening',
        'afterPrayer',
        'sleep',
        'wake',
      ]);
      expect(adhkarSectionByKey('morning').items.length, 16);
      expect(adhkarSectionByKey('evening').items.length, 16);
      expect(adhkarSectionByKey('afterPrayer').items.length, 12);
      expect(adhkarSectionByKey('sleep').items.length, 11);
      expect(adhkarSectionByKey('wake').items.length, 5);
    });

    test('عدّاد الأذكار يحفظ ويصفّر في يوم جديد', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      final section = adhkarSectionByKey('wake');
      final remaining = app.remainingFor(section);
      remaining[0] = 0;
      await app.saveRemaining(section, remaining);
      expect(app.remainingFor(section)[0], 0);
      expect(app.sectionProgress(section), greaterThan(0));
      // يوم آخر = بداية جديدة
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(
        app.remainingFor(section, day: tomorrow)[0],
        section.items[0].count,
      );
      await app.resetSection(section);
      expect(app.sectionProgress(section), 0);
    });

    test('المسبحة 33/33/33 ثم دورة جديدة', () {
      var tasbih = const TasbihState();
      for (var i = 0; i < 33; i++) {
        tasbih = tasbih.tap();
      }
      expect(tasbih.phraseIndex, 1);
      expect(tasbih.count, 0);
      for (var i = 0; i < 66; i++) {
        tasbih = tasbih.tap();
      }
      expect(tasbih.phraseIndex, 0);
      expect(tasbih.cycles, 1);
      expect(tasbih.total, 99);
    });
  });

  group('المصحف', () {
    test('114 سورة والبحث بالاسم والرقم', () {
      expect(surahs.length, 114);
      expect(surahs.first.name, 'الفاتحة');
      expect(surahs.last.name, 'الناس');
      expect(searchSurahs('الكهف').single.number, 18);
      expect(searchSurahs('36').single.name, 'يس');
      expect(searchSurahs('').length, 114);
    });
  });

  group('الدخول', () {
    test('تحقق النماذج', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('not-an-email'), isNotNull);
      expect(validateEmail('a@b.dz'), isNull);
      expect(validatePassword('123'), isNotNull);
      expect(validatePassword('123456'), isNull);
      expect(validateDisplayName(''), isNotNull);
      expect(validateDisplayName('منيب'), isNull);
    });

    test('اسم البوت مضبوط فعليًا @adhkar_is_bot', () {
      expect(botUsername, 'adhkar_is_bot');
      expect(botUsernameConfigured, isTrue);
      expect(botUrl, 'https://t.me/adhkar_is_bot');
      expect(
        telegramLoginUrl('abc'),
        'https://t.me/adhkar_is_bot?start=login_abc',
      );
    });

    test('رمز تيليجرام الطويل والقصير للمطابقة', () {
      final token = generateLoginToken(random: math.Random(42));
      expect(token.length, 40);
      expect(isValidLoginToken(token), isTrue);
      expect(isValidLoginToken('short'), isFalse);
      expect(isValidLoginToken('a' * 40 + '!'), isFalse);
      // الرمز القصير: أول 6 أبجدية-رقمية بحروف كبيرة (يطابق البوت)
      expect(shortLoginCode('ab-cd_ef123456789'), 'ABCDEF');
      expect(shortLoginCode(token).length, 6);
      expect(shortLoginCode(token), shortLoginCode(token).toUpperCase());
    });

    test('تحليل مستند Firestore: مؤكد/مرفوض/منتظر', () {
      final confirmed = {
        'fields': {
          'status': {'stringValue': 'confirmed'},
          'telegramId': {'integerValue': '12345'},
          'firstName': {'stringValue': 'منيب'},
          'username': {'stringValue': 'mounibkhaldi'},
        },
      };
      final session = sessionFromLoginDoc(confirmed);
      expect(session, isNotNull);
      expect(session!.type, SessionType.telegram);
      expect(session.displayName, 'منيب');
      expect(session.telegramId, 12345);
      expect(loginDocStatus(confirmed), 'confirmed');
      expect(
        loginDocStatus({
          'fields': {
            'status': {'stringValue': 'rejected'},
          },
        }),
        'rejected',
      );
      expect(
        sessionFromLoginDoc({
          'fields': {
            'status': {'stringValue': 'pending'},
          },
        }),
        isNull,
      );
      expect(sessionFromLoginDoc(null), isNull);
    });

    test('الجلسة تُحفظ وتُقرأ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(app.isLoggedIn, isFalse);
      await app.setSession(
        const Session(type: SessionType.guest, displayName: 'ضيف'),
      );
      expect(app.isLoggedIn, isTrue);
      expect(app.session!.type, SessionType.guest);
      await app.setSession(null);
      expect(app.isLoggedIn, isFalse);
    });
  });

  group('الشاشات (smoke + أحجام)', () {
    Future<AppController> controllerWithGuest() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await app.setSession(
        const Session(type: SessionType.guest, displayName: 'ضيف'),
      );
      return app;
    }

    for (final size in [
      const Size(320, 640),
      const Size(390, 844),
      const Size(800, 1280),
    ]) {
      testWidgets('الرئيسية دون overflow على $size', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await controllerWithGuest();
        await tester.pumpWidget(AdhkarApp(controller: app));
        await tester.pump(const Duration(milliseconds: 300));
        // على الشاشات الصغيرة قد يكون العنوان أسفل الطية (ListView كسول)،
        // وعلى الكبيرة ظاهر أصلًا — سحب ثابت قد يتجاوزه، فنمرّر حتى يظهر.
        await tester.scrollUntilVisible(
          find.text('مواقيت اليوم'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('مواقيت اليوم'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('شاشة الدخول تعرض الطرق الأربع', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await tester.pumpWidget(
        AppScope(
          controller: app,
          child: MaterialApp(home: LoginScreen(onSignedIn: (_) {})),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تسجيل الدخول'), findsOneWidget);
      expect(find.textContaining('الدخول بتيليجرام'), findsOneWidget);
      expect(find.text('الدخول بغوغل'), findsOneWidget);
      expect(find.textContaining('المتابعة كضيف'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('التنقل بين التبويبات: أذكار/مسبحة/مصحف/دعم/إعدادات', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await controllerWithGuest();
      await tester.pumpWidget(AdhkarApp(controller: app));
      await tester.pump(const Duration(milliseconds: 300));

      for (final label in ['الأذكار', 'المصحف', 'المسبحة']) {
        await tester.tap(find.text(label).last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: label);
      }
      // المواقيت/الدعم/الإعدادات تحت «المزيد» منذ v1.2.0.
      for (final label in ['المواقيت', 'الدعم', 'الإعدادات']) {
        await tester.tap(find.text('المزيد').last);
        await tester.pump(const Duration(milliseconds: 300));
        for (var i = 0; i < 6 && find.text(label).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.ensureVisible(find.text(label).last);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text(label).last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: label);
      }
      expect(find.text('تسجيل الخروج'), findsOneWidget);
    });
  });
}
