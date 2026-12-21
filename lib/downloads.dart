/// تحميل المزيد من الإنترنت (v5.2.0): قرّاء من كتالوج mp3quran
/// الرسمي (API v4 بلا مفتاح) وأصوات أذان حرة الترخيص من
/// Wikimedia Commons. المنزَّل يُحفظ على الجهاز ويعمل دون إنترنت
/// بعدها؛ لا شيء يُنزَّل تلقائيًا — كل تحميل بضغطة المستخدم.
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notifications.dart';
import 'recitation.dart';

const String downloadedRecitersKey = 'adhkar:v520:downloadedReciters';
const String downloadedAdhanKey = 'adhkar:v520:downloadedAdhan';

/// قراءة القرّاء المنزَّلين من التفضيلات وتسجيلهم في القائمة العامة.
List<Reciter> loadDownloadedReciters(SharedPreferences prefs) {
  final list = parseDownloadedReciters(prefs.getString(downloadedRecitersKey));
  registerDownloadedReciters(list);
  return list;
}

List<Reciter> parseDownloadedReciters(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in decoded.whereType<Map<String, dynamic>>())
        if (item['id'] is String &&
            item['nameAr'] is String &&
            item['surahServer'] is String &&
            (item['surahServer'] as String).startsWith('https://'))
          Reciter(
            id: item['id'] as String,
            edition: 'mp3quran.${item['id']}',
            nameAr: item['nameAr'] as String,
            surahServer: item['surahServer'] as String,
          ),
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> saveDownloadedReciters(
  SharedPreferences prefs,
  List<Reciter> list,
) async {
  await prefs.setString(
    downloadedRecitersKey,
    jsonEncode([
      for (final r in list)
        {'id': r.id, 'nameAr': r.nameAr, 'surahServer': r.surahServer},
    ]),
  );
  registerDownloadedReciters(list);
}

/// نتيجة بحث في كتالوج mp3quran قبل الإضافة.
class CatalogReciter {
  const CatalogReciter({required this.code, required this.nameAr});
  final String code;
  final String nameAr;
}

/// بحث قرّاء في mp3quran API v4 (بلا مفتاح، مجاني).
Future<List<CatalogReciter>> searchCatalogReciters(
  String query, {
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  final uri = Uri.https('api.mp3quran.net', '/v4/reciters', {'q': query});
  final res = await c.get(uri).timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) {
    throw HttpException('mp3quran-http-${res.statusCode}');
  }
  final decoded =
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  final data = decoded['data'] as List<dynamic>? ?? const [];
  return [
    for (final item in data.whereType<Map<String, dynamic>>())
      if (item['code'] is String && item['name'] is String)
        CatalogReciter(
          code: item['code'] as String,
          nameAr: item['name'] as String,
        ),
  ];
}

/// جلب خادم صوت قارئ من الكتالوج وتحويله لقارئ قابل للاختيار.
/// يرمي إن لم توجد تلاوة كاملة/خادم https.
Future<Reciter> fetchCatalogReciter(
  CatalogReciter catalog, {
  http.Client? client,
}) async {
  final c = client ?? http.Client();
  final uri = Uri.https('api.mp3quran.net', '/v4/recitations', {
    'reciter': catalog.code,
  });
  final res = await c.get(uri).timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) {
    throw HttpException('mp3quran-http-${res.statusCode}');
  }
  final decoded =
      jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  final data = decoded['data'] as List<dynamic>? ?? const [];
  for (final item in data.whereType<Map<String, dynamic>>()) {
    final audio = item['audio'] as Map<String, dynamic>?;
    final base = audio?['base'] as String?;
    if (base != null && base.startsWith('https://')) {
      return Reciter(
        id: catalog.code,
        edition: 'mp3quran.${catalog.code}',
        nameAr: catalog.nameAr,
        surahServer: base,
      );
    }
  }
  throw const HttpException('mp3quran-no-audio');
}

