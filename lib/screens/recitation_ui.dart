/// واجهة التلاوة v4.0.0 نظيفة: اختيار القارئ (بحث/معاينة/مؤشر محدد)،
/// إعدادات التلاوة والكاش، شريط المشغّل الكامل داخل القارئ،
/// والمشغّل المصغّر أثناء التنقل. كلها على المشغّل العالمي
/// الواحد [RecitationService] — لا مشغّلان معًا أبدًا.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../downloads.dart';
import '../quran_data.dart';
import '../recitation.dart';
import '../theme.dart';
import '../ui/glass.dart';

/// مفتاح سرعة التلاوة القائم منذ v2 (لا يتغير).
const String recitationRateKey = 'adhkar:v2:recitationRate';
const List<double> recitationRates = [0.75, 1.0, 1.25, 1.5, 2.0];

double recitationRateOf(AppController app) {
  final rate = app.prefs.getDouble(recitationRateKey) ?? 1;
  return recitationRates.contains(rate) ? rate : 1;
}

String _lastConfigured = '';

/// مزامنة إعدادات المستخدم المحفوظة إلى متحكم التلاوة العالمي.
/// آمنة للاستدعاء المتكرر (لا تعمل إلا عند تغيّر فعلي).
void configureRecitation(AppController app) {
  final signature =
      '${app.reciter.edition}|${app.autoNextSurah}|${app.repeatMode.name}|'
      '${recitationRateOf(app)}';
  if (signature == _lastConfigured) return;
  _lastConfigured = signature;
  RecitationService.instance.configure(
    reciter: app.reciter,
    autoNextSurah: app.autoNextSurah,
    repeat: app.repeatMode,
    rate: recitationRateOf(app),
    onPositionSaved: (surah, ayah) =>
        unawaited(app.saveLastRecitation(surah, ayah)),
  );
}

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// فتح نافذة اختيار القارئ.
Future<void> showReciterPicker(BuildContext context) {
  final app = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        AppScope(controller: app, child: const ReciterPickerSheet()),
  );
}

/// نافذة اختيار القارئ: بحث، مؤشر المحدد، معاينة بالمشغّل نفسه،
/// وحفظ محلي يبقى بعد إعادة التشغيل.
class ReciterPickerSheet extends StatefulWidget {
  const ReciterPickerSheet({super.key});

  @override
  State<ReciterPickerSheet> createState() => _ReciterPickerSheetState();
}

class _ReciterPickerSheetState extends State<ReciterPickerSheet> {
  String _query = '';

  AppController? _app;

