/// تلاوة المصحف آيةً آية بصوت مشاري راشد العفاسي (v1.3.0).
///
/// - المصدر: `https://cdn.islamic.network/quran/audio/128/ar.alafasy/
///   {globalAyahNumber}.mp3` — ترقيم الآيات العام 1..6236 يُحسب من
///   أعداد آيات السور في [surahs] (quran_data.dart).
/// - كل آية تُنزَّل أول مرة إلى مجلد مستندات التطبيق
///   (`recitation/alafasy/<global>.mp3`) ثم تُشغَّل من الملف المحلي،
///   فتعمل الآيات المنزَّلة دون إنترنت بعدها. أثناء تشغيل آية
///   يُنزَّل ما بعدها في الخلفية لتقدّم سلس.
/// - دون اتصال وآية غير منزَّلة: رسالة عربية واضحة، لا انهيار.
/// - [RecitationController] آلة حالات قابلة للاختبار بمشغّل وكاش
///   وهميين عبر [AyahPlayer] و[AyahAudioCache].
library;

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'quran_data.dart';

/// مجموع آيات المصحف (6236).
int get totalAyahs => surahs.fold(0, (sum, s) => sum + s.ayahCount);

/// الرقم العام للآية [ayah] في السورة [surah] (1..6236).
/// يرمي [ArgumentError] خارج النطاق.
int globalAyahNumber(int surah, int ayah) {
  if (surah < 1 || surah > surahs.length) {
    throw ArgumentError.value(surah, 'surah', 'سورة خارج 1..114');
  }
  final meta = surahs[surah - 1];
  if (ayah < 1 || ayah > meta.ayahCount) {
    throw ArgumentError.value(ayah, 'ayah', 'آية خارج 1..${meta.ayahCount}');
  }
  var offset = 0;
  for (var i = 0; i < surah - 1; i++) {
    offset += surahs[i].ayahCount;
  }
  return offset + ayah;
}

/// رابط MP3 الآية برقمها العام بصوت العفاسي (128kbps).
String alafasyAyahUrl(int globalAyah) =>
    'https://cdn.islamic.network/quran/audio/128/ar.alafasy/$globalAyah.mp3';

const String recitationOfflineMessage =
    'تعذّر تحميل التلاوة: لا اتصال بالإنترنت على الأرجح. '
    'الآيات التي سمعتها من قبل محفوظة على جهازك وتعمل دون اتصال.';

/// مشغّل آية واحدة — واجهة ضيقة كي تُختبر آلة الحالات بوهمي.
abstract interface class AyahPlayer {
  /// تشغيل ملف محلي [path] من البداية.
  Future<void> playFile(String path);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();

  /// ينطلق عند انتهاء الآية الحالية طبيعيًا.
  Stream<void> get onComplete;
  Future<void> dispose();
}

/// تنفيذ حقيقي بـaudioplayers (لا إعداد أندرويد إضافي مطلوب:
/// التشغيل داخل التطبيق فقط، بلا خدمة خلفية/إشعار وسائط).
class AudioplayersAyahPlayer implements AyahPlayer {
  AudioplayersAyahPlayer([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;

  @override
  Future<void> playFile(String path) =>
      _player.play(DeviceFileSource(path), mode: PlayerMode.mediaPlayer);

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> dispose() => _player.dispose();
}

/// كاش ملفات التلاوة على القرص.
abstract interface class AyahAudioCache {
  /// مسار الملف المحلي إن كان منزَّلًا، وإلا null.
  Future<String?> cachedPath(int globalAyah);

  /// تنزيل الآية وحفظها، وإرجاع مسارها. يرمي عند الفشل (دون اتصال…).
  Future<String> download(int globalAyah);
}

/// كاش حقيقي: مستندات التطبيق + تنزيل http إلى ملف مؤقت ثم إعادة
/// تسمية، كي لا يبقى ملف ناقص يُشغَّل لاحقًا كأنه كامل.
class FileAyahAudioCache implements AyahAudioCache {
  FileAyahAudioCache({
    http.Client? httpClient,
    Future<Directory> Function()? documentsDir,
  }) : _http = httpClient ?? http.Client(),
       _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  final http.Client _http;
  final Future<Directory> Function() _documentsDir;

  Future<File> _fileFor(int globalAyah) async {
    final docs = await _documentsDir();
    final dir = Directory('${docs.path}/recitation/alafasy');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$globalAyah.mp3');
  }

  @override
  Future<String?> cachedPath(int globalAyah) async {
    final file = await _fileFor(globalAyah);
    if (await file.exists() && await file.length() > 0) return file.path;
    return null;
  }

  @override
  Future<String> download(int globalAyah) async {
    final existing = await cachedPath(globalAyah);
    if (existing != null) return existing;
    final file = await _fileFor(globalAyah);
    final res = await _http
        .get(Uri.parse(alafasyAyahUrl(globalAyah)))
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
      throw HttpException('recitation-http-${res.statusCode}');
    }
    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(res.bodyBytes, flush: true);
    await tmp.rename(file.path);
    return file.path;
  }
}

enum RecitationStatus { idle, loading, playing, paused, error }

/// آلة حالات التلاوة داخل سورة واحدة: تشغيل من آية، إيقاف مؤقت/
/// استئناف، تقدّم تلقائي لآية بعد آية حتى نهاية السورة ثم توقف.
class RecitationController extends ChangeNotifier {
  RecitationController({AyahPlayer? player, AyahAudioCache? cache})
    : _player = player ?? AudioplayersAyahPlayer(),
      _cache = cache ?? FileAyahAudioCache() {
    _completeSub = _player.onComplete.listen((_) => _onAyahComplete());
  }

