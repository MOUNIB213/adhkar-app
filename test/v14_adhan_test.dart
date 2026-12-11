// اختبارات v1.4.0: تصنيف تنبيه الآذان ومفتاحه الافتراضي.
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final algiers = wilayaByCode(16);
  final midnight = DateTime(2026, 12, 11);

  group('notificationKindFor', () {
    final planned = planNotifications(
      now: midnight,
      wilaya: algiers,
      remindBeforeMinutes: 10,
      atTime: true,
      before: true,
    );
    final extras = planExtraReminders(
      now: midnight,
      wilaya: algiers,
      kahf: true,
      morningAdhkar: true,
      eveningAdhkar: true,
    );

    test('«عند الوقت» آذان إن فُعّل، وatTime إن أُطفئ', () {
      final atTime = planned.where((n) => !n.isBefore);
      expect(atTime, isNotEmpty);
      for (final n in atTime) {
        expect(
          notificationKindFor(n, adhanEnabled: true),
          NotificationKind.adhan,
        );
        expect(
          notificationKindFor(n, adhanEnabled: false),
          NotificationKind.atTime,
        );
      }
    });

    test('«قبل» والكهف والأذكار عادية دائمًا', () {
      for (final n in [...planned.where((n) => n.isBefore), ...extras]) {
        expect(
          notificationKindFor(n, adhanEnabled: true),
          NotificationKind.normal,
          reason: '$n',
        );
      }
    });
  });

  group('مفتاح الآذان', () {
    test('مفعّل افتراضيًا ويُحفظ عند التبديل', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = PrayerNotificationService();
      expect(service.adhanAtTime(prefs), isTrue);
      await service.setAdhanAtTime(prefs, false);
      expect(service.adhanAtTime(prefs), isFalse);
      await service.setAdhanAtTime(prefs, true);
      expect(service.adhanAtTime(prefs), isTrue);
    });
  });
}
