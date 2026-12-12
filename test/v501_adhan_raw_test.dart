import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// v5.0.1: أصوات الأذان في res/raw كانت تُحذف من بناء الإصدار لأن
/// الوصول إليها كان بالاسم فقط (getIdentifier). هذه الاختبارات تمنع
/// رجوع ذلك: إشارات R.raw.* مباشرة + keep.xml + تعطيل التقليص.
void main() {
  const sounds = ['adhan', 'adhan_azeez', 'adhan_andrewler'];

  test('كل صوت أذان له ملف raw وإشارة R.raw مباشرة وkeep', () {
    final kotlin = File(
      'android/app/src/main/kotlin/com/mounibdev/adhkar/AdhanSounds.kt',
    ).readAsStringSync();
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    for (final sound in sounds) {
      expect(
        File('android/app/src/main/res/raw/$sound.mp3').existsSync(),
        isTrue,
        reason: 'missing raw file $sound',
      );
      expect(kotlin, contains('R.raw.$sound'));
      expect(keep, contains('@raw/$sound'));
    }
  });

  test('الخدمة والمنبّه يستخدمان AdhanSounds لا getIdentifier وحده', () {
    for (final file in ['AdhanService.kt', 'AdhanAlarm.kt']) {
      final src = File('android/app/src/main/kotlin/com/mounibdev/adhkar/$file')
          .readAsStringSync();
      expect(src, contains('AdhanSounds.resId'), reason: file);
      expect(src, isNot(contains('.getIdentifier(')), reason: file);
    }
  });

  test('تقليص الموارد معطّل صراحة في بناء الإصدار', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isShrinkResources = false'));
    expect(gradle, contains('isMinifyEnabled = false'));
  });
}
