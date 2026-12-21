/// اختبارات توحيد القرّاء مع بوت v6.1: 16 قارئًا بالترتيب نفسه،
/// مصدر سورة كاملة mp3quran لكلٍّ، آية-بآية لمن ثبت مصدره فقط،
/// ترحيل الاختيار المحفوظ من قائمة العشرين، وتشغيل السورة
/// الكاملة بثًّا (معاينة/تنقّل/تكرار/تبديل قارئ) دون كسر المشغّل.
library;

import 'dart:async';

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/recitation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeUrlPlayer implements SeekableAyahPlayer, UrlAyahPlayer {
  final List<String> playedFiles = [];
  final List<String> playedUrls = [];
  final _complete = StreamController<void>.broadcast();
  bool paused = false;

  @override
  Future<void> playFile(String path) async => playedFiles.add(path);
  @override
  Future<void> playUrl(String url) async => playedUrls.add(url);
  @override
  Future<void> pause() async => paused = true;
  @override
  Future<void> resume() async => paused = false;
  @override
  Future<void> stop() async {}
  @override
  Stream<void> get onComplete => _complete.stream;
  @override
  Stream<Duration> get onPosition => const Stream.empty();
  @override
  Stream<Duration> get onDuration => const Stream.empty();
  @override
  Future<void> seek(Duration position) async {}
  @override
  Future<void> setRate(double rate) async {}
  @override
  Future<void> dispose() async => _complete.close();

  void complete() => _complete.add(null);
}

class FakeCache implements ReciterAudioCache {
  @override
  Future<String?> cachedPathFor(Reciter reciter, int globalAyah) async => null;
  @override
  Future<String> downloadFor(Reciter reciter, int globalAyah) async =>
      '/cache/${reciter.cacheDir}/$globalAyah.mp3';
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
  group('قائمة الستة عشر الموحّدة مع البوت', () {
    test('الأسماء والترتيب كما البوت v6.1 تمامًا', () {
      expect(reciters.take(16).map((r) => r.nameAr).toList(), [
        'عبد الباسط عبد الصمد',
        'محمد صديق المنشاوي',
        'محمود خليل الحصري',
        'مشاري راشد العفاسي',
        'عبد الرحمن السديس',
        'سعود الشريم',
        'ماهر المعيقلي',
        'سعد الغامدي',
        'ياسر الدوسري',
        'ناصر القطامي',
        'إدريس أبكر',
        'محمد اللحيدان',
        'أحمد بن علي العجمي',
        'أبو بكر الشاطري',
        'علي الحذيفي',
        'محمد أيوب',
      ]);
      expect(reciters.take(16).map((r) => r.id).toList(), [
        'abdulbasit',
        'minshawi',
        'husary',
        'alafasy',
        'sudais',
        'shuraim',
        'muaiqly',
        'saadghamdi',
        'yasserdosari',
        'qatami',
        'idreesabkar',
        'luhaidan',
        'ajamy',
        'shaatree',
        'hudhaify',
        'muhammadayyoub',
      ]);
    });

    test('خوادم السورة الكاملة هي خوادم البوت (مع تصحيح أيوب)', () {
      final servers = {for (final r in reciters) r.id: r.surahServer};
      expect(
        servers['abdulbasit'],
        'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r3/',
      );
      expect(
        servers['saadghamdi'],
        'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/',
      );
      expect(
        servers['luhaidan'],
        'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/',
      );
      // خادم البوت muhammad-ayyoub يرد 404؛ الصحيح ayyub.
      expect(
        servers['muhammadayyoub'],
        'https://cdn.mp3quran.net/audio/muhammad-ayyub/r1/',
      );
      for (final r in reciters) {
        expect(r.surahUrl(1), '${r.surahServer}001.mp3', reason: r.id);
        expect(r.surahUrl(114), '${r.surahServer}114.mp3', reason: r.id);
      }
    });

    test('11 آية-بآية و5 سورة كاملة فقط', () {
      expect(reciters.where((r) => r.hasAyahAudio).map((r) => r.id).toList(), [
        'abdulbasit',
        'minshawi',
        'husary',
        'alafasy',
        'sudais',
        'shuraim',
        'muaiqly',
        'ajamy',
        'shaatree',
        'hudhaify',
        'muhammadayyoub',
      ]);
      expect(
        reciters
            .take(16)
            .where((r) => !r.hasAyahAudio)
            .map((r) => r.id)
            .toList(),
        ['saadghamdi', 'yasserdosari', 'qatami', 'idreesabkar', 'luhaidan'],
      );
      // رابط آية لقارئ سورة كاملة خطأ صريح لا رابط مكسور صامت.
      expect(
        () => reciterByEdition('mp3quran.qatami').ayahUrl(1),
        throwsStateError,
      );
      // مجلدات كاش قرّاء الآية كما كانت (لا يضيع كاش المستخدم).
      expect(defaultReciter.cacheDir, 'alafasy');
      expect(reciterByEdition('ar.husary').cacheDir, 'husary');
      expect(reciterByEdition('mp3quran.saadghamdi').cacheDir, 'saadghamdi');
    });
  });

