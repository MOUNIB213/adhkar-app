/// اختبارات v1.3.0: تلاوة المصحف (ترقيم عام + آلة حالات بمشغّل
/// وهمي)، دمج مزامنة الحساب، رياضيات بوصلة القبلة، وتخطيط تذكيرات
/// الكهف/الأذكار.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/compass.dart';
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:adhkar_app/quran_data.dart';
import 'package:adhkar_app/recitation.dart';
import 'package:adhkar_app/sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---- وهميات التلاوة ----

class FakePlayer implements AyahPlayer {
  final List<String> played = [];
  int pauses = 0;
  int resumes = 0;
  int stops = 0;
  final _complete = StreamController<void>.broadcast();

  void completeAyah() => _complete.add(null);

  @override
  Future<void> playFile(String path) async => played.add(path);

  @override
  Future<void> pause() async => pauses++;

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> stop() async => stops++;

  @override
  Stream<void> get onComplete => _complete.stream;

  @override
  Future<void> dispose() => _complete.close();
}

class FakeCache implements AyahAudioCache {
  FakeCache({Set<int>? cached, this.online = true})
    : cached = cached ?? <int>{};

  final Set<int> cached;
  bool online;
  final List<int> downloads = [];

  @override
  Future<String?> cachedPath(int globalAyah) async =>
      cached.contains(globalAyah) ? '/cache/$globalAyah.mp3' : null;

  @override
  Future<String> download(int globalAyah) async {
    downloads.add(globalAyah);
    if (!online) throw Exception('offline');
    cached.add(globalAyah);
    return '/cache/$globalAyah.mp3';
  }
}

