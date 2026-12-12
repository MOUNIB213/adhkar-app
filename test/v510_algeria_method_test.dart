import 'package:adhkar_app/prayer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('طريقة الجزائر v5.1.0', () {
    test('خنشلة 2026-12-12 تطابق مواقيت مسجد قايس', () {
      final events = prayerEventsForDay(
        date: DateTime(2026, 12, 12),
        wilaya: wilayaByCode(40),
      );
      final byKey = {for (final e in events) e.info.key: e.timeText};
      expect(byKey['fajr'], '06:02');
      expect(byKey['dhuhr'], '12:27');
      expect(byKey['asr'], '15:03');
      expect(byKey['maghrib'], '17:23');
      expect(byKey['isha'], '18:46');
      // الإمساك = الفجر - 10 = 05:52 كما في لقطة المسجد.
      final fajr = events.first.hours;
      expect(formatTime(fajr - 10 / 60), '05:52');
    });

    test('الافتراضية هي الجزائر وMWL بلا احتياط كما كانت', () {
      expect(calcMethods.first.key, 'Algeria');
      final mwl = prayerEventsForDay(
        date: DateTime(2026, 12, 12),
        wilaya: wilayaByCode(40),
        method: 'MWL',
      );
      expect(mwl.first.timeText, '06:00');
    });

    test('التعديل اليدوي يعمل فوق الاحتياط', () {
      final events = prayerEventsForDay(
        date: DateTime(2026, 12, 12),
        wilaya: wilayaByCode(40),
        offsetsMinutes: const {'maghrib': -4},
      );
      expect(
        events.firstWhere((e) => e.info.key == 'maghrib').timeText,
        '17:19',
      );
    });

    test('عينة ولايات: ترتيب سليم وفروق منطقية عن MWL', () {
      for (final code in [16, 31, 25, 1, 11, 56, 23, 47]) {
        final date = DateTime(2026, 12, 12);
        final dz = prayerEventsForDay(date: date, wilaya: wilayaByCode(code));
        final mwl = prayerEventsForDay(
          date: date,
          wilaya: wilayaByCode(code),
          method: 'MWL',
        );
        for (var i = 1; i < dz.length; i++) {
          expect(dz[i].hours, greaterThan(dz[i - 1].hours));
        }
        for (var i = 0; i < dz.length; i++) {
          final diff = (dz[i].hours - mwl[i].hours) * 60;
          expect(diff, inInclusiveRange(0, 4.01));
        }
      }
    });
  });
}
