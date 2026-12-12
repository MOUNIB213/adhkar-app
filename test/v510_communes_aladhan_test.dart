import 'dart:convert';

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/location_data.dart';
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:adhkar_app/prayer_times_source.dart';
import 'package:adhkar_app/screens/location_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const kais = Commune(name: 'قايس', wilayaCode: 40, lat: 35.4305, lng: 6.9241);

/// رد AlAdhan وهمي لشهر كامل: مواقيت خام قايس 2026-12-12 كما رصدها
/// البحث (06:01/12:26/15:02/17:20/18:46 بلا احتياط المساجد).
String fakeCalendar(int year, int month) {
  final daysInMonth = DateTime(year, month + 1, 0).day;
  String two(int v) => v.toString().padLeft(2, '0');
  return jsonEncode({
    'code': 200,
    'status': 'OK',
    'data': [
      for (var day = 1; day <= daysInMonth; day++)
        {
          'timings': {
            'Fajr': '06:01 (CET)',
            'Sunrise': '07:35 (CET)',
            'Dhuhr': '12:26 (CET)',
            'Asr': '15:02 (CET)',
            'Maghrib': '17:20 (CET)',
            'Isha': '18:46 (CET)',
          },
          'date': {
            'gregorian': {'date': '${two(day)}-${two(month)}-$year'},
          },
        },
    ],
  });
}