void main() {
  group('الترقيم العام للآيات', () {
    test('المجموع 6236 وحدود السور صحيحة', () {
      expect(totalAyahs, 6236);
      expect(globalAyahNumber(1, 1), 1);
      expect(globalAyahNumber(1, 7), 7);
      expect(globalAyahNumber(2, 1), 8);
      expect(globalAyahNumber(2, 255), 262); // آية الكرسي
      expect(globalAyahNumber(18, 1), 2141); // أول الكهف
      expect(globalAyahNumber(114, 6), 6236);
      expect(surahs.length, 114);
    });

    test('خارج النطاق يرمي', () {
      expect(() => globalAyahNumber(0, 1), throwsArgumentError);
      expect(() => globalAyahNumber(115, 1), throwsArgumentError);
      expect(() => globalAyahNumber(1, 8), throwsArgumentError);
      expect(() => globalAyahNumber(18, 111), throwsArgumentError);
    });

    test('رابط العفاسي بالرقم العام', () {
      expect(
        alafasyAyahUrl(262),
        'https://cdn.islamic.network/quran/audio/128/ar.alafasy/262.mp3',
      );
    });
  });

  group('آلة حالات التلاوة', () {
    test('تشغيل من آية ثم تقدّم تلقائي حتى نهاية السورة', () async {
      final player = FakePlayer();
      final cache = FakeCache();
      final c = RecitationController(player: player, cache: cache);
      addTearDown(c.dispose);

      // الإخلاص (112) أربع آيات: نبدأ من الثالثة.
      await c.playFrom(112, 3);
      expect(c.status, RecitationStatus.playing);
      expect(c.ayah, 3);
      expect(player.played, ['/cache/${globalAyahNumber(112, 3)}.mp3']);
      // جلب مسبق للآية التالية.
      await Future<void>.delayed(Duration.zero);
      expect(cache.downloads, contains(globalAyahNumber(112, 4)));

      player.completeAyah();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.ayah, 4);
      expect(c.status, RecitationStatus.playing);

      player.completeAyah();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.status, RecitationStatus.idle);
      expect(c.ayah, isNull);
    });

    test('إيقاف مؤقت/استئناف وتبديل الآية نفسها', () async {
      final player = FakePlayer();
      final c = RecitationController(player: player, cache: FakeCache());
      addTearDown(c.dispose);

      await c.toggleAyah(1, 1);
      expect(c.status, RecitationStatus.playing);
      await c.toggleAyah(1, 1);
      expect(c.status, RecitationStatus.paused);
      expect(player.pauses, 1);
      await c.toggleAyah(1, 1);
      expect(c.status, RecitationStatus.playing);
      expect(player.resumes, 1);
      // آية أخرى: تشغيل منها.
      await c.toggleAyah(1, 5);
      expect(c.ayah, 5);
      expect(player.played.length, 2);
      await c.stop();
      expect(c.status, RecitationStatus.idle);
      expect(player.stops, greaterThan(0));
    });

    test('دون اتصال: خطأ عربي، والمنزَّل يعمل', () async {
      final player = FakePlayer();
      final cache = FakeCache(cached: {globalAyahNumber(1, 1)}, online: false);
      final c = RecitationController(player: player, cache: cache);
      addTearDown(c.dispose);

      await c.playFrom(1, 2); // غير منزَّلة + دون اتصال
      expect(c.status, RecitationStatus.error);
      expect(c.error, recitationOfflineMessage);
      expect(player.played, isEmpty);

      await c.playFrom(1, 1); // منزَّلة: تعمل دون اتصال
      expect(c.status, RecitationStatus.playing);
      expect(player.played, ['/cache/1.mp3']);
    });
  });

  group('دمج مزامنة الحساب', () {
    SyncData data({
      Map<String, Object?> progress = const {},
      List<String> streak = const [],
      Map<String, Object?> settings = const {},
      int settingsAt = 0,
      Object? bookmark,
      int bookmarkAt = 0,
    }) => SyncData({
      'progress': progress,
      'streakDays': streak,
      'settings': settings,
      'settingsUpdatedAt': settingsAt,
      'bookmark': bookmark,
      'bookmarkUpdatedAt': bookmarkAt,
    });

    test('لا بعيد: المحلي كما هو', () {
      final local = data(streak: ['2026-12-10']);
      expect(SyncData.merge(local, null).map['streakDays'], ['2026-12-10']);
    });

    test('التقدّم: اليوم نفسه الأقل متبقّيًا يفوز، والأحدث تاريخًا يفوز', () {
      final local = data(
        progress: {
          'morning': {
            'date': '2026-12-11',
            'remaining': [0, 5, 1],
          },
          'evening': {
            'date': '2026-12-10',
            'remaining': [0, 0],
          },
        },
      );
      final remote = data(
        progress: {
          'morning': {
            'date': '2026-12-11',
            'remaining': [1, 0, 1],
          },
          'evening': {
            'date': '2026-12-11',
            'remaining': [3, 3],
          },
        },
      );
      final merged = SyncData.merge(local, remote).map;
      final progress = merged['progress'] as Map;
      expect((progress['morning'] as Map)['remaining'], [0, 0, 1]);
      // المساء: البعيد أحدث تاريخًا رغم متبقّيه الأكبر (يوم جديد).
      expect((progress['evening'] as Map)['date'], '2026-12-11');
      expect((progress['evening'] as Map)['remaining'], [3, 3]);
    });

    test('السلسلة اتحاد، والإعدادات/العلامة الأحدث يفوز', () {
      final local = data(
        streak: ['2026-12-09', '2026-12-11'],
        settings: {'wilaya': 16},
        settingsAt: 100,
        bookmark: {'surah': 2, 'ayah': 10},
        bookmarkAt: 500,
      );
      final remote = data(
        streak: ['2026-12-10', '2026-12-11'],
        settings: {'wilaya': 31},
        settingsAt: 200,
        bookmark: {'surah': 18, 'ayah': 1},
        bookmarkAt: 400,
      );
      final merged = SyncData.merge(local, remote).map;
      expect(merged['streakDays'], ['2026-12-09', '2026-12-10', '2026-12-11']);
      expect((merged['settings'] as Map)['wilaya'], 31);
      expect(merged['settingsUpdatedAt'], 200);
      expect((merged['bookmark'] as Map)['surah'], 2);
      expect(merged['bookmarkUpdatedAt'], 500);
    });

    test('لقطة المتحكم ذهابًا وإيابًا عبر التطبيق', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await app.setWilaya(31);
      await app.saveBookmark(const QuranBookmark(surah: 18, ayah: 5));
      final snapshot = app.syncSnapshot();
      expect((snapshot['settings'] as Map)['wilaya'], 31);
      expect(snapshot['settingsUpdatedAt'], greaterThan(0));
      expect(snapshot['bookmarkUpdatedAt'], greaterThan(0));

      SharedPreferences.setMockInitialValues({});
      final prefs2 = await SharedPreferences.getInstance();
      final app2 = AppController(prefs2);
      await app2.applySyncSnapshot(snapshot);
      expect(app2.wilaya.code, 31);
      expect(app2.bookmark?.surah, 18);
      expect(app2.bookmark?.ayah, 5);
      expect(app2.settingsUpdatedAt, snapshot['settingsUpdatedAt']);
    });

    test('أهلية المزامنة: إيميل/غوغل فقط مع uid حيّ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      final service = AccountSyncService(
        store: _FakeSyncStore(),
        uidProvider: () => 'uid-1',
      );

      await app.setSession(
        const Session(type: SessionType.guest, displayName: 'ضيف'),
      );
      expect(service.isEligible(app), isFalse);
      await app.setSession(
        const Session(
          type: SessionType.telegram,
          displayName: 'تيليجرام',
          telegramId: 42,
        ),
      );
      expect(service.isEligible(app), isFalse);
      await app.setSession(
        const Session(
          type: SessionType.email,
          displayName: 'مستخدم',
          uid: 'uid-1',
        ),
      );
      expect(service.isEligible(app), isTrue);

      // دون uid حيّ (Firebase غير مربوط) لا مزامنة حتى للإيميل.
      final noUid = AccountSyncService(
        store: _FakeSyncStore(),
        uidProvider: () => null,
      );
      expect(noUid.isEligible(app), isFalse);
      expect(await noUid.syncNow(app), SyncOutcome.notEligible);
    });

    test('مزامنة كاملة بمخزن وهمي: سحب ودمج ودفع', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await app.setSession(
        const Session(
          type: SessionType.google,
          displayName: 'مستخدم',
          uid: 'uid-1',
        ),
      );
      await app.setWilaya(16);
      final store = _FakeSyncStore(
        initial: {
          'streakDays': ['2026-12-10'],
          'settings': {'wilaya': 25},
          'settingsUpdatedAt': 9999999999999, // بعيد أحدث
          'bookmark': {'surah': 36, 'ayah': 1},
          'bookmarkUpdatedAt': 9999999999999,
          'progress': <String, Object?>{},
        },
      );
      final service = AccountSyncService(
        store: store,
        uidProvider: () => 'uid-1',
      );
      expect(await service.syncNow(app), SyncOutcome.synced);
      expect(app.wilaya.code, 25);
      expect(app.bookmark?.surah, 36);
      expect(app.completedDays.length, 1);
      expect(store.written, isNotNull);
      expect(store.written!['updatedAt'], isNotNull);
      expect(service.lastSyncAt(app), isNotNull);
    });
  });

  group('رياضيات بوصلة القبلة', () {
    // جهاز مستوٍ (شاشة للأعلى): تسارع +z، مجال شمالي منحدر.
    const flat = (x: 0.0, y: 0.0, z: 9.8);

    test('اتجاهات أساسية والجهاز مستوٍ', () {
      double heading(Vec3 mag) => headingFromSensors(accel: flat, mag: mag)!;
      expect(heading((x: 0, y: 20, z: -40)), closeTo(0, 0.001)); // شمال
      expect(heading((x: -20, y: 0, z: -40)), closeTo(90, 0.001)); // شرق
      expect(heading((x: 0, y: -20, z: -40)), closeTo(180, 0.001)); // جنوب
      expect(heading((x: 20, y: 0, z: -40)), closeTo(270, 0.001)); // غرب
    });

    test('تعويض الميل: جهاز مائل للأمام وهو يواجه الشمال', () {
      // إمالة 30° حول محور x (أعلى الهاتف يرتفع): الجاذبية والمجال
      // يدوران معًا في إحداثيات الجهاز، والاتجاه يبقى شمالًا.
      const tilt = 30 * math.pi / 180;
      Vec3 rotateX(Vec3 v) => (
        x: v.x,
        y: v.y * math.cos(tilt) + v.z * math.sin(tilt),
        z: -v.y * math.sin(tilt) + v.z * math.cos(tilt),
      );
      final heading = headingFromSensors(
        accel: rotateX(flat),
        mag: rotateX((x: 0, y: 20, z: -40)),
      );
      expect(heading, closeTo(0, 0.001));
    });

    test('قراءات منحلّة ترجع null', () {
      expect(
        headingFromSensors(accel: (x: 0, y: 0, z: 0), mag: (x: 0, y: 20, z: 0)),
        isNull,
      );
      expect(
        headingFromSensors(accel: flat, mag: (x: 0, y: 0, z: -40)),
        isNull,
      );
    });

    test('زاوية نسبية ومواجهة وتنعيم عبر الالتفاف', () {
      expect(relativeQiblaAngle(qiblaBearing: 105, heading: 105), 0);
      expect(relativeQiblaAngle(qiblaBearing: 10, heading: 350), 20);
      expect(relativeQiblaAngle(qiblaBearing: 350, heading: 10), 340);
      expect(isFacingQibla(qiblaBearing: 105, heading: 108), isTrue);
      expect(isFacingQibla(qiblaBearing: 105, heading: 120), isFalse);
      // تنعيم من 350 نحو 10 يعبر الصفر لا يرجع للخلف.
      expect(smoothHeading(350, 10, alpha: 0.5), closeTo(0, 0.001));
      expect(smoothHeading(0, 90, alpha: 0.25), closeTo(22.5, 0.001));
      expect(normalizeDegrees(-90), 270);
      expect(normalizeDegrees(450), 90);
    });
  });

  group('تذكيرات الكهف والأذكار', () {
    final algiers = wilayaByCode(16);
    // 2026-12-11 يوم جمعة (يُتحقق منه أدناه لا يُفترض).
    test('الكهف: أول جمعة قادمة 09:00', () {
      expect(DateTime(2026, 12, 11).weekday, DateTime.friday);
      final thursday = DateTime(2026, 12, 10, 20);
      final planned = planExtraReminders(
        now: thursday,
        wilaya: algiers,
        kahf: true,
        morningAdhkar: false,
        eveningAdhkar: false,
      );
      expect(planned.length, 1);
      expect(planned.single.at, DateTime(2026, 12, 11, 9));
      expect(planned.single.payload, kahfPayload);
    });

    test('الكهف: جمعة بعد التاسعة ← الجمعة التالية', () {
      final fridayMorning = DateTime(2026, 12, 11, 10);
      final planned = planExtraReminders(
        now: fridayMorning,
        wilaya: algiers,
        kahf: true,
        morningAdhkar: false,
        eveningAdhkar: false,
      );
      expect(planned.single.at, DateTime(2026, 12, 18, 9));
      // وجمعة قبل التاسعة ← اليوم نفسه.
      final fridayEarly = DateTime(2026, 12, 11, 7);
      final sameDay = planExtraReminders(
        now: fridayEarly,
        wilaya: algiers,
        kahf: true,
        morningAdhkar: false,
        eveningAdhkar: false,
      );
      expect(sameDay.single.at, DateTime(2026, 12, 11, 9));
    });

    test('أذكار الصباح فجر+30 والمساء عصر+30 لسبعة أيام', () {
      final now = DateTime(2026, 12, 11); // منتصف الليل
      final planned = planExtraReminders(
        now: now,
        wilaya: algiers,
        kahf: false,
        morningAdhkar: true,
        eveningAdhkar: true,
      );
      expect(planned.length, 14);
      final events = prayerEventsForDay(date: now, wilaya: algiers);
      final fajr = events.firstWhere((e) => e.info.key == 'fajr');
      final asr = events.firstWhere((e) => e.info.key == 'asr');
      final morning = planned.firstWhere(
        (n) => n.payload == adhkarMorningPayload,
      );
      final evening = planned.firstWhere(
        (n) => n.payload == adhkarEveningPayload,
      );
      expect(morning.at, fajr.at.add(const Duration(minutes: 30)));
      expect(evening.at, asr.at.add(const Duration(minutes: 30)));
      // مرتّبة والمستقبل فقط.
      for (var i = 1; i < planned.length; i++) {
        expect(planned[i].at.isAfter(planned[i - 1].at), isTrue);
      }
    });

    test('المفاتيح المطفأة لا تخطط، والمعرّفات لا تصادم الصلاة', () {
      final now = DateTime(2026, 12, 11);
      expect(
        planExtraReminders(
          now: now,
          wilaya: algiers,
          kahf: false,
          morningAdhkar: false,
          eveningAdhkar: false,
        ),
        isEmpty,
      );
      final prayerIds = planNotifications(
        now: now,
        wilaya: algiers,
        remindBeforeMinutes: 10,
        atTime: true,
        before: true,
      ).map((n) => n.id).toSet();
      final extra = planExtraReminders(
        now: now,
        wilaya: algiers,
        kahf: true,
        morningAdhkar: true,
        eveningAdhkar: true,
      );
      expect(extra.map((n) => n.id).toSet().length, extra.length);
      expect(extra.any((n) => prayerIds.contains(n.id)), isFalse);
    });

    test('مفاتيح v1.3.0 افتراضيًا مفعّلة وتحفظ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerNotificationService();
      expect(service.kahfReminder(prefs), isTrue);
      expect(service.adhkarMorningReminder(prefs), isTrue);
      expect(service.adhkarEveningReminder(prefs), isTrue);
      await service.setKahfReminder(prefs, false);
      expect(service.kahfReminder(prefs), isFalse);
      // ختم وقت الإعدادات للمزامنة.
      expect(prefs.getInt(syncSettingsUpdatedAtKey), isNotNull);
    });
  });
}

class _FakeSyncStore implements SyncStore {
  _FakeSyncStore({this.initial});
  final Map<String, dynamic>? initial;
  Map<String, Object?>? written;

  @override
  Future<Map<String, dynamic>?> read(String uid) async => initial;

  @override
  Future<void> write(String uid, Map<String, Object?> data) async {
    written = data;
  }
}
