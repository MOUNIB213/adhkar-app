/// تلاوة المصحف آيةً آية مع اختيار القارئ (v2.1.0).
///
/// - المصدر: AlQuran Cloud CDN ‏`https://cdn.islamic.network/quran/
///   audio/{bitrate}/{edition}/{globalAyahNumber}.mp3` — ترقيم
///   الآيات العام 1..6236 يُحسب من أعداد آيات السور في [surahs].
/// - كل قارئ في [reciters] تُحقق منه فعليًا بطلبات HEAD على آيات
///   1 و262 و6236 عند معدّل البت المذكور (2026-12-12)؛ من فشل
///   مصدره لم يُدرج. لاحظ أن معدّل البت يختلف باختلاف الطبعة.
/// - كل آية تُنزَّل أول مرة إلى مجلد مستندات التطبيق
///   (`recitation/<edition>/<global>.mp3`؛ العفاسي يبقى في
///   `recitation/alafasy/` كما قبل كي لا يضيع كاش المستخدم) ثم
///   تُشغَّل من الملف المحلي. أثناء تشغيل آية يُنزَّل ما بعدها.
/// - دون اتصال وآية غير منزَّلة: رسالة عربية واضحة، لا انهيار.
/// - [RecitationController] آلة حالات قابلة للاختبار بمشغّل وكاش
///   وهميين عبر [AyahPlayer] و[AyahAudioCache] (واجهتان قائمتان
///   لم تتغيرا؛ القدرات الجديدة في واجهات موسّعة اختيارية).
/// - [RecitationService] مثيل عالمي واحد: مشغّل واحد فقط في
///   التطبيق كله، يخدم القارئ والمشغّل المصغّر واختيار القارئ.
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

// ---------------------------------------------------------------------------
// القرّاء المتحقق من مصادرهم
// ---------------------------------------------------------------------------

/// قارئ واحد: طبعة AlQuran Cloud ومعدّل بتّها المتحقق منه.
class Reciter {
  const Reciter({
    required this.edition,
    required this.nameAr,
    required this.bitrate,
    this.styleAr = 'مرتل',
  });

  /// معرّف الطبعة على CDN، مثل `ar.alafasy`.
  final String edition;
  final String nameAr;

  /// معدّل البت (kbps) الذي نجح عنده مصدر هذا القارئ فعليًا.
  final int bitrate;
  final String styleAr;

  /// مجلد كاش هذا القارئ. العفاسي يحتفظ بمجلده القديم `alafasy`.
  String get cacheDir =>
      edition == 'ar.alafasy' ? 'alafasy' : edition.replaceFirst('ar.', '');

  String ayahUrl(int globalAyah) =>
      'https://cdn.islamic.network/quran/audio/$bitrate/$edition/$globalAyah.mp3';

  @override
  bool operator ==(Object other) =>
      other is Reciter && other.edition == edition;

  @override
  int get hashCode => edition.hashCode;
}

/// القرّاء المتاحون — كلهم نجح مصدرهم بطلبات HEAD (آيات 1/262/6236)
/// على CDN الحالي بتاريخ 2026-12-12. المستبعدون لفشل المصدر عند كل
/// المعدلات المجرّبة: ar.abdullahawad وar.ahmedneana (403)،
/// وar.abdulrahmanalsudais (معرّف خاطئ؛ الصحيح ar.abdurrahmaansudais
/// وهو مدرج).
const List<Reciter> reciters = [
  Reciter(edition: 'ar.alafasy', nameAr: 'مشاري راشد العفاسي', bitrate: 128),
  Reciter(
    edition: 'ar.abdulbasitmurattal',
    nameAr: 'عبد الباسط عبد الصمد',
    bitrate: 64,
  ),
  Reciter(
    edition: 'ar.abdulsamad',
    nameAr: 'عبد الباسط عبد الصمد (تلاوة أخرى)',
    bitrate: 64,
  ),
  Reciter(edition: 'ar.husary', nameAr: 'محمود خليل الحصري', bitrate: 128),
  Reciter(
    edition: 'ar.husarymujawwad',
    nameAr: 'محمود خليل الحصري',
    bitrate: 128,
    styleAr: 'مجود',
  ),
  Reciter(edition: 'ar.minshawi', nameAr: 'محمد صديق المنشاوي', bitrate: 128),
  Reciter(
    edition: 'ar.minshawimujawwad',
    nameAr: 'محمد صديق المنشاوي',
    bitrate: 64,
    styleAr: 'مجود',
  ),
  Reciter(edition: 'ar.ahmedajamy', nameAr: 'أحمد بن علي العجمي', bitrate: 128),
  Reciter(edition: 'ar.mahermuaiqly', nameAr: 'ماهر المعيقلي', bitrate: 128),
  Reciter(edition: 'ar.saoodshuraym', nameAr: 'سعود الشريم', bitrate: 64),
  Reciter(
    edition: 'ar.abdurrahmaansudais',
    nameAr: 'عبد الرحمن السديس',
    bitrate: 64,
  ),
  Reciter(edition: 'ar.ibrahimakhbar', nameAr: 'إبراهيم الأخضر', bitrate: 32),
  Reciter(
    edition: 'ar.hudhaify',
    nameAr: 'علي بن عبد الرحمن الحذيفي',
    bitrate: 128,
  ),
  Reciter(edition: 'ar.muhammadayyoub', nameAr: 'محمد أيوب', bitrate: 128),
  Reciter(edition: 'ar.shaatree', nameAr: 'أبو بكر الشاطري', bitrate: 128),
  Reciter(edition: 'ar.muhammadjibreel', nameAr: 'محمد جبريل', bitrate: 128),
  Reciter(edition: 'ar.hanirifai', nameAr: 'هاني الرفاعي', bitrate: 64),
  Reciter(edition: 'ar.aymanswoaid', nameAr: 'أيمن سويد', bitrate: 64),
  Reciter(edition: 'ar.abdullahbasfar', nameAr: 'عبد الله بصفر', bitrate: 64),
  Reciter(edition: 'ar.parhizgar', nameAr: 'شهريار برهيزكار', bitrate: 48),
];

