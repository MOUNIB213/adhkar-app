/// اختبارات v2.1.0: اختيار القارئ وحفظه وروابطه المتحقق منها،
/// إعدادات التلاوة (سورة تالية/تكرار/آخر موضع/معاينة/سحب)،
/// وهوية «ذكر» النظيفة v4.0.
library;

import 'dart:async';

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/recitation.dart';
import 'package:adhkar_app/screens/recitation_ui.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/v2_logic.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeSeekablePlayer implements SeekableAyahPlayer {
  final List<String> played = [];
  final _complete = StreamController<void>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  final _duration = StreamController<Duration>.broadcast();
  Duration? sought;
  double? rate;

  @override
  Future<void> playFile(String path) async => played.add(path);
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> stop() async {}
  @override
  Stream<void> get onComplete => _complete.stream;
  @override
  Stream<Duration> get onPosition => _position.stream;
  @override
  Stream<Duration> get onDuration => _duration.stream;
  @override
  Future<void> seek(Duration position) async => sought = position;
  @override
  Future<void> setRate(double value) async => rate = value;
  @override
  Future<void> dispose() async {
    await _complete.close();
    await _position.close();
    await _duration.close();
  }

  void complete() => _complete.add(null);
  void emitDuration(Duration d) => _duration.add(d);
}

class FakeReciterCache implements ReciterAudioCache {
  final List<String> downloads = [];

  @override
  Future<String?> cachedPathFor(Reciter reciter, int globalAyah) async => null;
  @override
  Future<String> downloadFor(Reciter reciter, int globalAyah) async {
    final path = '/cache/${reciter.cacheDir}/$globalAyah.mp3';
    downloads.add(path);
    return path;
  }

