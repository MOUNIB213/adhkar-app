// اختبارات منطق v2.0.0 النقي: تقويم هجري، تعديل صلوات، مفضلة، ورد،
// إحصائيات، تصدير/استعادة، رمضان، فائدة اليوم، والأقسام الإضافية.
import 'package:adhkar_app/adhkar_data.dart';
import 'package:adhkar_app/adhkar_extra_data.dart';
import 'package:adhkar_app/v2_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HijriCalendar', () {
    test('round-trip gregorian -> hijri -> gregorian', () {
      for (final date in [
        DateTime(2026, 12, 11),
        DateTime(2024, 2, 29),
        DateTime(2000, 1, 1),
        DateTime(2030, 6, 15),
        DateTime(1990, 7, 23),
      ]) {
        final h = HijriCalendar.fromGregorian(date);
        expect(HijriCalendar.toGregorian(h), date, reason: '$date -> $h');
      }
    });

    test('round-trip over a full hijri year', () {
      for (var m = 1; m <= 12; m++) {
        final days = HijriCalendar.daysInMonth(1448, m);
        for (var d = 1; d <= days; d++) {
          final h = HijriDate(1448, m, d);
          expect(HijriCalendar.fromGregorian(HijriCalendar.toGregorian(h)), h);
        }
      }
    });

    test('known tabular date matches existing gregorianToHijri', () {
      final date = DateTime(2026, 12, 11);
      final raw = gregorianToHijri(date);
      final h = HijriCalendar.fromGregorian(date);
      expect((h.year, h.month, h.day), (raw.year, raw.month, raw.day));
      expect(h.format(), contains(h.monthName));
      expect(hijriMonths.length, 12);
    });

    test('adjustDays shifts by one day both ways', () {
      final date = DateTime(2026, 12, 11);
      final base = HijriCalendar.fromGregorian(date);
      expect(HijriCalendar.fromGregorian(date, adjustDays: 1), base.addDays(1));
      expect(
        HijriCalendar.fromGregorian(date, adjustDays: -1),
        base.addDays(-1),
      );
      // العكس متسق: نفس التعديل في الاتجاهين يعيد التاريخ الأصلي.
      expect(
        HijriCalendar.toGregorian(
          HijriCalendar.fromGregorian(date, adjustDays: 1),
          adjustDays: 1,
        ),
        date,
      );
    });

    test('days in month/year tabular rules', () {
      expect(HijriCalendar.daysInMonth(1447, 1), 30); // محرم فردي
      expect(HijriCalendar.daysInMonth(1447, 2), 29); // صفر زوجي
      expect(HijriCalendar.daysInMonth(1447, 9), 30); // رمضان
      // 1447: ((11*1447+14)%30)=... نتحقق من الاتساق بدل رقم محفوظ.
      final sum = [
        for (var m = 1; m <= 12; m++) HijriCalendar.daysInMonth(1447, m),
      ].fold(0, (a, b) => a + b);
      expect(sum, HijriCalendar.daysInYear(1447));
      expect(HijriCalendar.daysInYear(1447), anyOf(354, 355));
      // ذو الحجة 30 فقط في الكبيسة.
      for (var y = 1440; y < 1470; y++) {
        expect(
          HijriCalendar.daysInMonth(y, 12),
          HijriCalendar.isLeapYear(y) ? 30 : 29,
        );
      }
      // 11 سنة كبيسة في كل دورة 30.
      final leaps = [
        for (var y = 1441; y <= 1470; y++)
          if (HijriCalendar.isLeapYear(y)) y,
      ];
      expect(leaps.length, 11);
    });

    test('occasions', () {
      List<String> keys(HijriDate h) =>
          HijriCalendar.occasionsFor(h).map((o) => o.key).toList();
      expect(keys(const HijriDate(1448, 1, 1)), contains('newYear'));
      expect(keys(const HijriDate(1448, 1, 10)), contains('ashura'));
      expect(keys(const HijriDate(1448, 3, 12)), contains('mawlid'));
      expect(keys(const HijriDate(1448, 9, 1)), contains('ramadanStart'));
      expect(keys(const HijriDate(1448, 9, 27)), contains('lastTenRamadan'));
      expect(
        keys(const HijriDate(1448, 9, 20)),
        isNot(contains('lastTenRamadan')),
      );
      expect(keys(const HijriDate(1448, 10, 1)), contains('eidFitr'));
      expect(keys(const HijriDate(1448, 12, 9)), contains('arafah'));
      expect(keys(const HijriDate(1448, 12, 10)), contains('eidAdha'));
      for (final d in [11, 12, 13]) {
        expect(keys(HijriDate(1448, 12, d)), contains('tashreeq'));
      }
      // ليلة القدر دون جزم: لا مناسبة باسمها بيوم محدد.
      for (var d = 21; d <= 30; d++) {
        final occ = HijriCalendar.occasionsFor(HijriDate(1448, 9, d));
        expect(occ.any((o) => o.title.contains('ليلة القدر')), isFalse);
        expect(
          occ.firstWhere((o) => o.key == 'lastTenRamadan').note,
          contains('دون جزم'),
        );
      }
    });

    test('white days 13/14/15', () {
      for (final d in [13, 14, 15]) {
        expect(HijriDate(1448, 5, d).isWhiteDay, isTrue);
      }
      for (final d in [12, 16]) {
        expect(HijriDate(1448, 5, d).isWhiteDay, isFalse);
      }
    });

    test('monthDays grid is complete and ordered', () {
      final days = HijriCalendar.monthDays(1448, 9);
      expect(days.length, HijriCalendar.daysInMonth(1448, 9));
      expect(days.first.hijri, const HijriDate(1448, 9, 1));
      for (var i = 1; i < days.length; i++) {
        expect(days[i].gregorian.difference(days[i - 1].gregorian).inDays, 1);
      }
    });

    test('nextOccasion finds upcoming eid', () {
      final next = HijriCalendar.nextOccasion(const HijriDate(1448, 9, 2));
      expect(next, isNotNull);
      expect(next!.occasion.key, 'lastTenRamadan');
      expect(next.daysUntil, 19);
      final afterRamadan = HijriCalendar.nextOccasion(
        const HijriDate(1448, 10, 2),
      );
      expect(afterRamadan!.occasion.key, 'arafah');
    });

    test('HijriDate ordering and equality', () {
      expect(const HijriDate(1448, 1, 1) < const HijriDate(1448, 1, 2), isTrue);
      expect(const HijriDate(1448, 1, 1), const HijriDate(1448, 1, 1));
      expect(
        const HijriDate(1448, 12, 29).addDays(2).year,
        HijriCalendar.daysInMonth(1448, 12) == 30 ? 1449 : 1449,
      );
    });
  });

  group('PrayerOffsets', () {
    test('apply and clamp', () {
      final o = PrayerOffsets({'fajr': 5, 'isha': -3, 'dhuhr': 500});
      expect(o.offsetFor('fajr'), 5);
      expect(o.offsetFor('asr'), 0);
      expect(o.offsetFor('dhuhr'), PrayerOffsets.maxMinutes);
      final t = DateTime(2026, 12, 11, 5, 30);
      expect(o.apply('fajr', t), DateTime(2026, 12, 11, 5, 35));
      expect(o.applyToHours('isha', 19.5), closeTo(19.45, 1e-9));
    });

    test('unknown keys and zeros dropped; withOffset immutable', () {
      final o = PrayerOffsets({'bogus': 10, 'fajr': 0});
      expect(o.isEmpty, isTrue);
      final o2 = o.withOffset('maghrib', -2);
      expect(o.isEmpty, isTrue);
      expect(o2.offsetFor('maghrib'), -2);
      expect(o2.withOffset('maghrib', 0).isEmpty, isTrue);
    });

    test('json round-trip and tolerant decode', () {
      final o = PrayerOffsets({'fajr': 2, 'asr': -1});
      expect(PrayerOffsets.decode(o.encode()), o);
      expect(PrayerOffsets.decode(null).isEmpty, isTrue);
      expect(PrayerOffsets.decode('not json').isEmpty, isTrue);
      expect(
        PrayerOffsets.fromJson({'fajr': 'x', 'isha': 4.6}).offsetFor('isha'),
        5,
      );
      expect(PrayerOffsets.keys, containsAll(['fajr', 'isha', 'sunrise']));
    });
  });

  group('Favorites', () {
    const item = FavoriteItem(
      type: FavoriteType.dhikr,
      id: 'morning:0',
      title: 'آية الكرسي',
      text: 'الله لا إله إلا هو',
    );

    test('toggle add/remove', () {
      final (f1, added) = const Favorites.empty().toggle(item);
      expect(added, isTrue);
      expect(f1.contains(FavoriteType.dhikr, 'morning:0'), isTrue);
      final (f2, added2) = f1.toggle(item);
      expect(added2, isFalse);
      expect(f2.isEmpty, isTrue);
    });

    test('same id different type coexists; dedupe', () {
      const ayah = FavoriteItem(
        type: FavoriteType.ayah,
        id: 'morning:0',
        title: 'آية',
        text: 'نص',
      );
      final f = Favorites([item, ayah, item]);
      expect(f.length, 2);
      expect(f.byType(FavoriteType.ayah).single, ayah);
      expect(f.remove(FavoriteType.dhikr, 'morning:0').length, 1);
    });

    test('json round-trip and tolerant decode', () {
      final f = Favorites([item]);
      final back = Favorites.decode(f.encode());
      expect(back.length, 1);
      expect(back.items.single.uniqueKey, 'dhikr:morning:0');
      expect(back.items.single.text, item.text);
      expect(Favorites.decode('[]').isEmpty, isTrue);
      expect(Favorites.decode('broken').isEmpty, isTrue);
      expect(
        Favorites.decode('[{"type":"nope","id":"x","text":"y"}]').isEmpty,
        isTrue,
      );
    });
  });

  group('WirdGoal', () {
    test('progress, remaining, complete', () {
      const w = WirdGoal(
        dailyTarget: 100,
        doneToday: 40,
        dateKey: '2026-12-11',
      );
      expect(w.progress, 0.4);
      expect(w.percent, 40);
      expect(w.remaining, 60);
      expect(w.isComplete, isFalse);
      expect(
        w.addProgress(70, today: DateTime(2026, 12, 11)).isComplete,
        isTrue,
      );
      expect(
        w.addProgress(70, today: DateTime(2026, 12, 11)).progress,
        1.0, // يُقصّ عند 1
      );
    });

    test('new day resets progress', () {
      const w = WirdGoal(dailyTarget: 50, doneToday: 50, dateKey: '2026-12-11');
      final next = w.addProgress(5, today: DateTime(2026, 12, 12));
      expect(next.doneToday, 5);
      expect(next.dateKey, '2026-12-12');
      expect(w.rollover(DateTime(2026, 12, 12)).doneToday, 0);
      expect(w.rollover(DateTime(2026, 12, 11)).doneToday, 50);
    });

    test('no goal and json round-trip', () {
      const w = WirdGoal(dailyTarget: 0, doneToday: 10);
      expect(w.hasGoal, isFalse);
      expect(w.progress, 0);
      expect(w.isComplete, isFalse);
      final back = WirdGoal.decode(
        const WirdGoal(
          dailyTarget: 33,
          doneToday: 11,
          dateKey: '2026-01-01',
        ).encode(),
      );
      expect(
        (back.dailyTarget, back.doneToday, back.dateKey),
        (33, 11, '2026-01-01'),
      );
      expect(WirdGoal.decode('broken').dailyTarget, 100);
    });
  });

  group('ActivityStats', () {
    final stats = ActivityStats({
      '2026-12-05': 10,
      '2026-12-09': 5,
      '2026-12-10': 7,
      '2026-12-11': 3,
      '2026-11-30': 100,
      'bad-key': 9,
      '2026-12-01': 0,
    });

    test('totals and series with zeros', () {
      expect(stats.total, 125);
      expect(stats.activeDays, 5);
      expect(stats.countOn(DateTime(2026, 12, 11)), 3);
      final week = stats.weeklySeries(DateTime(2026, 12, 11));
      expect(week.length, 7);
      expect(week.map((d) => d.count).toList(), [10, 0, 0, 0, 5, 7, 3]);
      expect(stats.weeklyTotal(DateTime(2026, 12, 11)), 25);
      expect(stats.monthlySeries(DateTime(2026, 12, 11)).length, 30);
      expect(stats.totalInMonth(2026, 12), 25);
      expect(stats.totalInMonth(2026, 11), 100);
      expect(stats.bestDay!.count, 100);
      expect(stats.averagePerActiveDay, 25);
    });

    test('streaks', () {
      expect(stats.currentStreak(DateTime(2026, 12, 11)), 3);
      // صباح اليوم التالي قبل أي نشاط: السلسلة لا تنكسر.
      expect(stats.currentStreak(DateTime(2026, 12, 12)), 3);
      expect(stats.currentStreak(DateTime(2026, 12, 13)), 0);
      expect(stats.longestStreak, 3);
      expect(const ActivityStats.empty().longestStreak, 0);
      expect(const ActivityStats.empty().bestDay, isNull);
    });

    test('add and json round-trip', () {
      final s2 = stats.add(DateTime(2026, 12, 11), 2);
      expect(s2.countOn(DateTime(2026, 12, 11)), 5);
      expect(stats.countOn(DateTime(2026, 12, 11)), 3);
      expect(ActivityStats.decode(s2.encode()).total, 127);
      expect(ActivityStats.decode('broken').total, 0);
    });

    test('dateKey helpers', () {
      expect(dateKeyOf(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseDateKey('2026-02-29'), isNull); // 2026 ليست كبيسة
      expect(parseDateKey('2024-02-29'), DateTime(2024, 2, 29));
      expect(parseDateKey('2026-13-01'), isNull);
    });
  });

  group('ExportData', () {
    test('build/parse round-trip keeps safe types only', () {
      final raw = ExportData.encodeExport({
        'wilaya': 16,
        'name': 'منيب',
        'reminders': true,
        'font': 28.0,
        'streakDays': ['2026-12-11'],
        'bad': {'nested': 1},
        '': 'empty key',
      }, exportedAt: DateTime(2026, 12, 11, 22));
      final bundle = ExportData.parseExport(raw);
      expect(bundle.version, ExportData.currentVersion);
      expect(bundle.exportedAt, DateTime(2026, 12, 11, 22));
      expect(bundle.data['wilaya'], 16);
      expect(bundle.data['streakDays'], ['2026-12-11']);
      expect(bundle.data.containsKey('bad'), isFalse);
      expect(bundle.data.containsKey(''), isFalse);
    });

    test('parse rejects invalid bundles', () {
      expect(() => ExportData.parseExport('not json'), throwsFormatException);
      expect(() => ExportData.parseExport('[]'), throwsFormatException);
      expect(
        () => ExportData.parseExport('{"app":"other","version":1,"data":{}}'),
        throwsFormatException,
      );
      expect(
        () => ExportData.parseExport(
          '{"app":"adhkar_app","version":99,"data":{}}',
        ),
        throwsFormatException,
      );
      expect(
        () => ExportData.parseExport(
          '{"app":"adhkar_app","version":1,"data":{"x":{"y":1}}}',
        ),
        throwsFormatException,
      );
      expect(
        () => ExportData.parseExport(
          '{"app":"adhkar_app","version":1,"data":{"x":[1,2]}}',
        ),
        throwsFormatException,
      );
    });

    test('isRestorableEntry accepts known keys with right types (L-4)', () {
      expect(ExportData.isRestorableEntry('adhkar:notifyAt', true), isTrue);
      expect(ExportData.isRestorableEntry('adhkar:wilaya', 16), isTrue);
      expect(ExportData.isRestorableEntry('adhkar:quran:fontSize', 22), isTrue);
      expect(ExportData.isRestorableEntry('adhkar:method', 'MWL'), isTrue);
      expect(
        ExportData.isRestorableEntry('adhkar:streak:days', ['2026-12-11']),
        isTrue,
      );
      expect(
        ExportData.isRestorableEntry(
          'adhkar:progress:2026-12-11:morning',
          '[1]',
        ),
        isTrue,
      );
      expect(
        ExportData.isRestorableEntry('adhkar:quran:surah:2', 'نص'),
        isTrue,
      );
    });

    test(
      'isRestorableEntry rejects session, unknown and wrong types (L-4)',
      () {
        expect(ExportData.isRestorableEntry('adhkar:session', '{}'), isFalse);
        expect(ExportData.isRestorableEntry('adhkar:evil', true), isFalse);
        expect(ExportData.isRestorableEntry('adhkar:notifyAt', 'yes'), isFalse);
        expect(ExportData.isRestorableEntry('adhkar:wilaya', '16'), isFalse);
        expect(
          ExportData.isRestorableEntry('adhkar:streak:days', [1, 2]),
          isFalse,
        );
        expect(ExportData.isRestorableEntry('other:key', true), isFalse);
      },
    );
  });

  group('RamadanCalc', () {
    final fajr = DateTime(2026, 2, 18, 6, 0);
    final maghrib = DateTime(2026, 2, 18, 18, 30);

    test('imsak = fajr - minutes, iftar = maghrib', () {
      expect(RamadanCalc.imsak(fajr), DateTime(2026, 2, 18, 5, 50));
      expect(
        RamadanCalc.imsak(fajr, minutesBefore: 15),
        DateTime(2026, 2, 18, 5, 45),
      );
      expect(RamadanCalc.imsak(fajr, minutesBefore: -5), fajr);
      expect(RamadanCalc.iftar(maghrib), maghrib);
      expect(
        RamadanCalc.fastingDuration(fajr: fajr, maghrib: maghrib),
        const Duration(hours: 12, minutes: 40),
      );
      expect(
        RamadanCalc.untilIftar(DateTime(2026, 2, 18, 18), maghrib),
        const Duration(minutes: 30),
      );
      expect(
        RamadanCalc.untilIftar(DateTime(2026, 2, 18, 19), maghrib),
        isNull,
      );
    });

    test('ramadan day / remaining / until', () {
      const h = HijriDate(1447, 9, 10);
      expect(RamadanCalc.ramadanDay(h), 10);
      expect(
        RamadanCalc.daysRemainingInRamadan(h),
        HijriCalendar.daysInMonth(1447, 9) - 10,
      );
      expect(RamadanCalc.daysUntilRamadan(h), 0);
      expect(RamadanCalc.ramadanDay(const HijriDate(1447, 8, 1)), isNull);
      // من 1 شعبان إلى 1 رمضان = أيام شعبان (29 جدوليًا).
      expect(
        RamadanCalc.daysUntilRamadan(const HijriDate(1447, 8, 1)),
        HijriCalendar.daysInMonth(1447, 8),
      );
      // بعد رمضان: حتى رمضان السنة التالية.
      final until = RamadanCalc.daysUntilRamadan(const HijriDate(1447, 10, 1));
      expect(until, greaterThan(300));
      expect(until, lessThan(355));
    });

    test('dayInfo only inside ramadan', () {
      final info = RamadanCalc.dayInfo(
        hijri: const HijriDate(1447, 9, 25),
        fajr: fajr,
        maghrib: maghrib,
      );
      expect(info, isNotNull);
      expect(info!.isLastTen, isTrue);
      expect(info.imsak, DateTime(2026, 2, 18, 5, 50));
      expect(info.iftar, maghrib);
      expect(
        RamadanCalc.dayInfo(
          hijri: const HijriDate(1447, 8, 25),
          fajr: fajr,
          maghrib: maghrib,
        ),
        isNull,
      );
    });
  });

  group('Faida', () {
    test('list is ~30 with sources', () {
      expect(faidas.length, greaterThanOrEqualTo(30));
      for (final f in faidas) {
        expect(f.text, isNotEmpty);
        expect(f.source, isNotEmpty);
      }
      // معرّفات فريدة للمفضلة.
      expect(faidas.map((f) => f.id).toSet().length, faidas.length);
    });

    test('deterministic per day, changes next day, cycles fully', () {
      final d = DateTime(2026, 12, 11);
      expect(faidaForDay(d), same(faidaForDay(DateTime(2026, 12, 11, 23))));
      expect(
        faidaForDay(d.add(const Duration(days: 1))),
        isNot(same(faidaForDay(d))),
      );
      final seen = {
        for (var i = 0; i < faidas.length; i++)
          faidaForDay(d.add(Duration(days: i))).id,
      };
      expect(seen.length, faidas.length);
    });
  });

  group('extra adhkar sections', () {
    test('all requested sections exist with items', () {
      final keys = extraAdhkarSections.map((s) => s.key).toSet();
      expect(
        keys,
        containsAll([
          'enterHome',
          'leaveHome',
          'enterMosque',
          'leaveMosque',
          'travel',
          'beforeFood',
          'afterFood',
          'misc',
        ]),
      );
      for (final s in extraAdhkarSections) {
        expect(s.items, isNotEmpty, reason: s.key);
        expect(s.title, isNotEmpty);
        for (final item in s.items) {
          expect(item.text, isNotEmpty, reason: '${s.key}/${item.title}');
          expect(item.count, greaterThan(0));
        }
      }
    });

    test('keys do not clash with base sections; lookup works', () {
      final baseKeys = adhkarSections.map((s) => s.key).toSet();
      for (final s in extraAdhkarSections) {
        expect(baseKeys.contains(s.key), isFalse, reason: s.key);
      }
      expect(
        allAdhkarSections.length,
        adhkarSections.length + extraAdhkarSections.length,
      );
      expect(findAdhkarSection('travel')!.title, 'أدعية السفر');
      expect(findAdhkarSection('morning'), isNotNull);
      expect(findAdhkarSection('nope'), isNull);
    });
  });
}