/// القارئ الافتراضي (كما كان قبل v2.1).
const Reciter defaultReciter = Reciter(
  edition: 'ar.alafasy',
  nameAr: 'مشاري راشد العفاسي',
  bitrate: 128,
);

/// بحث بالمعرّف مع رجوع آمن للعفاسي عند قيمة مجهولة/تالفة.
Reciter reciterByEdition(String? edition) {
  for (final r in reciters) {
    if (r.edition == edition) return r;
  }
  return defaultReciter;
}

/// رابط MP3 الآية برقمها العام بصوت العفاسي (128kbps) — كما قبل.
String alafasyAyahUrl(int globalAyah) => defaultReciter.ayahUrl(globalAyah);

/// رابط آية برقمها العام بصوت [reciter].
String reciterAyahUrl(Reciter reciter, int globalAyah) =>
    reciter.ayahUrl(globalAyah);

const String recitationOfflineMessage =
    'تعذّر تحميل التلاوة: لا اتصال بالإنترنت على الأرجح. '
    'الآيات التي سمعتها من قبل محفوظة على جهازك وتعمل دون اتصال.';

// ---------------------------------------------------------------------------
// المشغّل والكاش
// ---------------------------------------------------------------------------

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

/// قدرات موسّعة اختيارية: موضع/مدة/سحب/سرعة.
abstract interface class SeekableAyahPlayer extends AyahPlayer {
  Stream<Duration> get onPosition;
  Stream<Duration> get onDuration;
  Future<void> seek(Duration position);
  Future<void> setRate(double rate);
}

/// تنفيذ حقيقي بـaudioplayers (لا إعداد أندرويد إضافي مطلوب:
/// التشغيل داخل التطبيق فقط، بلا خدمة خلفية/إشعار وسائط).
class AudioplayersAyahPlayer implements SeekableAyahPlayer {
  AudioplayersAyahPlayer([AudioPlayer? player])
    : _player = player ?? AudioPlayer();

  final AudioPlayer _player;
  double _rate = 1;

  @override
  Future<void> playFile(String path) async {
    await _player.play(DeviceFileSource(path), mode: PlayerMode.mediaPlayer);
    if (_rate != 1) {
      try {
        await _player.setPlaybackRate(_rate);
      } catch (_) {}
    }
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Stream<Duration> get onPosition => _player.onPositionChanged;

  @override
  Stream<Duration> get onDuration => _player.onDurationChanged;

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setRate(double rate) async {
    _rate = rate;
    try {
      await _player.setPlaybackRate(rate);
    } catch (_) {
      // قبل بدء التشغيل قد ترفض المنصة؛ تُطبَّق السرعة عند التشغيل.
    }
  }

  @override
  Future<void> dispose() => _player.dispose();
}

/// كاش ملفات التلاوة على القرص (واجهة قائمة — العفاسي ضمنيًا).
abstract interface class AyahAudioCache {
  /// مسار الملف المحلي إن كان منزَّلًا، وإلا null.
  Future<String?> cachedPath(int globalAyah);