// ---------------------------------------------------------------------------
// أصوات أذان قابلة للتحميل (تراخيص حرة موثقة في ADHAN_SOUNDS.md)
// ---------------------------------------------------------------------------

/// كتالوج أصوات الأذان المنزَّلة عند الطلب من Wikimedia Commons.
const List<AdhanSound> adhanDownloadCatalog = [
  AdhanSound(
    id: 'dl_makkah2012',
    name: 'أذان مغرب الحرم — 2012',
    description: 'Maghrib Adhan at Masjid al Haram — 3omar Faruq (CC BY 3.0)',
    resource: null,
    channelId: 'adhan_at_time_v2_dl_makkah2012',
    downloadUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Maghrib%20Adhan%20at%20the%20Masjid%20al%20Haram%2C%20Mecca%20-%2025%20Feb%2C%202012.webm',
  ),
  AdhanSound(
    id: 'dl_malmo',
    name: 'أذان فجر — مالمو',
    description: 'Eid al-Fitr Fajr azan at Malmö Mosque (CC BY 3.0)',
    resource: null,
    channelId: 'adhan_at_time_v2_dl_malmo',
    downloadUrl: 'https://commons.wikimedia.org/wiki/Special:FilePath/Eid%20al-Fitr%20Fajr%20azan%20at%20Malm%C3%B6%20Mosque%20-%2019%20August%202012.webm',
  ),
];

List<AdhanSound> loadDownloadedAdhanSounds(SharedPreferences prefs) {
  final list = parseDownloadedAdhanSounds(prefs.getString(downloadedAdhanKey));
  registerDownloadedAdhanSounds(list);
  return list;
}

List<AdhanSound> parseDownloadedAdhanSounds(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in decoded.whereType<Map<String, dynamic>>())
        if (item['id'] is String &&
            item['name'] is String &&
            item['filePath'] is String)
          AdhanSound(
            id: item['id'] as String,
            name: item['name'] as String,
            description: item['description'] as String? ?? 'صوت منزَّل',
            resource: null,
            channelId: 'adhan_at_time_v2_${item['id']}',
            filePath: item['filePath'] as String,
          ),
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> saveDownloadedAdhanSounds(
  SharedPreferences prefs,
  List<AdhanSound> list,
) async {
  await prefs.setString(
    downloadedAdhanKey,
    jsonEncode([
      for (final s in list)
        {
          'id': s.id,
          'name': s.name,
          'description': s.description,
          'filePath': s.filePath,
        },
    ]),
  );
  registerDownloadedAdhanSounds(list);
}

/// تنزيل صوت كتالوج إلى مستندات التطبيق وإرجاع نسخته الجاهزة.
/// يُكتب لملف مؤقت ثم يُعاد تسميته كي لا يبقى ملف ناقص.
Future<AdhanSound> downloadAdhanSound(
  AdhanSound catalog, {
  http.Client? client,
  Future<Directory> Function()? documentsDir,
}) async {
  final url = catalog.downloadUrl;
  if (url == null) throw ArgumentError('لا رابط تحميل لهذا الصوت');
  final c = client ?? http.Client();
  final res = await c.get(Uri.parse(url)).timeout(const Duration(minutes: 3));
  if (res.statusCode != 200 || res.bodyBytes.length < 10000) {
    throw HttpException('adhan-download-http-${res.statusCode}');
  }
  final docs = await (documentsDir ?? getApplicationDocumentsDirectory)();
  final dir = Directory('${docs.path}/adhan_downloads');
  if (!await dir.exists()) await dir.create(recursive: true);
  final file = File('${dir.path}/${catalog.id}.audio');
  final tmp = File('${file.path}.part');
  await tmp.writeAsBytes(res.bodyBytes, flush: true);
  await tmp.rename(file.path);
  return AdhanSound(
    id: catalog.id,
    name: catalog.name,
    description: catalog.description,
    resource: null,
    channelId: catalog.channelId,
    filePath: file.path,
  );
}
