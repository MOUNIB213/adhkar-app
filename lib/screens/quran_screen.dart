/// المصحف (v2.0.0 — هوية زمردية): بحث بالسورة وبنص الآيات المحفوظة
/// محليًا، بطاقة استكمال، ختمة بهدف يومي وتقدّم، علامات مرجعية
/// متعددة، قارئ ببطاقة عاجية وإطار زخرفي، وشريط مشغّل سفلي
/// (سابق/تشغيل/التالي/سرعة) لتلاوة العفاسي آيةً آية مع التخزين.
/// مفاتيح prefs القائمة كما هي؛ الجديدة بصيغة 'adhkar:v2:...'.
library;

import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../quran_data.dart';
import '../recitation.dart';
import '../theme.dart' show FluentIcon;

const String _quranApi = 'https://api.alquran.cloud/v1/surah/';

const String _kBookmarks = 'adhkar:v2:quran:bookmarks';
const String _kKhatmaGoal = 'adhkar:v2:khatma:dailyGoal';
const String _kKhatmaDayStart = 'adhkar:v2:khatma:dayStart';
const String _kRate = 'adhkar:v2:recitationRate';

abstract final class _Emerald {
  static const primary = Color(0xFF0E9F6E);
  static const bright = Color(0xFF10B981);
  static const deep = Color(0xFF065F46);
  static const ivory = Color(0xFFFAF9F4);
  static const night = Color(0xFF0B1F1A);
  static const gradient = LinearGradient(
    begin: AlignmentDirectional.topStart,
    end: AlignmentDirectional.bottomEnd,
    colors: [bright, deep],
  );
}

String _surahCacheKey(int surah) => 'adhkar:quran:surah:$surah';

List<QuranBookmark> _readBookmarks(AppController app) {
  final raw = app.prefs.getStringList(_kBookmarks) ?? const <String>[];
  final marks = <QuranBookmark>[];
  for (final entry in raw) {
    final parts = entry.split(':');
    if (parts.length != 2) continue;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null) continue;
    if (surah < 1 || surah > 114 || ayah < 1) continue;
    if (ayah > surahs[surah - 1].ayahCount) continue;
    marks.add(QuranBookmark(surah: surah, ayah: ayah));
  }
  marks.sort(
    (a, b) => a.surah != b.surah
        ? a.surah.compareTo(b.surah)
        : a.ayah.compareTo(b.ayah),
  );
  return marks;
}

Future<void> _toggleBookmark(AppController app, int surah, int ayah) async {
  final marks = _readBookmarks(app);
  final exists = marks.any((m) => m.surah == surah && m.ayah == ayah);
  final next = exists
      ? marks.where((m) => !(m.surah == surah && m.ayah == ayah)).toList()
      : [...marks, QuranBookmark(surah: surah, ayah: ayah)];
  await app.prefs.setStringList(_kBookmarks, [
    for (final m in next) '${m.surah}:${m.ayah}',
  ]);
}

/// تقدّم الختمة: الموضع الحالي (العلامة الرئيسية) هو رأس القراءة،
/// وبداية اليوم تُحفظ عند أول قراءة فيه كي يُحسب إنجاز اليوم.
class _Khatma {
  const _Khatma({
    required this.goal,
    required this.todayRead,
    required this.position,
  });
  final int goal;
  final int todayRead;

  /// الرقم العام للآية الحالية 1..6236، أو 0 إن لم يبدأ بعد.
  final int position;

  double get todayProgress => goal == 0 ? 0 : (todayRead / goal).clamp(0, 1);
  double get overallProgress => position / totalAyahs;
}