  final AyahPlayer _player;
  final AyahAudioCache _cache;
  late final StreamSubscription<void> _completeSub;

  RecitationStatus _status = RecitationStatus.idle;
  int? _surah;
  int? _ayah;
  String? _error;

  /// عدّاد جيل: أي طلب جديد يُبطل نتائج الطلبات الأقدم غير المنتهية
  /// (تنزيل بطيء لآية تجاوزها المستخدم لا يسرق التشغيل).
  int _generation = 0;
  bool _disposed = false;

  RecitationStatus get status => _status;
  int? get surah => _surah;
  int? get ayah => _ayah;
  String? get error => _error;
  bool get isActive => _status != RecitationStatus.idle;

  bool isCurrent(int surah, int ayah) => _surah == surah && _ayah == ayah;

  void _set(RecitationStatus status, {String? error}) {
    _status = status;
    _error = error;
    if (!_disposed) notifyListeners();
  }

  /// تشغيل الآية [ayah] من السورة [surah] والمتابعة تلقائيًا بعدها
  /// حتى نهاية السورة («تشغيل من هنا»).
  Future<void> playFrom(int surah, int ayah) async {
    final gen = ++_generation;
    _surah = surah;
    _ayah = ayah;
    _set(RecitationStatus.loading);
    try {
      final global = globalAyahNumber(surah, ayah);
      final path =
          await _cache.cachedPath(global) ?? await _cache.download(global);
      if (gen != _generation || _disposed) return;
      await _player.playFile(path);
      if (gen != _generation || _disposed) return;
      _set(RecitationStatus.playing);
      _prefetchNext(surah, ayah);
    } catch (_) {
      if (gen != _generation || _disposed) return;
      _set(RecitationStatus.error, error: recitationOfflineMessage);
    }
  }

  /// زر الآية نفسها: إن كانت هي الحالية بدّل تشغيل/إيقاف مؤقت،
  /// وإلا ابدأ منها.
  Future<void> toggleAyah(int surah, int ayah) async {
    if (isCurrent(surah, ayah)) {
      switch (_status) {
        case RecitationStatus.playing:
          await pause();
          return;
        case RecitationStatus.paused:
          await resume();
          return;
        case RecitationStatus.loading:
          return; // جارٍ التحميل أصلًا
        case RecitationStatus.error:
        case RecitationStatus.idle:
          break; // إعادة محاولة من الآية نفسها
      }
    }
    await playFrom(surah, ayah);
  }

  Future<void> pause() async {
    if (_status != RecitationStatus.playing) return;
    await _player.pause();
    _set(RecitationStatus.paused);
  }

  Future<void> resume() async {
    if (_status != RecitationStatus.paused) return;
    await _player.resume();
    _set(RecitationStatus.playing);
  }

  /// إيقاف كامل وإخفاء شريط التلاوة.
  Future<void> stop() async {
    _generation++;
    try {
      await _player.stop();
    } catch (_) {}
    _surah = null;
    _ayah = null;
    _set(RecitationStatus.idle);
  }

  void _onAyahComplete() {
    if (_disposed || _status != RecitationStatus.playing) return;
    final surah = _surah;
    final ayah = _ayah;
    if (surah == null || ayah == null) return;
    if (ayah >= surahs[surah - 1].ayahCount) {
      // نهاية السورة: توقف نظيف (لا قفز لسورة تالية دون طلب).
      unawaited(stop());
      return;
    }
    unawaited(playFrom(surah, ayah + 1));
  }

  /// تنزيل الآية التالية في الخلفية أثناء التشغيل (أفضل جهد).
  void _prefetchNext(int surah, int ayah) {
    if (ayah >= surahs[surah - 1].ayahCount) return;
    unawaited(() async {
      try {
        await _cache.download(globalAyahNumber(surah, ayah + 1));
      } catch (_) {
        // دون اتصال: سيظهر الخطأ عند الوصول إليها إن لم يُستعد الاتصال.
      }
    }());
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_completeSub.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