  /// تنزيل الآية وحفظها، وإرجاع مسارها. يرمي عند الفشل (دون اتصال…).
  Future<String> download(int globalAyah);
}

/// كاش واعٍ بالقارئ + إدارة حجم/مسح.
abstract interface class ReciterAudioCache extends AyahAudioCache {
  Future<String?> cachedPathFor(Reciter reciter, int globalAyah);
  Future<String> downloadFor(Reciter reciter, int globalAyah);

  /// الحجم الكلي لكاش التلاوة بالبايت (كل القرّاء).
  Future<int> cacheSizeBytes();

  /// عدد الآيات المنزَّلة لقارئ.
  Future<int> cachedCountFor(Reciter reciter);

  /// مسح كاش التلاوة كله (لا يمسّ أي بيانات أخرى).
  Future<void> clearCache();
}

/// كاش حقيقي: مستندات التطبيق + تنزيل http إلى ملف مؤقت ثم إعادة
/// تسمية، كي لا يبقى ملف ناقص يُشغَّل لاحقًا كأنه كامل.
class FileAyahAudioCache implements ReciterAudioCache {
  FileAyahAudioCache({
    http.Client? httpClient,
    Future<Directory> Function()? documentsDir,
  }) : _http = httpClient ?? http.Client(),
       _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  final http.Client _http;
  final Future<Directory> Function() _documentsDir;

  Future<Directory> _rootDir() async {
    final docs = await _documentsDir();
    return Directory('${docs.path}/recitation');
  }

  Future<File> _fileFor(Reciter reciter, int globalAyah) async {
    final root = await _rootDir();
    final dir = Directory('${root.path}/${reciter.cacheDir}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$globalAyah.mp3');
  }

  @override
  Future<String?> cachedPathFor(Reciter reciter, int globalAyah) async {
    final file = await _fileFor(reciter, globalAyah);
    if (await file.exists() && await file.length() > 0) return file.path;
    return null;
  }

  @override
  Future<String> downloadFor(Reciter reciter, int globalAyah) async {
    final existing = await cachedPathFor(reciter, globalAyah);
    if (existing != null) return existing;
    final file = await _fileFor(reciter, globalAyah);
    final res = await _http
        .get(Uri.parse(reciter.ayahUrl(globalAyah)))
        .timeout(const Duration(seconds: 60));
    if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
      throw HttpException('recitation-http-${res.statusCode}');
    }
    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(res.bodyBytes, flush: true);
    await tmp.rename(file.path);
    return file.path;
  }

  @override
  Future<String?> cachedPath(int globalAyah) =>
      cachedPathFor(defaultReciter, globalAyah);

  @override
  Future<String> download(int globalAyah) =>
      downloadFor(defaultReciter, globalAyah);

  @override
  Future<int> cacheSizeBytes() async {
    final root = await _rootDir();
    if (!await root.exists()) return 0;
    var total = 0;
    await for (final entity in root.list(recursive: true)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {}
      }
    }
    return total;
  }

  @override
  Future<int> cachedCountFor(Reciter reciter) async {
    final root = await _rootDir();
    final dir = Directory('${root.path}/${reciter.cacheDir}');
    if (!await dir.exists()) return 0;
    var count = 0;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.mp3')) count++;
    }
    return count;
  }

  @override
  Future<void> clearCache() async {
    final root = await _rootDir();
    if (await root.exists()) await root.delete(recursive: true);
  }
}

// ---------------------------------------------------------------------------
// آلة حالات التلاوة
// ---------------------------------------------------------------------------

enum RecitationStatus { idle, loading, playing, paused, error }

/// وضع التكرار: بلا / الآية نفسها / السورة كاملة.
enum RecitationRepeat { off, ayah, surah }

RecitationRepeat recitationRepeatFromName(String? name) =>
    RecitationRepeat.values.where((e) => e.name == name).firstOrNull ??
    RecitationRepeat.off;

/// آلة حالات التلاوة: تشغيل من آية، إيقاف مؤقت/استئناف، تقدّم
/// تلقائي آيةً آية، ومع إعدادات v2.1: قارئ مختار، تشغيل تلقائي
/// للسورة التالية، تكرار آية/سورة، معاينة قارئ، موضع/مدة/سحب.
class RecitationController extends ChangeNotifier {
  RecitationController({
    AyahPlayer? player,
    AyahAudioCache? cache,
    this._reciter = defaultReciter,
    this.autoNextSurah = false,
    this.repeat = RecitationRepeat.off,
    this.onPositionSaved,
  }) : _player = player ?? AudioplayersAyahPlayer(),
       _cache = cache ?? FileAyahAudioCache() {
    _completeSub = _player.onComplete.listen((_) => _onAyahComplete());
    final seekable = _player;
    if (seekable is SeekableAyahPlayer) {
      _positionSub = seekable.onPosition.listen((d) {
        position.value = d;
      });
      _durationSub = seekable.onDuration.listen((d) {
        duration.value = d;
      });
    }
  }