_Khatma _readKhatma(AppController app) {
  final goal = (app.prefs.getInt(_kKhatmaGoal) ?? 20).clamp(1, 6236);
  final bookmark = app.bookmark;
  final position = bookmark == null
      ? 0
      : globalAyahNumber(bookmark.surah, bookmark.ayah);
  final now = DateTime.now();
  final todayKey = '${now.year}-${now.month}-${now.day}';
  final stored = app.prefs.getString(_kKhatmaDayStart);
  var dayStart = position;
  if (stored != null && stored.startsWith('$todayKey:')) {
    dayStart = int.tryParse(stored.split(':').last) ?? position;
  } else {
    // يوم جديد: نقطة البداية هي الموضع الحالي، وتُثبَّت عند أول حفظ.
    unawaited(app.prefs.setString(_kKhatmaDayStart, '$todayKey:$position'));
  }
  return _Khatma(
    goal: goal,
    todayRead: (position - dayStart).clamp(0, 6236),
    position: position,
  );
}

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String _query = '';
  String _searchedQuery = '';
  List<({int surah, int ayah, String text})> _ayahHits = const [];

  /// بحث نصي في الآيات المحفوظة على الجهاز فقط (دون إنترنت).
  void _searchAyahs(AppController app) {
    if (_query == _searchedQuery) return;
    _searchedQuery = _query;
    final q = normalizeArabic(_query);
    if (q.length < 3) {
      _ayahHits = const [];
      return;
    }
    final hits = <({int surah, int ayah, String text})>[];
    for (final meta in surahs) {
      final cached = app.prefs.getString(_surahCacheKey(meta.number));
      if (cached == null) continue;
      try {
        final ayahs = (jsonDecode(cached) as List).cast<String>();
        for (var i = 0; i < ayahs.length && hits.length < 40; i++) {
          if (normalizeArabic(ayahs[i]).contains(q)) {
            hits.add((surah: meta.number, ayah: i + 1, text: ayahs[i]));
          }
        }
      } catch (_) {
        // كاش تالف: تجاهله.
      }
      if (hits.length >= 40) break;
    }
    _ayahHits = hits;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    _searchAyahs(app);
    final results = searchSurahs(_query);
    final bookmark = app.bookmark;
    final bookmarks = _readBookmarks(app);
    final khatma = _readKhatma(app);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/book.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('المصحف', style: Theme.of(context).textTheme.titleLarge),
                  Text(
                    '114 سورة بالنص العثماني وتلاوة العفاسي',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (bookmark != null) ...[
          Container(
            decoration: BoxDecoration(
              gradient: _Emerald.gradient,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: _Emerald.deep.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                leading: const FluentIcon(
                  'assets/icons/sparkles.png',
                  size: 42,
                ),
                title: const Text(
                  'أكمل من حيث توقفت',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                subtitle: Text(
                  'سورة ${surahs[bookmark.surah - 1].name} • الآية ${bookmark.ayah}',
                  style: TextStyle(color: Colors.white.withValues(alpha: .9)),
                ),
                trailing: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: Colors.white,
                ),
                onTap: () => _open(context, bookmark.surah, bookmark.ayah),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _KhatmaCard(
          khatma: khatma,
          onGoal: (goal) =>
              app.prefs.setInt(_kKhatmaGoal, goal).then((_) => setState(() {})),
        ),
        if (bookmarks.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'علاماتي المرجعية',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mark in bookmarks)
                InputChip(
                  avatar: const Icon(
                    Icons.bookmark,
                    size: 18,
                    color: _Emerald.primary,
                  ),
                  label: Text('${surahs[mark.surah - 1].name} ${mark.ayah}'),
                  onPressed: () => _open(context, mark.surah, mark.ayah),
                  onDeleted: () => _toggleBookmark(
                    app,
                    mark.surah,
                    mark.ayah,
                  ).then((_) => setState(() {})),
                ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            hintText: 'ابحث باسم السورة أو رقمها أو نص آية محفوظة…',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: scheme.surfaceContainer,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: _Emerald.primary, width: 1.6),
            ),
          ),
        ),
        if (_ayahHits.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            'آيات مطابقة في السور المحفوظة على جهازك',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final hit in _ayahHits) ...[
            _Card(
              padding: EdgeInsets.zero,
              child: ListTile(
                title: Text(
                  hit.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 18,
                    height: 1.7,
                  ),
                ),
                subtitle: Text(
                  'سورة ${surahs[hit.surah - 1].name} • الآية ${hit.ayah}',
                ),
                trailing: const Icon(Icons.arrow_back_ios_new, size: 16),
                onTap: () => _open(context, hit.surah, hit.ayah),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 12),
        if (results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('لا نتائج مطابقة', textAlign: TextAlign.center),
          ),
        for (final surah in results) ...[
          _Card(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _Emerald.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _Emerald.primary.withValues(alpha: 0.45),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${surah.number}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _Emerald.deep,
                  ),
                ),
              ),
              title: Text(
                'سورة ${surah.name}',
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                ),
              ),
              subtitle: Text('${surah.revelation} • ${surah.ayahCount} آية'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (bookmark != null && bookmark.surah == surah.number)
                    const Icon(Icons.bookmark, color: _Emerald.primary),
                  const Icon(Icons.arrow_back_ios_new, size: 18),
                ],
              ),
              onTap: () => _open(context, surah.number, null),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  void _open(BuildContext context, int surah, int? ayah) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SurahReaderScreen(surah: surah, gotoAyah: ayah),
      ),
    );
  }
}

