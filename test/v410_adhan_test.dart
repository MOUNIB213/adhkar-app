// اختبارات v4.1.0: أذان لكل صلاة، اختيار الصوت، خطة المنبّهات.
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final wilaya = wilayaByCode(16);
  final now = DateTime(2026, 12, 12);

  group('planAdhanAlarms', () {
    test('الخمس افتراضيًا ولكل يوم', () {
      final alarms = planAdhanAlarms(
        now: now,
        wilaya: wilaya,
        globalEnabled: true,
        enabledPrayers: adhanPrayerKeys.toSet(),
        sound: adhanSounds.first,
        days: 2,
      );
      expect(alarms.map((a) => a.prayerKey).toSet(), adhanPrayerKeys.toSet());
      expect(alarms.length, 10);
    });

    test('إطفاء صلاة يزيلها وحدها', () {
      final alarms = planAdhanAlarms(
        now: now,
        wilaya: wilaya,
        globalEnabled: true,
        enabledPrayers: {'fajr', 'maghrib'},
        sound: adhanSounds.first,
        days: 1,
      );
      expect(alarms.map((a) => a.prayerKey), ['fajr', 'maghrib']);
    });

    test('المفتاح العام أو الصامت يلغي المنبّهات', () {
      for (final alarms in [
        planAdhanAlarms(
          now: now,
          wilaya: wilaya,
          globalEnabled: false,
          enabledPrayers: adhanPrayerKeys.toSet(),
          sound: adhanSounds.first,
        ),
        planAdhanAlarms(
          now: now,
          wilaya: wilaya,
          globalEnabled: true,
          enabledPrayers: adhanPrayerKeys.toSet(),
          sound: adhanSoundById('silent'),
        ),
      ]) {
        expect(alarms, isEmpty);
      }
    });
  });

  group('تفضيلات الأذان', () {
    test('لكل صلاة مفتاحها والصوت محفوظ', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerNotificationService();
      expect(service.adhanEnabledPrayers(prefs), adhanPrayerKeys.toSet());
      await service.setAdhanForPrayer(prefs, 'dhuhr', false);
      expect(service.adhanForPrayer(prefs, 'dhuhr'), isFalse);
      expect(service.adhanForPrayer(prefs, 'asr'), isTrue);
      await service.setAdhanSound(prefs, adhanSoundById('azeez'));
      expect(service.adhanSound(prefs).resource, 'adhan_azeez');
      expect(
        service.adhanSound(prefs).channelId,
        isNot(adhanSounds.first.channelId),
      );
    });

    test('قيمة صوت مجهولة ترجع للحالي', () {
      expect(adhanSoundById('???').id, 'beautiful');
      expect(adhanSounds.where((s) => !s.isSilent).length, 5);
      expect(
        adhanSounds.map((s) => s.channelId).toSet().length,
        adhanSounds.length,
      );
    });
  });

  test('تصنيف الإشعار يحترم صلاة بلا أذان', () {
    final planned = planNotifications(
      now: now,
      wilaya: wilaya,
      remindBeforeMinutes: 0,
      atTime: true,
      before: false,
      days: 1,
    );
    final dhuhr = planned.firstWhere((n) => n.prayerKey == 'dhuhr');
    final fajr = planned.firstWhere((n) => n.prayerKey == 'fajr');
    expect(
      notificationKindFor(dhuhr, adhanEnabled: true, adhanPrayers: {'fajr'}),
      NotificationKind.atTime,
    );
    expect(
      notificationKindFor(fajr, adhanEnabled: true, adhanPrayers: {'fajr'}),
      NotificationKind.adhan,
    );
  });
}
