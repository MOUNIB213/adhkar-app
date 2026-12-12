/// المصحف v3.0 زجاجي: بحث، استكمال، ختمة، علامات، قارئ
/// بصفحة عاجية/ليلية بإطار ذهبي مزدوج، ومشغّل زجاجي سفلي.
/// نفس المفاتيح والمصادر دون تغيير.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../quran_data.dart';
import '../recitation.dart';
import '../theme.dart';
import '../ui/glass.dart';
import '../ui/premium_mushaf.dart';
import 'recitation_ui.dart';

const String _quranApi = 'https://api.alquran.cloud/v1/surah/';

const String _kBookmarks = 'adhkar:v2:quran:bookmarks';
const String _kKhatmaGoal = 'adhkar:v2:khatma:dailyGoal';
const String _kKhatmaDayStart = 'adhkar:v2:khatma:dayStart';
const String _kRate = recitationRateKey;

abstract final class _Emerald {
  static const primary = PColors.goldDeep;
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
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        // مدخل المصحف الجديد v3.1: غلاف تفاعلي على حامل؛ الضغط
        // عليه يفتح اختيار السورة والموضع، والقارئ مربوط بالنظام
        // الحالي نفسه (showReciterPicker/RecitationService).
        PremiumMushafLanding(
          surahs: [
            for (final meta in surahs)
              MushafSurahItem(
                number: meta.number,
                name: meta.name,
                ayahCount: meta.ayahCount,
                revelation: meta.revelation,
              ),
          ],
          currentReciterName: app.reciter.nameAr,
          currentSurah: bookmark?.surah,
          onChooseReciter: () => showReciterPicker(context),
          onOpenSurah: (surah) => _open(context, surah, null),
          onOpenPosition: (surah, ayah) => _open(context, surah, ayah),
          onContinueReading: bookmark == null
              ? null
              : () => _open(context, bookmark.surah, bookmark.ayah),
          positions: [
            if (bookmark != null)
              MushafPositionItem(
                label: 'أكمل من حيث توقفت',
                subtitle:
                    'سورة ${surahs[bookmark.surah - 1].name} • الآية ${bookmark.ayah}',
                surah: bookmark.surah,
                ayah: bookmark.ayah,
              ),
            for (final mark in bookmarks.take(12))
              MushafPositionItem(
                label: 'علامة: سورة ${surahs[mark.surah - 1].name}',
                subtitle: 'الآية ${mark.ayah}',
                surah: mark.surah,
                ayah: mark.ayah,
              ),
          ],
        ),
        const SizedBox(height: 12),
        _KhatmaCard(
          khatma: khatma,
          onGoal: (goal) =>
              app.prefs.setInt(_kKhatmaGoal, goal).then((_) => setState(() {})),
        ),
        const SizedBox(height: 12),
        RecitationSettingsCard(
          app: app,
          onResumeLast: (surah, ayah) => _open(context, surah, ayah),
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
            fillColor: context.palette.glass,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide(color: context.palette.glassBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: BorderSide(color: context.palette.glassBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(999),
              borderSide: const BorderSide(color: PColors.gold, width: 1.8),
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
        if (_query.trim().isNotEmpty && results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('لا نتائج مطابقة', textAlign: TextAlign.center),
          ),
        if (_query.trim().isNotEmpty)
          for (final surah in results) ...[
            _Card(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: PColors.heroGradient,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(23),
                      topRight: Radius.circular(23),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    border: Border.all(
                      color: PColors.gold.withValues(alpha: 0.75),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${surah.number}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: PColors.goldBright,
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
                      const Icon(Icons.bookmark, color: PColors.gold),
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
      premiumRoute((_) => SurahReaderScreen(surah: surah, gotoAyah: ayah)),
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
  Widget build(BuildContext context) =>
      WashiCard(padding: padding, child: child);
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
  RecitationController get _recitation => RecitationService.instance.controller;
  int? _lastScrolledAyah;
  double _rate = 1;

  /// وضع الصفحات v3.1: تقليب MushafFlipBook حول آيات السورة
  /// الحقيقية نفسها مقسّمة صفحات عرض (لا بيانات صفحات مصحف
  /// منفصلة في التطبيق). وضع القائمة يبقى كما هو.
  bool _paged = false;
  PageController? _pageController;
  int _currentPage = 0;
  int? _programmaticPage;
  List<List<int>>? _chunksCache;
  double _chunksFont = 0;

  static const _rates = [0.75, 1.0, 1.25, 1.5, 2.0];

  SurahMeta get _meta => surahs[widget.surah - 1];

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final app = AppScope.of(context);
    _rate = recitationRateOf(app);
    configureRecitation(app);
    _recitation.addListener(_onRecitationChanged);
    _load();
  }

  @override
  void dispose() {
    // لا نوقف التلاوة ولا نتلف المتحكم: المشغّل عالمي ويستمر
    // في المشغّل المصغّر أثناء التنقل.
    _recitation.removeListener(_onRecitationChanged);
    _scroll.dispose();
    _pageController?.dispose();
    super.dispose();
  }

  /// تمرير تلقائي للآية الجارية، وحفظها موضعًا للاستكمال والختمة.
  void _onRecitationChanged() {
    if (!mounted) return;
    setState(() {});
    if (_recitation.surah != widget.surah || _recitation.isPreview) return;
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
    if (_paged) {
      final fontSize = AppScope.of(context).quranFontSize;
      final page = _pageOfAyah(ayah, fontSize);
      if (page != _currentPage && _pageController?.hasClients == true) {
        _programmaticPage = page;
        _pageController!.animateToPage(
          page,
          duration: MotionPrefs.duration(
            context,
            const Duration(milliseconds: 450),
          ),
          curve: Curves.easeInOutCubic,
        );
      }
      return;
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

  /// تقسيم آيات السورة صفحات عرض بتقدير ارتفاع كل آية من طول
  /// نصها وحجم الخط؛ الصفحة الطويلة تمرّر عموديًا داخلها.
  List<List<int>> _pageChunks(double fontSize) {
    if (_chunksCache != null && _chunksFont == fontSize) {
      return _chunksCache!;
    }
    final pages = <List<int>>[];
    var current = <int>[];
    var used = 0.0;
    const budget = 560.0;
    for (var i = 0; i < _ayahs!.length; i++) {
      final len = _ayahText(i + 1).length;
      final lines = (len / 26).ceil().clamp(1, 60);
      final height = 64 + lines * fontSize * 2;
      if (current.isNotEmpty && used + height > budget) {
        pages.add(current);
        current = <int>[];
        used = 0;
      }
      current.add(i + 1);
      used += height;
    }
    if (current.isNotEmpty) pages.add(current);
    _chunksCache = pages;
    _chunksFont = fontSize;
    return pages;
  }

  int _pageOfAyah(int ayah, double fontSize) {
    final pages = _pageChunks(fontSize);
    for (var i = 0; i < pages.length; i++) {
      if (pages[i].contains(ayah)) return i;
    }
    return 0;
  }

  void _togglePaged(AppController app) {
    setState(() {
      _paged = !_paged;
      if (_paged && _ayahs != null) {
        final bookmark = app.bookmark;
        final startAyah =
            (_recitation.surah == widget.surah ? _recitation.ayah : null) ??
            widget.gotoAyah ??
            ((bookmark != null && bookmark.surah == widget.surah)
                ? bookmark.ayah
                : 1);
        _currentPage = _pageOfAyah(startAyah, app.quranFontSize);
        _pageController?.dispose();
        _pageController = PageController(initialPage: _currentPage);
      }
    });
  }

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
    unawaited(_recitation.setRate(next));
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
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          'سورة ${_meta.name}',
          style: const TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            fontSize: 23,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _paged ? 'وضع القائمة' : 'وضع الصفحات (تقليب)',
            icon: Icon(
              _paged ? Icons.view_agenda_outlined : Icons.menu_book_rounded,
            ),
            onPressed: _ayahs == null ? null : () => _togglePaged(app),
          ),
          IconButton(
            tooltip: 'اختيار القارئ',
            icon: const Icon(Icons.record_voice_over),
            onPressed: () => showReciterPicker(context),
          ),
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
      body: PremiumBackground(
        child: _error != null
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
            : _paged
            ? _pagedBook(
                context,
                app,
                fontSize,
                bookmark,
                bookmarks,
                dark,
                scheme,
              )
            : ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
                children: [
                  // بطاقة عاجية بإطار زخرفي مزدوج خفيف.
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: dark
                          ? PColors.navyDarkest.withValues(alpha: 0.88)
                          : PColors.ivory,
                      borderRadius: BorderRadius.circular(Radii.xl),
                      border: Border.all(
                        color: PColors.gold.withValues(alpha: 0.75),
                        width: 1.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: dark ? .3 : .06,
                          ),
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
                          color: PColors.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'سورة ${_meta.name}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontWeight: FontWeight.w700,
                              fontSize: 30,
                              color: dark ? PColors.goldBright : PColors.navy,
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
                            Text(
                              'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontWeight: FontWeight.w700,
                                fontSize: 26,
                                color: dark ? PColors.goldBright : PColors.navy,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Text(
                            app.reciter.hasAyahAudio
                                ? 'المس أي آية لحفظ موضعك، واضغط ▶ لتلاوتها بصوت '
                                      '${app.reciter.nameAr} من عندها مع تمييز الآية '
                                      'الجارية (تُحفظ الآيات المنزَّلة للعمل دون اتصال)'
                                : 'المس أي آية لحفظ موضعك، واضغط ▶ لتشغيل السورة '
                                      'كاملة بصوت ${app.reciter.nameAr} (هذا القارئ '
                                      'بملف سورة كاملة، فلا تمييز لآية بعينها)',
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
                                (m) =>
                                    m.surah == widget.surah && m.ayah == i + 1,
                              ),
                              scheme: scheme,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: _ayahs == null
          ? null
          : FullPlayerBar(
              surah: widget.surah,
              startAyah: (bookmark != null && bookmark.surah == widget.surah)
                  ? bookmark.ayah
                  : (widget.gotoAyah ?? 1),
              rate: _rate,
              onCycleRate: () => _cycleRate(app),
            ),
    );
  }

  Widget _pagedBook(
    BuildContext context,
    AppController app,
    double fontSize,
    QuranBookmark? bookmark,
    List<QuranBookmark> bookmarks,
    bool dark,
    ColorScheme scheme,
  ) {
    final chunks = _pageChunks(fontSize);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: MushafFlipBook(
        controller: _pageController,
        initialPage: _currentPage,
        onPageChanged: (page) {
          final programmatic = _programmaticPage == page;
          _programmaticPage = null;
          setState(() => _currentPage = page);
          // تقليب المستخدم يحفظ موضعه (أول آية في الصفحة)؛
          // المزامنة البرمجية مع التلاوة لا تدهس الآية الدقيقة.
          if (!programmatic && page < chunks.length) {
            final first = chunks[page].first;
            final mark = app.bookmark;
            if (mark == null ||
                mark.surah != widget.surah ||
                mark.ayah != first) {
              unawaited(
                app.saveBookmark(
                  QuranBookmark(surah: widget.surah, ayah: first),
                ),
              );
            }
          }
        },
        pages: [
          for (var p = 0; p < chunks.length; p++)
            Container(
              margin: const EdgeInsets.only(bottom: 34),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: dark
                    ? PColors.navyDarkest.withValues(alpha: 0.92)
                    : PColors.ivory,
                borderRadius: BorderRadius.circular(Radii.xl),
                border: Border.all(
                  color: PColors.gold.withValues(alpha: 0.75),
                  width: 1.6,
                ),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: PColors.gold.withValues(alpha: 0.4),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Column(
                    children: [
                      Text(
                        'سورة ${_meta.name}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.w700,
                          fontSize: p == 0 ? 30 : 22,
                          color: dark ? PColors.goldBright : PColors.navy,
                        ),
                      ),
                      Text(
                        'الآيات ${chunks[p].first} – ${chunks[p].last} من ${_meta.ayahCount}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (p == 0 && widget.surah != 1 && widget.surah != 9) ...[
                        const SizedBox(height: 10),
                        Text(
                          'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
                            color: dark ? PColors.goldBright : PColors.navy,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      for (final ayahNumber in chunks[p])
                        _ayahTile(
                          context,
                          app: app,
                          ayahNumber: ayahNumber,
                          fontSize: fontSize,
                          isPosition:
                              bookmark != null &&
                              bookmark.surah == widget.surah &&
                              bookmark.ayah == ayahNumber,
                          isMarked: bookmarks.any(
                            (m) =>
                                m.surah == widget.surah && m.ayah == ayahNumber,
                          ),
                          scheme: scheme,
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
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
    // سورة كاملة جارية في هذه السورة: أزرار آياتها تبدّل الإيقاف.
    final fullSurahHere =
        _recitation.isFullSurahMode &&
        !_recitation.isPreview &&
        _recitation.surah == widget.surah &&
        _recitation.isActive;
    _keys.putIfAbsent(ayahNumber, GlobalKey.new);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: isReciting ? Border.all(color: PColors.gold, width: 1.9) : null,
        color: isReciting
            ? PColors.gold.withValues(alpha: 0.16)
            : Colors.transparent,
        boxShadow: isReciting
            ? [
                BoxShadow(
                  color: PColors.gold.withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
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
                      color: PColors.gold.withValues(alpha: 0.16),
                      border: Border.all(
                        color: PColors.gold.withValues(alpha: 0.65),
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '﴿$ayahNumber﴾',
                      style: TextStyle(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? PColors.goldBright
                            : PColors.navy,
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
                        (isReciting || fullSurahHere) &&
                            _recitation.status == RecitationStatus.playing
                        ? 'إيقاف مؤقت'
                        : _recitation.isFullSurahMode
                        ? 'تشغيل السورة كاملة'
                        : 'تلاوة من هذه الآية',
                    visualDensity: VisualDensity.compact,
                    icon:
                        (isReciting || fullSurahHere) &&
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
                            (isReciting || fullSurahHere) &&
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