  RecitationController get _controller => RecitationService.instance.controller;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
  }

  @override
  void dispose() {
    _controller.removeListener(_onChanged);
    // إغلاق النافذة بأي طريقة أثناء معاينة: إيقافها وإعادة القارئ
    // المحفوظ، كي لا يبقى المشغّل على صوت لم يُختر.
    if (_controller.isPreview) {
      final saved = _app?.reciter;
      unawaited(() async {
        await _controller.stop();
        if (saved != null) await _controller.setReciter(saved);
      }());
    }
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _preview(AppController app, Reciter reciter) async {
    if (_controller.isPreview &&
        _controller.reciter == reciter &&
        _controller.status == RecitationStatus.playing) {
      await _controller.pause();
      return;
    }
    if (_controller.isPreview &&
        _controller.reciter == reciter &&
        _controller.status == RecitationStatus.paused) {
      await _controller.resume();
      return;
    }
    await _controller.setReciter(reciter);
    await _controller.playPreview();
  }

  Future<void> _select(AppController app, Reciter reciter) async {
    await app.setReciter(reciter);
    configureRecitation(app);
    if (_controller.isPreview) {
      // اختيار أثناء المعاينة: أوقف المعاينة وابقَ على القارئ المختار.
      await _controller.stop();
      await _controller.setReciter(reciter);
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// بحث في كتالوج mp3quran الرسمي وإضافة قارئ جديد (v5.2.0).
  Future<void> _downloadReciter(AppController app) async {
    final controller = TextEditingController();
    final catalog = await showDialog<CatalogReciter>(
      context: context,
      builder: (dialogContext) {
        var busy = false;
        var results = <CatalogReciter>[];
        String? error;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('تحميل قارئ من الإنترنت'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: 'اسم القارئ…',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onSubmitted: (_) async {
                      setDialogState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        results = await searchCatalogReciters(
                          controller.text.trim(),
                        );
                      } catch (_) {
                        error = 'تعذّر البحث: تحقق من الإنترنت';
                      }
                      setDialogState(() => busy = false);
                    },
                  ),
                  if (busy) const LinearProgressIndicator(),
                  if (error != null) Text(error!),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final item in results)
                          ListTile(
                            title: Text(item.nameAr),
                            trailing: const Icon(Icons.download_rounded),
                            onTap: () => Navigator.of(dialogContext).pop(item),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('إلغاء'),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (catalog == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final reciter = await fetchCatalogReciter(catalog);
      await saveDownloadedReciters(app.prefs, [
        ...downloadedReciters.where((r) => r.edition != reciter.edition),
        reciter,
      ]);
      await app.setReciter(reciter);
      configureRecitation(app);
      if (!mounted) return;
      setState(() {});
      messenger.showSnackBar(
        SnackBar(content: Text('أُضيف ${reciter.nameAr} واختير قارئًا')),
      );
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('تعذّر إضافة القارئ: تحقق من الإنترنت وحاول مجددًا'),
        ),
      );
    }
  }

  Future<void> _close(AppController app) async {
    if (_controller.isPreview) {
      await _controller.stop();
      await _controller.setReciter(app.reciter);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final selected = app.reciter;
    final q = normalizeArabic(_query.trim());
    final results = q.isEmpty
        ? allReciters
        : allReciters
              .where(
                (r) =>
                    normalizeArabic(r.nameAr).contains(q) ||
                    r.edition.contains(_query.trim().toLowerCase()) ||
                    r.id.contains(_query.trim().toLowerCase()),
              )
              .toList();
    final height = MediaQuery.sizeOf(context).height * 0.82;

    return SizedBox(
      height: height,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const FluentIcon('assets/icons/book.png', size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'اختيار القارئ',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          Text(
                            '${allReciters.length} قارئًا بمصادر متحقق منها • '
                            'آية بآية مع التمييز أو سورة كاملة • '
                            'المعاينة تستعمل مشغّل التلاوة نفسه',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'إغلاق',
                      icon: const Icon(Icons.close),
                      onPressed: () => _close(app),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'ابحث باسم القارئ…',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: context.palette.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: context.palette.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: context.palette.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: PColors.gold,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => _downloadReciter(app),
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('تحميل قارئ آخر من الإنترنت'),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const Center(child: Text('لا قارئ مطابق لبحثك'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final reciter = results[i];
                      final isSelected = reciter == selected;
                      final previewing =
                          _controller.isPreview &&
                          _controller.reciter == reciter;
                      final previewPlaying =
                          previewing &&
                          _controller.status == RecitationStatus.playing;
                      final previewLoading =
                          previewing &&
                          _controller.status == RecitationStatus.loading;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: WashiCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          borderColor: isSelected ? PColors.gold : null,
                          onTap: () => _select(app, reciter),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? PColors.goldDeep
                                      : PColors.goldDeep.withValues(
                                          alpha: 0.12,
                                        ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  isSelected
                                      ? Icons.check
                                      : Icons.record_voice_over,
                                  color: isSelected
                                      ? PColors.ivory
                                      : context.palette.accentText,
                                  size: 23,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      reciter.nameAr,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    Text(
                                      reciter.hasAyahAudio
                                          ? '${reciter.styleAr} • آية بآية مع التمييز • '
                                                '${reciter.bitrate}kbps'
                                                '${isSelected ? ' • القارئ الحالي' : ''}'
                                          : '${reciter.styleAr} • سورة كاملة'
                                                '${isSelected ? ' • القارئ الحالي' : ''}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: previewPlaying
                                    ? 'إيقاف المعاينة'
                                    : 'معاينة صوت القارئ',
                                icon: previewLoading
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                        ),
                                      )
                                    : Icon(
                                        previewPlaying
                                            ? Icons.pause_circle_filled
                                            : Icons.play_circle_outline,
                                        size: 32,
                                        color: context.palette.accentText,
                                      ),
                                onPressed: () => _preview(app, reciter),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة إعدادات التلاوة: قارئ افتراضي، سورة تالية تلقائيًا،
/// تكرار، آخر موضع، وإدارة كاش التلاوة.
class RecitationSettingsCard extends StatefulWidget {
  const RecitationSettingsCard({
    super.key,
    required this.app,
    this.onResumeLast,
  });

  final AppController app;

  /// فتح المصحف عند آخر موضع تلاوة (سورة، آية).
  final void Function(int surah, int ayah)? onResumeLast;

  @override
  State<RecitationSettingsCard> createState() => _RecitationSettingsCardState();
}

class _RecitationSettingsCardState extends State<RecitationSettingsCard> {
  int? _cacheBytes;
  int? _cachedCount;

  @override
  void initState() {
    super.initState();
    unawaited(_loadCacheInfo());
  }

  Future<void> _loadCacheInfo() async {
    final cache = RecitationService.instance.cache;
    final bytes = await cache.cacheSizeBytes();
    final count = await cache.cachedCountFor(widget.app.reciter);
    if (mounted) {
      setState(() {
        _cacheBytes = bytes;
        _cachedCount = count;
      });
    }
  }

  String get _cacheSizeText {
    final bytes = _cacheBytes;
    if (bytes == null) return 'جارٍ حساب حجم الكاش…';
    if (bytes == 0) return 'لا تلاوة منزَّلة بعد (السورة الكاملة تُبثّ مباشرة)';
    final mb = bytes / (1024 * 1024);
    final size = mb >= 1
        ? '${mb.toStringAsFixed(1)} ميغابايت'
        : '${(bytes / 1024).round()} كيلوبايت';
    final count = _cachedCount ?? 0;
    return count > 0
        ? '$size • $count آية بصوت ${widget.app.reciter.nameAr}'
        : '$size من ملفات التلاوة المنزَّلة';
  }

  Future<void> _clearCache() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('مسح كاش التلاوة؟'),
        content: const Text(
          'ستُحذف الآيات المنزَّلة لكل القرّاء من الجهاز، وستُنزَّل '
          'مجددًا عند الاستماع. لا تتأثر علاماتك أو إعداداتك.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('مسح الكاش'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await RecitationService.instance.controller.stop();
    await RecitationService.instance.cache.clearCache();
    await _loadCacheInfo();
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('مُسح كاش التلاوة')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final last = app.lastRecitation;
    return WashiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FluentIcon('assets/icons/book.png', size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'التلاوة والقارئ',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'القارئ الحالي: ${app.reciter.nameAr}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () async {
                await showReciterPicker(context);
                await _loadCacheInfo();
              },
              icon: const Icon(Icons.record_voice_over),
              label: const Text('تغيير القارئ'),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تشغيل السورة التالية تلقائيًا'),
            subtitle: const Text('عند انتهاء السورة يبدأ ما بعدها'),
            value: app.autoNextSurah,
            onChanged: (v) async {
              await app.setAutoNextSurah(v);
              configureRecitation(app);
            },
          ),
          const SizedBox(height: 4),
          Text('التكرار', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<RecitationRepeat>(
              segments: const [
                ButtonSegment(value: RecitationRepeat.off, label: Text('بلا')),
                ButtonSegment(
                  value: RecitationRepeat.ayah,
                  label: Text('الآية'),
                ),
                ButtonSegment(
                  value: RecitationRepeat.surah,
                  label: Text('السورة'),
                ),
              ],
              selected: {app.repeatMode},
              onSelectionChanged: (s) async {
                await app.setRepeatMode(s.first);
                configureRecitation(app);
              },
            ),
          ),
          const Divider(height: 26),
          Row(
            children: [
              Icon(Icons.history, color: context.palette.accentText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'آخر موضع تلاوة',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      last == null
                          ? 'لم تستمع بعد'
                          : 'سورة ${surahs[last.surah - 1].name} • '
                                'الآية ${last.ayah} بصوت ${app.reciter.nameAr}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (last != null && widget.onResumeLast != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => widget.onResumeLast!(last.surah, last.ayah),
                  child: const Text('استئناف'),
                ),
            ],
          ),
          const Divider(height: 26),
          Row(
            children: [
              Icon(Icons.storage_outlined, color: context.palette.accentText),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'كاش التلاوة',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      _cacheSizeText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: (_cacheBytes ?? 0) == 0 ? null : _clearCache,
                child: const Text('مسح'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// أزرار تحكم مشتركة (سابق/تشغيل/التالي) باتجاه RTL صحيح.
class _TransportButtons extends StatelessWidget {
  const _TransportButtons({
    required this.controller,
    required this.onPlay,
    this.compact = false,
  });

  final RecitationController controller;

  /// تشغيل من السكون/الخطأ (يحدده السياق: آية البدء).
  final VoidCallback onPlay;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    final accent = context.palette.accentText;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: controller.isFullSurahMode
              ? 'السورة السابقة'
              : 'الآية السابقة',
          icon: const Icon(Icons.skip_next),
          onPressed: controller.isActive && !controller.isPreview
              ? controller.previous
              : null,
        ),
        if (status == RecitationStatus.loading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          )
        else if (status == RecitationStatus.error)
          IconButton(
            tooltip: 'إعادة المحاولة',
            icon: const Icon(Icons.refresh),
            onPressed: onPlay,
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
              size: compact ? 38 : 46,
              color: accent,
            ),
            onPressed: switch (status) {
              RecitationStatus.playing => controller.pause,
              RecitationStatus.paused => controller.resume,
              _ => onPlay,
            },
          ),
        IconButton(
          tooltip: controller.isFullSurahMode
              ? 'السورة التالية'
              : 'الآية التالية',
          icon: const Icon(Icons.skip_previous),
          onPressed: controller.isActive && !controller.isPreview
              ? controller.next
              : null,
        ),
      ],
    );
  }
}

/// شريط المشغّل الكامل أسفل قارئ السورة: تقدم قابل للسحب،
/// وقت/مدة، سورة وقارئ، سرعة، تغيير قارئ، إيقاف.
class FullPlayerBar extends StatelessWidget {
  const FullPlayerBar({
    super.key,
    required this.surah,
    required this.startAyah,
    required this.rate,
    required this.onCycleRate,
  });

  final int surah;
  final int startAyah;
  final double rate;
  final VoidCallback onCycleRate;

  @override
  Widget build(BuildContext context) {
    final controller = RecitationService.instance.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final status = controller.status;
        final currentSurah = controller.surah ?? surah;
        final currentAyah = controller.ayah ?? startAyah;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              decoration: BoxDecoration(
                color: context.palette.card,
                borderRadius: BorderRadius.circular(Radii.lg),
                border: Border.all(color: context.palette.line),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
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
                                  : controller.isFullSurahMode
                                  ? 'سورة ${surahs[currentSurah - 1].name} • كاملة'
                                  : 'سورة ${surahs[currentSurah - 1].name} • '
                                        'الآية $currentAyah',
                              style: Theme.of(context).textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              switch (status) {
                                RecitationStatus.loading =>
                                  controller.isFullSurahMode
                                      ? 'جارٍ تحميل السورة كاملة…'
                                      : 'جارٍ تحميل الآية…',
                                RecitationStatus.playing =>
                                  'بصوت ${controller.reciter.nameAr}',
                                RecitationStatus.paused =>
                                  'متوقفة مؤقتًا • ${controller.reciter.nameAr}',
                                RecitationStatus.error =>
                                  controller.error ?? '',
                                RecitationStatus.idle =>
                                  'بصوت ${controller.reciter.nameAr} — اضغط تشغيل',
                              },
                              style: Theme.of(context).textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'تغيير القارئ',
                        icon: const Icon(Icons.record_voice_over),
                        onPressed: () => showReciterPicker(context),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        onPressed: onCycleRate,
                        child: Text(
                          '${rate == rate.roundToDouble() ? rate.toInt() : rate}×',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  // تقدم الآية الحالية القابل للسحب + الوقت/المدة.
                  ValueListenableBuilder<Duration>(
                    valueListenable: controller.duration,
                    builder: (context, duration, _) =>
                        ValueListenableBuilder<Duration>(
                          valueListenable: controller.position,
                          builder: (context, position, _) {
                            final maxMs = duration.inMilliseconds;
                            final value = maxMs == 0
                                ? 0.0
                                : (position.inMilliseconds / maxMs).clamp(0, 1);
                            return Row(
                              children: [
                                Text(
                                  formatDuration(position),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                Expanded(
                                  child: Slider(
                                    value: value.toDouble(),
                                    onChanged: maxMs == 0
                                        ? null
                                        : (v) => controller.seek(
                                            Duration(
                                              milliseconds: (v * maxMs).round(),
                                            ),
                                          ),
                                  ),
                                ),
                                Text(
                                  formatDuration(duration),
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                              ],
                            );
                          },
                        ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _TransportButtons(
                        controller: controller,
                        onPlay: () => controller.playFrom(surah, currentAyah),
                      ),
                      if (controller.isActive)
                        IconButton(
                          tooltip: 'إيقاف التلاوة',
                          icon: const Icon(Icons.stop_circle_outlined),
                          onPressed: controller.stop,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// المشغّل المصغّر أثناء التنقل بين تبويبات التطبيق.
/// يختفي عند السكون، والنقر عليه يفتح سورة التلاوة الجارية.
class MiniPlayerBar extends StatelessWidget {
  const MiniPlayerBar({super.key, required this.onOpen});

  /// فتح قارئ السورة الجارية (سورة، آية).
  final void Function(int surah, int ayah) onOpen;

  @override
  Widget build(BuildContext context) {
    final controller = RecitationService.instance.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (!controller.isActive || controller.surah == null) {
          return const SizedBox.shrink();
        }
        final surah = controller.surah!;
        final ayah = controller.ayah ?? 1;
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Material(
            color: context.palette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: context.palette.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: controller.isPreview ? null : () => onOpen(surah, ayah),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    children: [
                      // الأيقونة الزخرفية تختفي في العرض الضيق كي
                      // تبقى أزرار التحكم 48 ولا يُقصّ النص.
                      if (constraints.maxWidth >= 380) ...[
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: PColors.goldDeep.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.graphic_eq,
                            color: context.palette.accentText,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              controller.isPreview
                                  ? 'معاينة: ${controller.reciter.nameAr}'
                                  : controller.isFullSurahMode
                                  ? 'سورة ${surahs[surah - 1].name} • كاملة'
                                  : 'سورة ${surahs[surah - 1].name} • الآية $ayah',
                              style: Theme.of(context).textTheme.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              switch (controller.status) {
                                RecitationStatus.loading =>
                                  controller.isFullSurahMode
                                      ? 'جارٍ تحميل السورة كاملة…'
                                      : 'جارٍ تحميل الآية…',
                                RecitationStatus.error =>
                                  controller.error ?? 'تعذّرت التلاوة',
                                _ => 'بصوت ${controller.reciter.nameAr}',
                              },
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: context.palette.soft),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      _TransportButtons(
                        controller: controller,
                        compact: true,
                        onPlay: () => controller.playFrom(surah, ayah),
                      ),
                      IconButton(
                        tooltip: 'إيقاف التلاوة',
                        icon: const Icon(Icons.close),
                        onPressed: controller.stop,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
