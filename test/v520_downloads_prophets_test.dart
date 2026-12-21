// اختبارات v5.2.0: قرّاء جدد، تحميل من الإنترنت، قصص الأنبياء،
// شعار Google الحقيقي.
import 'dart:convert';
import 'dart:io';

import 'package:adhkar_app/downloads.dart';
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/prophets_data.dart';
import 'package:adhkar_app/recitation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('v5.2.0 قرّاء وأصوات جدد', () {
    test('24 قارئًا والجدد الثمانية بخوادم https', () {
      expect(reciters.length, 24);
      for (final id in [
        'juhani',
        'baleela',
        'islamsobhi',
        'faresabbad',
        'raadkurdi',
        'khalidjalil',
        'hanirifai',
        'abdulrahmanoosi',
      ]) {
        final r = reciters.firstWhere((e) => e.id == id);
        expect(r.surahServer, startsWith('https://'));
        expect(r.surahUrl(36), '${r.surahServer}036.mp3');
      }
    });

    test('5 أصوات أذان مدمجة + صامت، وملفاتها موجودة', () {
      expect(adhanSounds.where((s) => !s.isSilent).length, 5);
      for (final s in adhanSounds.where((s) => !s.isSilent)) {
        expect(
          File('android/app/src/main/res/raw/${s.resource}.mp3').existsSync(),
          isTrue,
          reason: s.id,
        );
        expect(File('assets/adhan/${s.resource}.mp3').existsSync(), isTrue);
      }
      final kotlin = File(
        'android/app/src/main/kotlin/com/mounibdev/adhkar/AdhanSounds.kt',
      ).readAsStringSync();
      expect(kotlin, contains('R.raw.adhan_makkah'));
      expect(kotlin, contains('R.raw.adhan_aishatu'));
    });

    test('شعار Google الحقيقي asset في زر الدخول', () {
      expect(File('assets/branding/google_g.png').existsSync(), isTrue);
      final login = File('lib/screens/login_screen.dart').readAsStringSync();
      expect(login, contains('assets/branding/google_g.png'));
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('assets/branding/google_g.png'),
      );
    });
  });

  group('تحميل من الإنترنت', () {
    test('تحليل قرّاء منزَّلين ورفض غير https', () {
      final list = parseDownloadedReciters(
        jsonEncode([
          {'id': 'x', 'nameAr': 'قارئ', 'surahServer': 'https://a.b/'},
          {'id': 'y', 'nameAr': 'سيئ', 'surahServer': 'http://a.b/'},
        ]),
      );
      expect(list.length, 1);
      expect(list.first.edition, 'mp3quran.x');
      expect(parseDownloadedReciters('تالف'), isEmpty);
    });

    test('بحث كتالوج mp3quran وجلب الخادم', () async {
      final client = MockClient((request) async {
        if (request.url.path == '/v4/reciters') {
          return http.Response(
            jsonEncode({
              'data': [
                {'code': 'test-reciter', 'name': 'قارئ تجريبي'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              {
                'audio': {'base': 'https://server1.mp3quran.net/test/'},
              },
            ],
          }),
          200,
        );
      });
      final found = await searchCatalogReciters('تجريبي', client: client);
      expect(found.single.code, 'test-reciter');
      final reciter = await fetchCatalogReciter(found.single, client: client);
      expect(reciter.surahUrl(1), 'https://server1.mp3quran.net/test/001.mp3');
    });

    test('كتالوج أذان التحميل بروابط https وتراخيص', () {
      expect(adhanDownloadCatalog, isNotEmpty);
      for (final s in adhanDownloadCatalog) {
        expect(s.downloadUrl, startsWith('https://commons.wikimedia.org/'));
        expect(s.description, contains('CC BY'));
      }
      final parsed = parseDownloadedAdhanSounds(
        jsonEncode([
          {
            'id': 'dl_x',
            'name': 'صوت',
            'description': 'CC BY',
            'filePath': '/data/adhan_downloads/dl_x.audio',
          },
        ]),
      );
      expect(parsed.single.isDownloaded, isTrue);
      expect(parsed.single.nativeKey, '/data/adhan_downloads/dl_x.audio');
      expect(parsed.single.isSilent, isFalse);
    });
  });

  group('قصص الأنبياء', () {
    test('25 قصة كاملة بعبرة ومرجع', () {
      expect(prophetStories.length, 25);
      expect(prophetStories.first.name, 'آدم');
      expect(prophetStories.last.name, contains('محمد'));
      for (final s in prophetStories) {
        expect(s.story.length, greaterThan(60), reason: s.name);
        expect(s.lesson, isNotEmpty);
        expect(s.reference, isNotEmpty);
      }
      final more = File('lib/screens/more_screen.dart').readAsStringSync();
      expect(more, contains('قصص الأنبياء'));
      expect(more, contains('ProphetsScreen'));
    });
  });
}