/// بطاقة الختمة: هدف يومي بالآيات، إنجاز اليوم، وتقدّم الختمة الكلي.
class _KhatmaCard extends StatelessWidget {
  const _KhatmaCard({required this.khatma, required this.onGoal});
  final _Khatma khatma;
  final ValueChanged<int> onGoal;

  static const _goals = [5, 10, 20, 50, 100];

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _Emerald.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.menu_book, color: _Emerald.primary),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ختمتي',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      khatma.position == 0
                          ? 'المس أي آية أثناء القراءة ليبدأ تتبّع ختمتك'
                          : 'وصلت إلى الآية ${khatma.position} من $totalAyahs '
                                '(${(khatma.overallProgress * 100).toStringAsFixed(1)}٪ من المصحف)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${khatma.todayRead}/${khatma.goal}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _Emerald.primary,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: khatma.todayProgress,
              minHeight: 9,
              color: _Emerald.primary,
              backgroundColor: _Emerald.primary.withValues(alpha: 0.15),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            khatma.todayRead >= khatma.goal
                ? 'أنجزت هدف اليوم، بارك الله فيك'
                : 'هدف اليوم: ${khatma.goal} آية — أنجزت ${khatma.todayRead} منها',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'الهدف اليومي:',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final goal in _goals) ...[
                        ChoiceChip(
                          label: Text('$goal'),
                          selected: khatma.goal == goal,
                          selectedColor: _Emerald.primary,
                          labelStyle: TextStyle(
                            color: khatma.goal == goal ? Colors.white : null,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) => onGoal(goal),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? scheme.surfaceContainer : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.25 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// مشغّل آية يدعم سرعة التشغيل (audioplayers) ويُمرَّر لمتحكم التلاوة
/// القائم دون تعديل recitation.dart.
class _RatePlayer implements AyahPlayer {
  _RatePlayer(this.rate);

  final AudioPlayer _player = AudioPlayer();
  double rate;

  Future<void> setRate(double value) async {
    rate = value;
    try {
      await _player.setPlaybackRate(value);
    } catch (_) {
      // بعض المنصات ترفض قبل بدء التشغيل؛ تُطبَّق السرعة عند التشغيل.
    }
  }

  @override
  Future<void> playFile(String path) async {
    await _player.play(DeviceFileSource(path), mode: PlayerMode.mediaPlayer);
    try {
      await _player.setPlaybackRate(rate);
    } catch (_) {}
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
  Future<void> dispose() => _player.dispose();
}

class SurahReaderScreen extends StatefulWidget {
  const SurahReaderScreen({super.key, required this.surah, this.gotoAyah});
  final int surah;
  final int? gotoAyah;

  @override
  State<SurahReaderScreen> createState() => _SurahReaderScreenState();
}

class _SurahReaderScreenState extends State<SurahReaderScreen> {
  List<String>? _ayahs;
  String? _error;
  final _scroll = ScrollController();
  final Map<int, GlobalKey> _keys = {};
  late final _RatePlayer _player;
  late final RecitationController _recitation;
  int? _lastScrolledAyah;
  double _rate = 1;

  static const _rates = [0.75, 1.0, 1.25, 1.5, 2.0];

  SurahMeta get _meta => surahs[widget.surah - 1];

  @override
  void initState() {
    super.initState();
    _rate = AppScope.of(context).prefs.getDouble(_kRate) ?? 1;
    if (!_rates.contains(_rate)) _rate = 1;
    _player = _RatePlayer(_rate);
    _recitation = RecitationController(player: _player);
    _recitation.addListener(_onRecitationChanged);
    _load();
  }

  @override
  void dispose() {
    _recitation.removeListener(_onRecitationChanged);
    _recitation.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// تمرير تلقائي للآية الجارية، وحفظها موضعًا للاستكمال والختمة.
  void _onRecitationChanged() {
    if (!mounted) return;
    setState(() {});
    final ayah = _recitation.ayah;
    if (ayah == null || ayah == _lastScrolledAyah) return;
    if (_recitation.status != RecitationStatus.playing &&
        _recitation.status != RecitationStatus.loading) {
      return;
    }
    _lastScrolledAyah = ayah;
    final app = AppScope.of(context);
    final bookmark = app.bookmark;
    if (bookmark == null ||
        bookmark.surah != widget.surah ||
        bookmark.ayah != ayah) {
      unawaited(
        app.saveBookmark(QuranBookmark(surah: widget.surah, ayah: ayah)),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[ayah]?.currentContext;
      if (ctx != null && mounted) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.2,
          duration: const Duration(milliseconds: 350),
        );
      }
    });
  }

  String get _cacheKey => _surahCacheKey(widget.surah);

  Future<void> _load() async {
    final app = AppScope.of(context);
    final cached = app.prefs.getString(_cacheKey);
    if (cached != null) {
      try {
        final list = (jsonDecode(cached) as List).cast<String>();
        if (list.length == _meta.ayahCount) {
          setState(() => _ayahs = list);
          _maybeScrollToAyah();
          return;
        }
      } catch (_) {}
    }
    try {
      final res = await http
          .get(Uri.parse('$_quranApi${widget.surah}/quran-uthmani'))
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) {
        throw Exception('http-${res.statusCode}');
      }
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final ayahs = (json['data'] as Map)['ayahs'] as List;
      final sorted = [...ayahs]
        ..sort(
          (a, b) =>
              (a['numberInSurah'] as num).compareTo(b['numberInSurah'] as num),
        );
      final texts = [for (final a in sorted) a['text'] as String];
      if (texts.length != _meta.ayahCount) throw Exception('bad-shape');
      await app.prefs.setString(_cacheKey, jsonEncode(texts));
      if (mounted) {
        setState(() => _ayahs = texts);
        _maybeScrollToAyah();
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'تعذّر تحميل السورة. أول فتح يحتاج اتصالًا بالإنترنت، '
              'ثم تُحفظ محليًا وتعمل دون اتصال.',
        );
      }
    }
  }

  void _maybeScrollToAyah() {
    final target = widget.gotoAyah;
    if (target == null || target <= 1) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _keys[target]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.15);
      }
    });
  }

  /// AlQuran Cloud يسبق الآية الأولى بالبسملة (عدا الفاتحة والتوبة)؛
  /// نعرضها عنوانًا ونحذفها من النص، كالـMini App.
  String _stripBismillah(String text) {
    if (widget.surah == 1 || widget.surah == 9) return text;
    final words = text.trim().split(RegExp(r'\s+'));
    if (words.length > 4 &&
        words.take(4).map(normalizeArabic).join(' ') ==
            'بسم الله الرحمن الرحيم') {
      return words.skip(4).join(' ');
    }
    return text;
  }

  String _ayahText(int ayahNumber) =>
      ayahNumber == 1 ? _stripBismillah(_ayahs![0]) : _ayahs![ayahNumber - 1];

  Future<void> _copyAyah(int ayahNumber) async {
    await Clipboard.setData(
      ClipboardData(
        text: '﴿${_ayahText(ayahNumber)}﴾\n[سورة ${_meta.name}: $ayahNumber]',
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('نُسخت الآية — الصقها أينما تريد مشاركتها'),
        ),
      );
    }
  }

  void _cycleRate(AppController app) {
    final next = _rates[(_rates.indexOf(_rate) + 1) % _rates.length];
    setState(() => _rate = next);
    unawaited(_player.setRate(next));
    unawaited(app.prefs.setDouble(_kRate, next));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final fontSize = app.quranFontSize;
    final bookmark = app.bookmark;
    final bookmarks = _readBookmarks(app);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${_meta.name}'),
        actions: [
          IconButton(
            tooltip: 'تلاوة من بداية السورة',
            icon: const Icon(Icons.play_circle_outline),
            onPressed: _ayahs == null
                ? null
                : () => _recitation.playFrom(widget.surah, 1),
          ),
          IconButton(
            tooltip: 'تصغير الخط',
            icon: const Icon(Icons.text_decrease),
            onPressed: () => app.setQuranFontSize(fontSize - 2),
          ),
          IconButton(
            tooltip: 'تكبير الخط',
            icon: const Icon(Icons.text_increase),
            onPressed: () => app.setQuranFontSize(fontSize + 2),
          ),
        ],
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const FluentIcon('assets/icons/book.png', size: 72),
                    const SizedBox(height: 14),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _Emerald.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      onPressed: () {
                        setState(() => _error = null);
                        _load();
                      },
                      child: const Text('حاول مجددًا'),
                    ),
                  ],
                ),
              ),
            )
          : _ayahs == null
          ? const Center(
              child: CircularProgressIndicator(color: _Emerald.primary),
            )
          : ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
              children: [
                // بطاقة عاجية بإطار زخرفي مزدوج خفيف.
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: dark ? _Emerald.night : _Emerald.ivory,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: _Emerald.primary.withValues(alpha: 0.55),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? .3 : .06),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _Emerald.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'سورة ${_meta.name}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontWeight: FontWeight.w700,
                            fontSize: 30,
                            color: _Emerald.deep,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_meta.revelation} • ${_meta.ayahCount} آية • '
                          'ترتيبها ${widget.surah} في المصحف',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (widget.surah != 1 && widget.surah != 9) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontWeight: FontWeight.w700,
                              fontSize: 26,
                              color: _Emerald.deep,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          'المس أي آية لحفظ موضعك، واضغط ▶ لتلاوتها بصوت '
                          'العفاسي من عندها (تُحفظ الآيات المنزَّلة للعمل '
                          'دون اتصال)',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < _ayahs!.length; i++)
                          _ayahTile(
                            context,
                            app: app,
                            ayahNumber: i + 1,
                            fontSize: fontSize,
                            isPosition:
                                bookmark != null &&
                                bookmark.surah == widget.surah &&
                                bookmark.ayah == i + 1,
                            isMarked: bookmarks.any(
                              (m) => m.surah == widget.surah && m.ayah == i + 1,
                            ),
                            scheme: scheme,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      bottomNavigationBar: _ayahs == null
          ? null
          : _PlayerBar(
              controller: _recitation,
              surah: widget.surah,
              surahName: _meta.name,
              ayahCount: _meta.ayahCount,
              startAyah: (bookmark != null && bookmark.surah == widget.surah)
                  ? bookmark.ayah
                  : (widget.gotoAyah ?? 1),
              rate: _rate,
              onCycleRate: () => _cycleRate(app),
            ),
    );
  }

  Widget _ayahTile(
    BuildContext context, {
    required AppController app,
    required int ayahNumber,
    required double fontSize,
    required bool isPosition,
    required bool isMarked,
    required ColorScheme scheme,
  }) {
    final isReciting = _recitation.isCurrent(widget.surah, ayahNumber);
    _keys.putIfAbsent(ayahNumber, GlobalKey.new);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: isReciting
            ? Border.all(color: _Emerald.primary, width: 1.8)
            : null,
        color: isReciting
            ? _Emerald.primary.withValues(alpha: 0.10)
            : Colors.transparent,
      ),
      child: InkWell(
        key: _keys[ayahNumber],
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          app.saveBookmark(
            QuranBookmark(surah: widget.surah, ayah: ayahNumber),
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حُفظ موضعك: سورة ${_meta.name}، الآية $ayahNumber',
              ),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _Emerald.primary.withValues(alpha: 0.12),
                      border: Border.all(
                        color: _Emerald.primary.withValues(alpha: 0.5),
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '﴿$ayahNumber﴾',
                      style: const TextStyle(
                        color: _Emerald.deep,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isPosition) ...[
                    const SizedBox(width: 8),
                    const FluentIcon('assets/icons/check.png', size: 22),
                    const Text('موضعك المحفوظ'),
                  ],
                  const Spacer(),
                  IconButton(
                    tooltip: isMarked
                        ? 'إزالة العلامة المرجعية'
                        : 'علامة مرجعية',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isMarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isMarked
                          ? _Emerald.primary
                          : scheme.onSurfaceVariant,
                    ),
                    onPressed: () => _toggleBookmark(
                      app,
                      widget.surah,
                      ayahNumber,
                    ).then((_) => setState(() {})),
                  ),
                  IconButton(
                    tooltip: 'نسخ / مشاركة الآية',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.copy, color: scheme.onSurfaceVariant),
                    onPressed: () => _copyAyah(ayahNumber),
                  ),
                  IconButton(
                    tooltip:
                        isReciting &&
                            _recitation.status == RecitationStatus.playing
                        ? 'إيقاف مؤقت'
                        : 'تلاوة من هذه الآية',
                    visualDensity: VisualDensity.compact,
                    icon:
                        isReciting &&
                            _recitation.status == RecitationStatus.loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: _Emerald.primary,
                            ),
                          )
                        : Icon(
                            isReciting &&
                                    _recitation.status ==
                                        RecitationStatus.playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_outline,
                            color: _Emerald.primary,
                          ),
                    onPressed: () =>
                        _recitation.toggleAyah(widget.surah, ayahNumber),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _ayahText(ayahNumber),
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: fontSize,
                  height: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط المشغّل السفلي: سابق/تشغيل-إيقاف/التالي/سرعة/إيقاف كامل،