  final AyahPlayer _player;
  final AyahAudioCache _cache;
  late final StreamSubscription<void> _completeSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;

  /// موضع التشغيل داخل الآية الحالية (يُحدَّث دون إعادة بناء القوائم).
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);

  /// مدة الآية الحالية.
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);

  /// يُستدعى عند بدء آية جديدة (لحفظ آخر موضع تلاوة).
  void Function(int surah, int ayah)? onPositionSaved;

  bool autoNextSurah;
  RecitationRepeat repeat;

  Reciter _reciter;
  RecitationStatus _status = RecitationStatus.idle;
  int? _surah;
  int? _ayah;
  String? _error;
  bool _preview = false;

  /// عدّاد جيل: أي طلب جديد يُبطل نتائج الطلبات الأقدم غير المنتهية
  /// (تنزيل بطيء لآية تجاوزها المستخدم لا يسرق التشغيل).
  int _generation = 0;
  bool _disposed = false;

  Reciter get reciter => _reciter;
  RecitationStatus get status => _status;
  int? get surah => _surah;
  int? get ayah => _ayah;
  String? get error => _error;
  bool get isActive => _status != RecitationStatus.idle;

  /// هل الجاري معاينة قارئ (الفاتحة 1) لا تلاوة متصلة؟
  bool get isPreview => _preview;

  bool isCurrent(int surah, int ayah) =>
      !_preview && _surah == surah && _ayah == ayah;

  void _set(RecitationStatus status, {String? error}) {
    _status = status;
    _error = error;
    if (!_disposed) notifyListeners();
  }

  Future<String> _pathFor(int globalAyah) async {
    final cache = _cache;
    if (cache is ReciterAudioCache) {
      return await cache.cachedPathFor(_reciter, globalAyah) ??
          await cache.downloadFor(_reciter, globalAyah);
    }
    // كاش وهمي/قديم لا يعرف القرّاء: المسار القائم كما هو.
    return await cache.cachedPath(globalAyah) ??
        await cache.download(globalAyah);
  }

  /// تغيير القارئ: إن كانت تلاوة جارية أُعيد تشغيل الآية الحالية
  /// بصوت القارئ الجديد (مشغّل واحد دائمًا).
  Future<void> setReciter(Reciter reciter) async {
    if (reciter == _reciter) return;
    _reciter = reciter;
    notifyListeners();
    final surah = _surah;
    final ayah = _ayah;
    if (surah != null &&
        ayah != null &&
        (_status == RecitationStatus.playing ||
            _status == RecitationStatus.paused ||
            _status == RecitationStatus.loading)) {
      if (_preview) {
        await playPreview();
      } else {
        await playFrom(surah, ayah);
      }
    }
  }

  /// تشغيل الآية [ayah] من السورة [surah] والمتابعة تلقائيًا بعدها
  /// حتى نهاية السورة («تشغيل من هنا»).
  Future<void> playFrom(int surah, int ayah) async {
    _preview = false;
    await _play(surah, ayah);
  }

  /// معاينة صوت القارئ الحالي: أول آية من الفاتحة بالمشغّل نفسه،
  /// وتتوقف عند نهايتها دون متابعة.
  Future<void> playPreview() async {
    _preview = true;
    await _play(1, 1);
  }

  Future<void> _play(int surah, int ayah) async {
    final gen = ++_generation;
    _surah = surah;
    _ayah = ayah;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    _set(RecitationStatus.loading);
    try {
      final global = globalAyahNumber(surah, ayah);
      final path = await _pathFor(global);
      if (gen != _generation || _disposed) return;
      await _player.playFile(path);
      if (gen != _generation || _disposed) return;
      _set(RecitationStatus.playing);
      if (!_preview) {
        onPositionSaved?.call(surah, ayah);
        _prefetchNext(surah, ayah);
      }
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

  /// الآية التالية (تعبر لسورة تالية عند نهاية السورة إن وُجدت).
  Future<void> next() async {
    final surah = _surah;
    final ayah = _ayah;
    if (surah == null || ayah == null || _preview) return;
    if (ayah < surahs[surah - 1].ayahCount) {
      await playFrom(surah, ayah + 1);
    } else if (surah < surahs.length) {
      await playFrom(surah + 1, 1);
    }
  }

  /// الآية السابقة (تعبر لآخر آية من السورة السابقة عند البداية).
  Future<void> previous() async {
    final surah = _surah;
    final ayah = _ayah;
    if (surah == null || ayah == null || _preview) return;
    if (ayah > 1) {
      await playFrom(surah, ayah - 1);
    } else if (surah > 1) {
      await playFrom(surah - 1, surahs[surah - 2].ayahCount);
    }
  }

  /// سحب شريط التقدم داخل الآية الحالية إن دعم المشغّل ذلك.
  Future<void> seek(Duration target) async {
    final player = _player;
    if (player is! SeekableAyahPlayer) return;
    if (_status != RecitationStatus.playing &&
        _status != RecitationStatus.paused) {
      return;
    }
    final max = duration.value;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (max > Duration.zero && target > max ? max : target);
    await player.seek(clamped);
    position.value = clamped;
  }

  Future<void> setRate(double rate) async {
    final player = _player;
    if (player is SeekableAyahPlayer) await player.setRate(rate);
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

  /// إيقاف كامل وإخفاء شريط التلاوة/المشغّل المصغّر.
  Future<void> stop() async {
    _generation++;
    try {
      await _player.stop();
    } catch (_) {}
    _surah = null;
    _ayah = null;
    _preview = false;
    position.value = Duration.zero;
    duration.value = Duration.zero;
    _set(RecitationStatus.idle);
  }

  void _onAyahComplete() {
    if (_disposed || _status != RecitationStatus.playing) return;
    final surah = _surah;
    final ayah = _ayah;
    if (surah == null || ayah == null) return;
    if (_preview) {
      unawaited(stop());
      return;
    }
    if (repeat == RecitationRepeat.ayah) {
      unawaited(playFrom(surah, ayah));
      return;
    }
    if (ayah >= surahs[surah - 1].ayahCount) {
      // نهاية السورة: تكرار السورة، أو التالية تلقائيًا، أو توقف نظيف.
      if (repeat == RecitationRepeat.surah) {
        unawaited(playFrom(surah, 1));
      } else if (autoNextSurah && surah < surahs.length) {
        unawaited(playFrom(surah + 1, 1));
      } else {
        unawaited(stop());
      }
      return;
    }
    unawaited(playFrom(surah, ayah + 1));
  }

  /// تنزيل الآية التالية في الخلفية أثناء التشغيل (أفضل جهد).
  void _prefetchNext(int surah, int ayah) {
    final int nextGlobal;
    if (ayah < surahs[surah - 1].ayahCount) {
      nextGlobal = globalAyahNumber(surah, ayah + 1);
    } else if (autoNextSurah && surah < surahs.length) {
      nextGlobal = globalAyahNumber(surah + 1, 1);
    } else {
      return;
    }
    unawaited(() async {
      try {
        await _pathFor(nextGlobal);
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
    unawaited(_positionSub?.cancel());
    unawaited(_durationSub?.cancel());
    unawaited(_player.dispose());
    position.dispose();
    duration.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// الخدمة العالمية: مشغّل واحد للتطبيق كله
// ---------------------------------------------------------------------------

/// مثيل التلاوة العالمي (v2.1): يبقى حيًّا أثناء التنقل بين
/// الشاشات فيعمل المشغّل المصغّر، ولا يوجد مشغّلان معًا أبدًا.
/// يُهيَّأ من الهيكل الرئيسي بإعدادات المستخدم المحفوظة.
class RecitationService extends ChangeNotifier {
  RecitationService._();

  static final RecitationService instance = RecitationService._();

  RecitationController? _controller;
  FileAyahAudioCache? _cache;

  RecitationController get controller =>
      _controller ??= RecitationController(cache: cache);

  FileAyahAudioCache get cache => _cache ??= FileAyahAudioCache();

  bool get isActive => _controller?.isActive ?? false;

  /// تطبيق إعدادات محفوظة (قارئ/سورة تالية/تكرار/سرعة) على المتحكم.
  void configure({
    required Reciter reciter,
    required bool autoNextSurah,
    required RecitationRepeat repeat,
    required double rate,
    void Function(int surah, int ayah)? onPositionSaved,
  }) {
    final c = controller;
    c.autoNextSurah = autoNextSurah;
    c.repeat = repeat;
    c.onPositionSaved = onPositionSaved;
    unawaited(c.setRate(rate));
    if (c.reciter != reciter) {
      unawaited(c.setReciter(reciter));
    }
  }
}