int minutesOf(String hhmm) {
  final parts = hhmm.split(':').map(int.parse).toList();
  return parts[0] * 60 + parts[1];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('بيانات البلديات v5.1.0', () {
    test('1541 بلدية في 69 ولاية وقايس بإحداثياتها', () async {
      final communes = await loadCommunes();
      expect(communes.length, 1541);
      expect(wilayas.length, 69);
      expect(wilayas.map((w) => w.code), [for (var i = 1; i <= 69; i++) i]);
      final found = communes.where((c) => c.name == 'قايس').toList();
      expect(found, hasLength(1));
      expect(found.single.wilayaCode, 40);
      expect(found.single.lat, 35.4305);
      expect(found.single.lng, 6.9241);
      // كل ولاية (بما فيها 59–69) لها بلديات.
      for (final w in wilayas) {
        expect(
          communesOfWilaya(communes, w.code),
          isNotEmpty,
          reason: 'ولاية ${w.code} ${w.name} بلا بلديات',
        );
      }
    });

    test('بحث الولاية والبلدية بتطبيع عربي', () async {
      final communes = await loadCommunes();
      expect(searchWilayas('خنشله').single.code, 40);
      expect(searchWilayas('الأبيض').single.code, 69);
      expect(searchWilayas('40').single.name, 'خنشلة');
      expect(communesOfWilaya(communes, 40, query: 'قايس').single.name, 'قايس');
      expect(communesOfWilaya(communes, 40, query: 'وهران'), isEmpty);
    });
  });

  group('اختيار الولاية/البلدية وحفظه', () {
    test('حفظ واسترجاع، وبلا بلدية يبقى على العاصمة', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      // الافتراضي كما كان: عاصمة الولاية.
      expect(app.commune, isNull);
      expect(app.place.lat, wilayaByCode(16).lat);

      await app.setCommune(kais);
      expect(app.wilaya.code, 40);
      expect(app.place.lat, 35.4305);
      expect(app.place.lng, 6.9241);
      expect(app.place.name, 'قايس، خنشلة');
      expect(app.placeShortName, 'قايس');

      // استرجاع بعد إعادة إنشاء المتحكم (إعادة تشغيل).
      final restored = AppController(prefs);
      expect(restored.commune, kais);
      expect(restored.place.lat, 35.4305);

      // تغيير الولاية يمسح بلدية الولاية السابقة.
      await restored.setWilaya(16);
      expect(restored.commune, isNull);
      expect(restored.place.name, 'الجزائر العاصمة');
    });

    test('قايس بالحساب المحلي المعاير تطابق المسجد ±دقيقة', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await app.setCommune(kais);
      final events = app.prayerEvents(DateTime(2026, 12, 12));
      final byKey = {for (final e in events) e.info.key: e.timeText};
      const mosque = {
        'fajr': '06:02',
        'dhuhr': '12:27',
        'asr': '15:03',
        'maghrib': '17:23',
        'isha': '18:46',
      };
      mosque.forEach((key, expected) {
        expect(
          (minutesOf(byKey[key]!) - minutesOf(expected)).abs(),
          lessThanOrEqualTo(1),
          reason: '$key: ${byKey[key]} مقابل مسجد قايس $expected',
        );
      });
      // الإمساك يتبع الفجر (الفجر - 10) ≈ 05:52 ±دقيقة.
      final imsak = formatTime(events.first.hours - 10 / 60);
      expect(
        (minutesOf(imsak) - minutesOf('05:52')).abs(),
        lessThanOrEqualTo(1),
      );
    });
  });

  group('تحديث AlAdhan والكاش والعمل بلا نت', () {
    test('جلب بمحاكاة: كاش + احتياط + مصدر شفاف + لا جلب مكرر', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final requested = <Uri>[];
      final app = AppController(
        prefs,
        prayerTimesFetcher: (uri) async {
          requested.add(uri);
          final parts = uri.pathSegments;
          return fakeCalendar(int.parse(parts[2]), int.parse(parts[3]));
        },
      );
      await app.setCommune(kais);

      final updated = await app.refreshPrayerTimes(
        force: true,
        now: DateTime(2026, 12, 12, 5),
      );
      expect(updated, isTrue);
      expect(requested, hasLength(2)); // الحالي + التالي
      expect(requested.first.queryParameters['method'], '19');
      expect(requested.first.queryParameters['latitude'], '35.4305');
      expect(app.prayerTimesCache, isNotNull);
      expect(app.prayerTimesCache!.source, contains('AlAdhan'));

      // الخام + احتياط الجزائر يطابق مسجد قايس ±دقيقة.
      final events = app.prayerEvents(
        DateTime(2026, 12, 12),
        now: DateTime(2026, 12, 12, 5),
      );
      final byKey = {for (final e in events) e.info.key: e.timeText};
      expect(byKey['fajr'], '06:03'); // 06:01 + 2
      expect(byKey['dhuhr'], '12:28');
      expect(byKey['asr'], '15:04');
      expect(byKey['maghrib'], '17:24'); // 17:20 + 4
      expect(byKey['isha'], '18:47'); // 18:46 + 1

      // التعديل اليدوي فوق مواقيت الشبكة.
      await app.setPrayerOffset('fajr', -1);
      expect(
        app
            .prayerEvents(
              DateTime(2026, 12, 12),
              now: DateTime(2026, 12, 12, 5),
            )
            .first
            .timeText,
        '06:02',
      );

      // التغطية كافية: لا طلب جديد عند الفتح التالي.
      final again = await app.refreshPrayerTimes(now: DateTime(2026, 12, 20));
      expect(again, isFalse);
      expect(requested, hasLength(2));
    });

    test('بلا نت: فشل الجلب صامت والحساب المحلي يعمل', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(
        prefs,
        prayerTimesFetcher: (_) async => throw Exception('no internet'),
      );
      await app.setCommune(kais);
      expect(await app.refreshPrayerTimes(force: true), isFalse);
      expect(app.prayerTimesCache, isNull);
      expect(app.prayerTimesSourceLabel, 'حساب محلي معاير');
      final events = app.prayerEvents(DateTime(2026, 12, 12));
      expect(events, hasLength(6));
      expect(
        (minutesOf(events.first.timeText) - minutesOf('06:02')).abs(),
        lessThanOrEqualTo(1),
      );
    });

    test('كاش منتهٍ أو لموقع آخر يُتجاهل لصالح الحساب المحلي', () {
      final expired = PrayerTimesCache(
        lat: kais.lat,
        lng: kais.lng,
        asrFactor: 1,
        fetchedAt: DateTime(2026, 11, 1),
        expiresAt: DateTime(2026, 12, 1),
        days: const {
          '2026-12-12': {
            'fajr': 60,
            'sunrise': 120,
            'dhuhr': 180,
            'asr': 240,
            'maghrib': 300,
            'isha': 360,
          },
        },
      );
      final events = resolvedPrayerEventsForDay(
        date: DateTime(2026, 12, 12),
        place: const Wilaya(40, 'قايس، خنشلة', 35.4305, 6.9241),
        cache: expired,
        now: DateTime(2026, 12, 12, 8),
      );
      expect(events.first.timeText, isNot('01:00'));
      expect(
        (minutesOf(events.first.timeText) - minutesOf('06:02')).abs(),
        lessThanOrEqualTo(1),
      );
      // رد تالف لا يكسر التحليل.
      expect(parseAlAdhanCalendar('not json'), isEmpty);
      expect(parseAlAdhanCalendar('{"data":[]}'), isEmpty);
    });

    test('الجدولة تستخدم الكاش (الأذان بمواقيت الشبكة + الاحتياط)', () {
      final cache = PrayerTimesCache(
        lat: kais.lat,
        lng: kais.lng,
        asrFactor: 1,
        fetchedAt: DateTime(2026, 12, 12, 5),
        expiresAt: DateTime(2027, 2, 1),
        days: {
          for (var d = 12; d <= 18; d++)
            '2026-12-$d': const {
              'fajr': 363, // 06:03
              'sunrise': 455,
              'dhuhr': 748,
              'asr': 904,
              'maghrib': 1044,
              'isha': 1127,
            },
        },
      );
      final planned = planNotifications(
        now: DateTime(2026, 12, 12, 5),
        wilaya: const Wilaya(40, 'قايس، خنشلة', 35.4305, 6.9241),
        remindBeforeMinutes: 10,
        atTime: true,
        before: false,
        days: 1,
        timesCache: cache,
      );
      final fajr = planned.firstWhere((n) => n.prayerKey == 'fajr');
      expect(fajr.at, DateTime(2026, 12, 12, 6, 3));
      expect(fajr.body, contains('قايس'));
    });
  });

  testWidgets('منتقي الموقع: ولاية ثم بلدية بالبحث', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(
      prefs,
      // بلا شبكة في الاختبار: فشل الجلب صامت كما على الهاتف.
      prayerTimesFetcher: (_) async => throw Exception('offline'),
    );
    await tester.runAsync(() => app.loadCommuneCatalog());
    await tester.pumpWidget(
      AppScope(
        controller: app,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showLocationPicker(context),
                child: const Text('الموقع'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('الموقع'));
    await tester.pumpAndSettle();
    expect(find.text('اختر الولاية (69 ولاية)'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'خنشلة');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'خنشلة'));
    await tester.pumpAndSettle();
    expect(find.text('بلديات خنشلة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'قايس');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'قايس'));
    await tester.pumpAndSettle();
    expect(app.commune, kais);
    expect(app.place.lat, 35.4305);
  });
}