/// ورسالة الخطأ العربية مع إعادة المحاولة عند غياب الاتصال.
class _PlayerBar extends StatelessWidget {
  const _PlayerBar({
    required this.controller,
    required this.surah,
    required this.surahName,
    required this.ayahCount,
    required this.startAyah,
    required this.rate,
    required this.onCycleRate,
  });
  final RecitationController controller;
  final int surah;
  final String surahName;
  final int ayahCount;

  /// آية البدء عند التشغيل من السكون (الموضع المحفوظ أو المطلوبة).
  final int startAyah;
  final double rate;
  final VoidCallback onCycleRate;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    final ayah = controller.ayah;
    final current = ayah ?? startAyah;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          border: Border(
            top: BorderSide(color: _Emerald.primary.withValues(alpha: 0.35)),
          ),
        ),
        child: Row(
          children: [
            const FluentIcon('assets/icons/book.png', size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status == RecitationStatus.error
                        ? 'تعذّرت التلاوة'
                        : 'تلاوة العفاسي — سورة $surahName، الآية $current',
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    switch (status) {
                      RecitationStatus.loading => 'جارٍ تحميل الآية…',
                      RecitationStatus.playing => 'تُتلى الآن وتتقدّم تلقائيًا',
                      RecitationStatus.paused => 'متوقفة مؤقتًا',
                      RecitationStatus.error => controller.error ?? '',
                      RecitationStatus.idle => 'اضغط تشغيل للاستماع',
                    },
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'الآية السابقة',
              icon: const Icon(Icons.skip_next),
              onPressed: current > 1
                  ? () => controller.playFrom(surah, current - 1)
                  : null,
            ),
            if (status == RecitationStatus.loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: _Emerald.primary,
                  ),
                ),
              )
            else if (status == RecitationStatus.error)
              IconButton(
                tooltip: 'إعادة المحاولة',
                icon: const Icon(Icons.refresh),
                onPressed: () => controller.playFrom(surah, current),
              )
            else
              IconButton(
                tooltip: status == RecitationStatus.playing
                    ? 'إيقاف مؤقت'
                    : 'تشغيل',
                icon: Icon(
                  status == RecitationStatus.playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  size: 38,
                  color: _Emerald.primary,
                ),
                onPressed: switch (status) {
                  RecitationStatus.playing => controller.pause,
                  RecitationStatus.paused => controller.resume,
                  _ => () => controller.playFrom(surah, current),
                },
              ),
            IconButton(
              tooltip: 'الآية التالية',
              icon: const Icon(Icons.skip_previous),
              onPressed: current < ayahCount
                  ? () => controller.playFrom(surah, current + 1)
                  : null,
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: _Emerald.deep),
              onPressed: onCycleRate,
              child: Text(
                '${rate == rate.roundToDouble() ? rate.toInt() : rate}×',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (controller.isActive)
              IconButton(
                tooltip: 'إيقاف التلاوة',
                icon: const Icon(Icons.stop_circle_outlined),
                onPressed: controller.stop,
              ),
          ],
        ),
      ),
    );
  }
}