  @override
  Future<String?> cachedPath(int globalAyah) =>
      cachedPathFor(defaultReciter, globalAyah);
  @override
  Future<String> download(int globalAyah) =>
      downloadFor(defaultReciter, globalAyah);
  @override
  Future<int> cacheSizeBytes() async => 0;
  @override
  Future<int> cachedCountFor(Reciter reciter) async => 0;
  @override
  Future<void> clearCache() async {}
}

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  group('القرّاء وروابطهم المتحقق منها', () {
    test('16 قارئًا موحّدين مع البوت، لكلٍّ سورة كاملة وبعضهم آية', () {
      expect(reciters.length, 16);
      expect(reciters.map((r) => r.id).toSet().length, 16);
      expect(reciters.map((r) => r.edition).toSet().length, 16);
      for (final r in reciters) {
        expect(r.nameAr, isNotEmpty, reason: r.id);
        expect(r.surahServer, startsWith('https://cdn.mp3quran.net/audio/'));
        expect(r.surahServer, endsWith('/'));
        if (r.hasAyahAudio) {
          expect(r.edition, startsWith('ar.'), reason: r.id);
          expect([64, 128], contains(r.bitrate), reason: r.id);
        } else {
          expect(r.edition, 'mp3quran.${r.id}', reason: r.id);
          expect(r.bitrate, isNull, reason: r.id);
        }
      }
      expect(reciters.where((r) => r.hasAyahAudio).length, 11);
    });

    test('روابط CDN على النمط الحالي بمعدل بت كل قارئ', () {
      expect(
        reciterByEdition('ar.alafasy').ayahUrl(262),
        'https://cdn.islamic.network/quran/audio/128/ar.alafasy/262.mp3',
      );
      expect(
        reciterByEdition('ar.abdulbasitmurattal').ayahUrl(1),
        'https://cdn.islamic.network/quran/audio/64/'
        'ar.abdulbasitmurattal/1.mp3',
      );
      expect(
        reciterByEdition('ar.muhammadayyoub').ayahUrl(6236),
        'https://cdn.islamic.network/quran/audio/128/'
        'ar.muhammadayyoub/6236.mp3',
      );
      expect(
        reciterByEdition('ar.abdurrahmaansudais').surahUrl(36),
        'https://cdn.mp3quran.net/audio/abdulrahman-sudais/r1/036.mp3',
      );
      // المستبعدون لفشل المصدر غير مدرجين.
      final editions = reciters.map((r) => r.edition).toSet();
      expect(editions, isNot(contains('ar.abdullahawad')));
      expect(editions, isNot(contains('ar.ahmedneana')));
      expect(editions, isNot(contains('ar.abdulrahmanalsudais')));
    });

    test('معرّف مجهول/فارغ يرجع للعفاسي، وكاش العفاسي بمجلده القديم', () {
      expect(reciterByEdition(null), defaultReciter);
      expect(reciterByEdition('ar.unknown'), defaultReciter);
      expect(defaultReciter.cacheDir, 'alafasy');
      expect(reciterByEdition('ar.husary').cacheDir, 'husary');
    });
  });

  group('حفظ اختيار القارئ وإعدادات v2.1', () {
    test('القارئ يبقى بعد إعادة إنشاء المتحكم (إعادة تشغيل)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(app.reciter, defaultReciter);
      await app.setReciter(reciterByEdition('ar.mahermuaiqly'));
      await app.setAutoNextSurah(true);
      await app.setRepeatMode(RecitationRepeat.surah);
      await app.setReduceMotion(true);
      await app.saveLastRecitation(18, 10);

      final restarted = AppController(prefs);
      expect(restarted.reciter.edition, 'ar.mahermuaiqly');
      expect(restarted.autoNextSurah, isTrue);
      expect(restarted.repeatMode, RecitationRepeat.surah);
      expect(restarted.reduceMotion, isTrue);
      expect(restarted.lastRecitation?.surah, 18);
      expect(restarted.lastRecitation?.ayah, 10);
      expect(MotionPrefs.reduceMotion.value, isTrue);
      MotionPrefs.reduceMotion.value = false;
    });

    test('مفاتيح v2.1 قابلة للاستعادة بأنواعها الصحيحة فقط (L-4)', () {
      expect(
        ExportData.isRestorableEntry('adhkar:v21:reciter', 'ar.husary'),
        isTrue,
      );
      expect(
        ExportData.isRestorableEntry('adhkar:v21:reduceMotion', true),
        isTrue,
      );
      expect(
        ExportData.isRestorableEntry('adhkar:v21:autoNextSurah', 'نعم'),
        isFalse,
      );
      expect(
        ExportData.isRestorableEntry('adhkar:v21:repeatMode', 'ayah'),
        isTrue,
      );
      expect(
        ExportData.isRestorableEntry('adhkar:v21:lastRecitation', '2:255'),
        isTrue,
      );
    });
  });

  group('آلة حالات التلاوة مع القارئ', () {
    test('تغيير القارئ أثناء التشغيل يعيد الآية الحالية بصوته', () async {
      final player = FakeSeekablePlayer();
      final cache = FakeReciterCache();
      final c = RecitationController(player: player, cache: cache);
      await c.playFrom(2, 255);
      expect(player.played.last, '/cache/alafasy/262.mp3');
      await c.setReciter(reciterByEdition('ar.husary'));
      expect(c.reciter.edition, 'ar.husary');
      expect(player.played.last, '/cache/husary/262.mp3');
      expect(c.status, RecitationStatus.playing);
      expect(c.isCurrent(2, 255), isTrue);
      c.dispose();
    });

    test('المعاينة تشغّل الفاتحة 1 وتتوقف عند نهايتها دون متابعة', () async {
      final player = FakeSeekablePlayer();
      final c = RecitationController(
        player: player,
        cache: FakeReciterCache(),
        reciter: reciterByEdition('ar.minshawi'),
      );
      await c.playPreview();
      expect(c.isPreview, isTrue);
      expect(player.played.last, '/cache/minshawi/1.mp3');
      player.complete();
      await flush();
      await flush();
      expect(c.status, RecitationStatus.idle);
      expect(player.played.length, 1);
      c.dispose();
    });

    test('تكرار الآية يعيدها، وتكرار السورة يرجع لأولها', () async {
      final player = FakeSeekablePlayer();
      final c = RecitationController(
        player: player,
        cache: FakeReciterCache(),
        repeat: RecitationRepeat.ayah,
      );
      await c.playFrom(112, 2);
      player.complete();
      await flush();
      await flush();
      expect(c.ayah, 2);
      c.repeat = RecitationRepeat.surah;
      await c.playFrom(112, 4);
      player.complete();
      await flush();
      await flush();
      expect(c.surah, 112);
      expect(c.ayah, 1);
      c.dispose();
    });

    test('السورة التالية تلقائيًا عند نهاية السورة، وبدونها توقف', () async {
      final player = FakeSeekablePlayer();
      final c = RecitationController(
        player: player,
        cache: FakeReciterCache(),
        autoNextSurah: true,
      );
      await c.playFrom(112, 4);
      player.complete();
      await flush();
      await flush();
      expect(c.surah, 113);
      expect(c.ayah, 1);
      c.autoNextSurah = false;
      await c.playFrom(114, 6);
      player.complete();
      await flush();
      await flush();
      expect(c.status, RecitationStatus.idle);
      c.dispose();
    });

    test('التالي/السابق يعبران حدود السور، والسحب يُقيَّد بالمدة', () async {
      final player = FakeSeekablePlayer();
      final c = RecitationController(player: player, cache: FakeReciterCache());
      await c.playFrom(1, 7);
      await c.next();
      expect((c.surah, c.ayah), (2, 1));
      await c.previous();
      expect((c.surah, c.ayah), (1, 7));
      player.emitDuration(const Duration(seconds: 30));
      await flush();
      await c.seek(const Duration(seconds: 90));
      expect(player.sought, const Duration(seconds: 30));
      await c.seek(const Duration(seconds: -5));
      expect(player.sought, Duration.zero);
      c.dispose();
    });

    test('آخر موضع يُبلَّغ عند بدء كل آية (لا في المعاينة)', () async {
      final saved = <(int, int)>[];
      final c = RecitationController(
        player: FakeSeekablePlayer(),
        cache: FakeReciterCache(),
        onPositionSaved: (s, a) => saved.add((s, a)),
      );
      await c.playPreview();
      expect(saved, isEmpty);
      await c.playFrom(36, 1);
      expect(saved, [(36, 1)]);
      c.dispose();
    });
  });

  group('هوية نظيفة v4.0 بلا أبيض أو زجاج', () {
    test('ألوان الهوية النهائية', () {
      expect(PColors.navy, const Color(0xFF00433D));
      expect(PColors.deepBlue, const Color(0xFF0D5C54));
      expect(PColors.ivory, const Color(0xFFFFEFD6));
      expect(PColors.gold, const Color(0xFFD2A444));
      expect(PColors.teal, const Color(0xFF0D5C54));
      // أسطح مسطحة معتمة في الوضعين، لا زجاج شفاف.
      expect(AppPalette.dark.glass.a, 1);
      expect(AppPalette.light.glass.a, 1);
      expect(AppPalette.light.page, isNot(const Color(0xFFFFFFFF)));
      expect(AppPalette.dark.page, isNot(const Color(0xFFFFFFFF)));
    });

    test('فاتح كريمي وداكن زمردي عميق', () {
      final light = buildTheme(Brightness.light);
      expect(light.scaffoldBackgroundColor, AppPalette.light.page);
      expect(light.colorScheme.primary, PColors.navy);
      expect(light.colorScheme.secondary, PColors.goldDeep);
      final dark = buildTheme(Brightness.dark);
      expect(dark.scaffoldBackgroundColor, PColors.darkBg);
      expect(dark.colorScheme.primary, const Color(0xFF8FD3C9));
      expect(dark.colorScheme.surface, PColors.darkBg);
    });
  });

  group('واجهة اختيار القارئ والمشغّل', () {
    Future<AppController> guestApp() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      return AppController(prefs);
    }

    testWidgets('بحث واختيار قارئ يحفظه ويغلق النافذة', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await guestApp();
      await tester.pumpWidget(
        AppScope(
          controller: app,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => FilledButton(
                  onPressed: () => showReciterPicker(context),
                  child: const Text('افتح'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('اختيار القارئ'), findsOneWidget);
      expect(find.text('مشاري راشد العفاسي'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'المعيقلي');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('ماهر المعيقلي'), findsOneWidget);
      expect(find.text('مشاري راشد العفاسي'), findsNothing);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.ensureVisible(find.text('ماهر المعيقلي'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('ماهر المعيقلي'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(app.reciter.edition, 'ar.mahermuaiqly');
      expect(find.text('اختيار القارئ'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('المشغّل المصغّر مخفي عند السكون', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MiniPlayerBar(onOpen: (_, _) {})),
        ),
      );
      await tester.pump();
      expect(find.byIcon(Icons.graphic_eq), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
