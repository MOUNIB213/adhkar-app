/// المصحف: 114 سورة، نص عثماني عبر AlQuran Cloud API المجاني عند أول
/// فتح ثم تخزين محلي، بحث بالاسم/الرقم، حجم خط، «أكمل من حيث توقفت»،
/// وتلاوة آيةً آية بصوت العفاسي مع تخزين محلي (v1.3.0، recitation.dart).
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../app_state.dart';
import '../quran_data.dart';
import '../recitation.dart';
import '../theme.dart';

const String _quranApi = 'https://api.alquran.cloud/v1/surah/';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final results = searchSurahs(_query);
    final bookmark = app.bookmark;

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
                    '114 سورة بالنص العثماني',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const HankoSeal(size: 38),
          ],
        ),
        const SizedBox(height: 14),
        if (bookmark != null) ...[
          WashiCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: const FluentIcon('assets/icons/sparkles.png', size: 38),
              title: const Text('أكمل من حيث توقفت'),
              subtitle: Text(
                'سورة ${surahs[bookmark.surah - 1].name} • الآية ${bookmark.ayah}',
              ),
              trailing: const Icon(Icons.arrow_back_ios_new, size: 18),
              onTap: () => _open(context, bookmark.surah, bookmark.ayah),
            ),
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'ابحث باسم السورة أو رقمها…',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        const SizedBox(height: 12),
        if (results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('لا نتائج مطابقة', textAlign: TextAlign.center),
          ),
        for (final surah in results) ...[
          WashiCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: JColors.gold, width: 1.6),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${surah.number}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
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
              trailing: const Icon(Icons.arrow_back_ios_new, size: 18),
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
  final RecitationController _recitation = RecitationController();
  int? _lastScrolledAyah;

  SurahMeta get _meta => surahs[widget.surah - 1];

  @override
  void initState() {
    super.initState();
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

  /// تمرير تلقائي للآية الجارية عند تقدّم التلاوة.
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

  String get _cacheKey => 'adhkar:quran:surah:${widget.surah}';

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
      final key = _keys[target];
      final ctx = key?.currentContext;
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

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final fontSize = app.quranFontSize;
    final bookmark = app.bookmark;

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
      body: SeigaihaBackground(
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
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                children: [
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
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'المس أي آية لحفظ موضعك، واضغط ▶ لتلاوتها بصوت العفاسي '
                    'من عندها (تُحفظ الآيات المنزَّلة للعمل دون اتصال)',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _ayahs!.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final ayahNumber = i + 1;
                        final isBookmarked =
                            bookmark != null &&
                            bookmark.surah == widget.surah &&
                            bookmark.ayah == ayahNumber;
                        final isReciting = _recitation.isCurrent(
                          widget.surah,
                          ayahNumber,
                        );
                        _keys.putIfAbsent(ayahNumber, GlobalKey.new);
                        return Container(
                          decoration: isReciting
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: JColors.gold,
                                    width: 2,
                                  ),
                                  color: JColors.gold.withValues(alpha: 0.08),
                                )
                              : null,
                          child: WashiCard(
                            padding: EdgeInsets.zero,
                            child: InkWell(
                              key: _keys[ayahNumber],
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                app.saveBookmark(
                                  QuranBookmark(
                                    surah: widget.surah,
                                    ayah: ayahNumber,
                                  ),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'حُفظ موضعك: سورة ${_meta.name}، '
                                      'الآية $ayahNumber',
                                    ),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(16),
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
                                            border: Border.all(
                                              color: JColors.gold,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                          child: Text('﴿$ayahNumber﴾'),
                                        ),
                                        if (isBookmarked) ...[
                                          const SizedBox(width: 8),
                                          const FluentIcon(
                                            'assets/icons/check.png',
                                            size: 22,
                                          ),
                                          const Text('موضعك المحفوظ'),
                                        ],
                                        const Spacer(),
                                        IconButton(
                                          tooltip:
                                              isReciting &&
                                                  _recitation.status ==
                                                      RecitationStatus.playing
                                              ? 'إيقاف مؤقت'
                                              : 'تلاوة من هذه الآية',
                                          visualDensity: VisualDensity.compact,
                                          icon:
                                              isReciting &&
                                                  _recitation.status ==
                                                      RecitationStatus.loading
                                              ? const SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2.2,
                                                      ),
                                                )
                                              : Icon(
                                                  isReciting &&
                                                          _recitation.status ==
                                                              RecitationStatus
                                                                  .playing
                                                      ? Icons
                                                            .pause_circle_filled
                                                      : Icons
                                                            .play_circle_outline,
                                                  color: JColors.gold,
                                                ),
                                          onPressed: () =>
                                              _recitation.toggleAyah(
                                                widget.surah,
                                                ayahNumber,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      i == 0
                                          ? _stripBismillah(_ayahs![i])
                                          : _ayahs![i],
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
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
      bottomNavigationBar: _recitation.isActive
          ? _RecitationBar(controller: _recitation, surahName: _meta.name)
          : null,
    );
  }
}

/// شريط التلاوة السفلي: الآية الجارية + تشغيل/إيقاف مؤقت + إيقاف،
/// ورسالة الخطأ العربية مع إعادة المحاولة عند غياب الاتصال.
class _RecitationBar extends StatelessWidget {
  const _RecitationBar({required this.controller, required this.surahName});
  final RecitationController controller;
  final String surahName;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    final ayah = controller.ayah;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).brightness == Brightness.dark
                  ? JColors.nightLine
                  : JColors.paperLine,
            ),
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
                        : 'تلاوة العفاسي — سورة $surahName'
                              '${ayah != null ? '، الآية $ayah' : ''}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(switch (status) {
                    RecitationStatus.loading => 'جارٍ تحميل الآية…',
                    RecitationStatus.playing => 'تُتلى الآن وتتقدّم تلقائيًا',
                    RecitationStatus.paused => 'متوقفة مؤقتًا',
                    RecitationStatus.error => controller.error ?? '',
                    RecitationStatus.idle => '',
                  }, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            if (status == RecitationStatus.loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              )
            else if (status == RecitationStatus.error)
              IconButton(
                tooltip: 'إعادة المحاولة',
                icon: const Icon(Icons.refresh),
                onPressed: ayah == null
                    ? null
                    : () => controller.playFrom(controller.surah!, ayah),
              )
            else
              IconButton(
                tooltip: status == RecitationStatus.playing
                    ? 'إيقاف مؤقت'
                    : 'استئناف',
                icon: Icon(
                  status == RecitationStatus.playing
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  size: 34,
                ),
                onPressed: status == RecitationStatus.playing
                    ? controller.pause
                    : controller.resume,
              ),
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