  group('حفظ الاختيار والترحيل من قائمة العشرين', () {
    test('نفس المفتاح: اختيار قديم باقٍ، ومحذوف يرحَّل بأمان', () async {
      // طبعات القارئ نفسه المحذوفة ترجع لطبعتِه الباقية.
      expect(reciterByEdition('ar.abdulsamad').id, 'abdulbasit');
      expect(reciterByEdition('ar.husarymujawwad').id, 'husary');
      expect(reciterByEdition('ar.minshawimujawwad').id, 'minshawi');
      // قرّاء حُذفوا كليًا يرجعون للعفاسي.
      for (final gone in [
        'ar.ibrahimakhbar',
        'ar.muhammadjibreel',
        'ar.hanirifai',
        'ar.aymanswoaid',
        'ar.abdullahbasfar',
        'ar.parhizgar',
      ]) {
        expect(reciterByEdition(gone), defaultReciter, reason: gone);
      }
      // معرّف البوت وقيمة السورة الكاملة المحفوظة يُقبلان.
      expect(reciterByEdition('yasserdosari').id, 'yasserdosari');
      expect(reciterByEdition('mp3quran.idreesabkar').id, 'idreesabkar');

      SharedPreferences.setMockInitialValues({
        'adhkar:v21:reciter': 'ar.husarymujawwad',
      });
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(app.reciter.id, 'husary');
      await app.setReciter(reciterByEdition('mp3quran.luhaidan'));
      expect(prefs.getString('adhkar:v21:reciter'), 'mp3quran.luhaidan');
      expect(AppController(prefs).reciter.id, 'luhaidan');
    });
  });

  group('تشغيل السورة الكاملة', () {
    test('يبثّ ملف السورة، بلا آية جارية ولا حفظ موضع', () async {
      final player = FakeUrlPlayer();
      final saved = <(int, int)>[];
      final c = RecitationController(
        player: player,
        cache: FakeCache(),
        reciter: reciterByEdition('mp3quran.saadghamdi'),
        onPositionSaved: (s, a) => saved.add((s, a)),
      );
      expect(c.isFullSurahMode, isTrue);
      await c.playFrom(36, 58);
      expect(player.playedUrls, [
        'https://cdn.mp3quran.net/audio/saad-ghamdi/r1/036.mp3',
      ]);
      expect(player.playedFiles, isEmpty);
      expect(c.surah, 36);
      expect(c.ayah, isNull);
      expect(c.isCurrent(36, 58), isFalse);
      expect(c.status, RecitationStatus.playing);
      expect(saved, isEmpty);
      c.dispose();
    });

    test('زر أي آية في السورة الجارية يبدّل الإيقاف، وأخرى تبدأها', () async {
      final player = FakeUrlPlayer();
      final c = RecitationController(
        player: player,
        cache: FakeCache(),
        reciter: reciterByEdition('mp3quran.qatami'),
      );
      await c.toggleAyah(18, 1);
      expect(player.playedUrls.last, endsWith('/nasser-qatami/r1/018.mp3'));
      await c.toggleAyah(18, 40);
      expect(c.status, RecitationStatus.paused);
      expect(player.playedUrls.length, 1);
      await c.toggleAyah(18, 40);
      expect(c.status, RecitationStatus.playing);
      await c.toggleAyah(19, 1);
      expect(player.playedUrls.last, endsWith('/019.mp3'));
      c.dispose();
    });

    test('التالي/السابق بين السور، والنهاية: تكرار/تالية/توقف', () async {
      final player = FakeUrlPlayer();
      final c = RecitationController(
        player: player,
        cache: FakeCache(),
        reciter: reciterByEdition('mp3quran.idreesabkar'),
        autoNextSurah: true,
      );
      await c.playFrom(112, 1);
      await c.next();
      expect(c.surah, 113);
      await c.previous();
      expect(c.surah, 112);
      player.complete();
      await flush();
      await flush();
      expect(c.surah, 113); // السورة التالية تلقائيًا
      c.autoNextSurah = false;
      c.repeat = RecitationRepeat.ayah; // عند السورة الكاملة = تكرارها
      player.complete();
      await flush();
      await flush();
      expect(c.surah, 113);
      expect(c.status, RecitationStatus.playing);
      c.repeat = RecitationRepeat.off;
      player.complete();
      await flush();
      await flush();
      expect(c.status, RecitationStatus.idle);
      c.dispose();
    });

    test('معاينة السورة الكاملة: الفاتحة كاملة ثم توقف', () async {
      final player = FakeUrlPlayer();
      final c = RecitationController(
        player: player,
        cache: FakeCache(),
        reciter: reciterByEdition('mp3quran.luhaidan'),
      );
      await c.playPreview();
      expect(player.playedUrls, [
        'https://cdn.mp3quran.net/audio/muhammad-luhaidan/r1/001.mp3',
      ]);
      player.complete();
      await flush();
      await flush();
      expect(c.status, RecitationStatus.idle);
      expect(player.playedUrls.length, 1);
      c.dispose();
    });

    test('تبديل القارئ أثناء التشغيل بين الوضعين لا يكسر المشغّل', () async {
      final player = FakeUrlPlayer();
      final c = RecitationController(player: player, cache: FakeCache());
      await c.playFrom(2, 255);
      expect(player.playedFiles.last, '/cache/alafasy/262.mp3');
      await c.setReciter(reciterByEdition('mp3quran.yasserdosari'));
      expect(player.playedUrls.last, endsWith('/yasser-dosari/r1/002.mp3'));
      expect(c.ayah, isNull);
      await c.setReciter(reciterByEdition('ar.husary'));
      // من سورة كاملة إلى آية: من أول السورة.
      expect(player.playedFiles.last, '/cache/husary/8.mp3');
      expect(c.isCurrent(2, 1), isTrue);
      c.dispose();
    });
  });
}
