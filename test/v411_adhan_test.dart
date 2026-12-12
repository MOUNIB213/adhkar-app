// اختبارات v4.1.1: إصلاح صمت الأذان — تحقق فعلي، احتياطي محلي،
// نتيجة وصفية، وملفات أصوات داخل التطبيق (يعمل دون إنترنت).
import 'dart:io';

import 'package:adhkar_app/notifications.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/adhan');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  PrayerNotificationService serviceWith({
    required Future<Object?> Function(MethodCall call) native,
    AdhanFallbackPlay? fallbackPlay,
    AdhanFallbackStop? fallbackStop,
  }) {
    messenger.setMockMethodCallHandler(channel, native);
    return PrayerNotificationService(
      adhanChannel: channel,
      fallbackPlay: fallbackPlay ?? (_) async => false,
      fallbackStop: fallbackStop ?? () async {},
    );
  }

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('testAdhan v4.1.1', () {
    test('الأصلي يعمل فعلًا: نتيجة native دون احتياطي', () async {
      var fallbackCalled = false;
      final service = serviceWith(
        native: (call) async => switch (call.method) {
          'playNow' => {'ok': true, 'error': null},
          'isPlaying' => {'playing': true, 'error': null},
          _ => null,
        },
        fallbackPlay: (_) async {
          fallbackCalled = true;
          return true;
        },
      );
      final result = await service.testAdhan(
        adhanSounds.first,
        verifyDelay: Duration.zero,
      );
      expect(result.outcome, AdhanTestOutcome.native);
      expect(result.ok, isTrue);
      expect(result.message, 'الأذان يعمل الآن');
      expect(fallbackCalled, isFalse);
    });

    test('الأصلي صامت: احتياطي محلي ونتيجة وصفية', () async {
      final service = serviceWith(
        native: (call) async => switch (call.method) {
          'playNow' => {'ok': true, 'error': null},
          'isPlaying' => {
            'playing': false,
            'error': 'openRawResourceFd returned null',
          },
          _ => null,
        },
        fallbackPlay: (_) async => true,
      );
      final result = await service.testAdhan(
        adhanSounds.first,
        verifyDelay: Duration.zero,
      );
      expect(result.outcome, AdhanTestOutcome.fallback);
      expect(result.ok, isTrue);
      expect(result.message, contains('احتياطيًا'));
      expect(result.error, contains('openRawResourceFd'));
    });

    test('فشل بدء الخدمة والاحتياطي: failed مع السبب', () async {
      final service = serviceWith(
        native: (call) async => {'ok': false, 'error': 'start service: denied'},
        fallbackPlay: (_) async => false,
      );
      final result = await service.testAdhan(
        adhanSounds.first,
        verifyDelay: Duration.zero,
      );
      expect(result.outcome, AdhanTestOutcome.failed);
      expect(result.ok, isFalse);
      expect(result.message, contains('تعذّر تشغيل الأذان'));
      expect(result.message, contains('denied'));
    });

    test('قناة مفقودة: يجرّب الاحتياطي بدل الانهيار', () async {
      final service = serviceWith(
        native: (call) async => throw MissingPluginException('no channel'),
        fallbackPlay: (_) async => true,
      );
      final result = await service.testAdhan(
        adhanSounds[1],
        verifyDelay: Duration.zero,
      );
      expect(result.outcome, AdhanTestOutcome.fallback);
    });

    test('الصامت: لا قناة ولا احتياطي', () async {
      var nativeCalled = false;
      final service = serviceWith(
        native: (call) async {
          nativeCalled = true;
          return null;
        },
      );
      final result = await service.testAdhan(adhanSoundById('silent'));
      expect(result.outcome, AdhanTestOutcome.silent);
      expect(nativeCalled, isFalse);
    });

    test('الإيقاف يوقف الأصلي والاحتياطي معًا', () async {
      var nativeStop = false;
      var fallbackStop = false;
      final service = serviceWith(
        native: (call) async {
          if (call.method == 'stop') nativeStop = true;
          return true;
        },
        fallbackStop: () async => fallbackStop = true,
      );
      await service.stopAdhan();
      expect(nativeStop, isTrue);
      expect(fallbackStop, isTrue);
    });
  });

  group('أصوات محلية دون إنترنت', () {
    test('لكل صوت نسخة raw ونسخة asset بنفس الاسم', () {
      for (final sound in adhanSounds.where((s) => !s.isSilent)) {
        expect(sound.assetPath, 'adhan/${sound.resource}.mp3');
        final raw = File('android/app/src/main/res/raw/${sound.resource}.mp3');
        final asset = File('assets/adhan/${sound.resource}.mp3');
        expect(raw.existsSync(), isTrue, reason: raw.path);
        expect(asset.existsSync(), isTrue, reason: asset.path);
        expect(asset.lengthSync(), raw.lengthSync(), reason: sound.id);
        expect(asset.lengthSync(), greaterThan(100000), reason: sound.id);
      }
      expect(adhanSoundById('silent').assetPath, isNull);
    });
  });
}
