/// الأذكار v3.0 زجاجية: حلقة تقدّم يومي، سلسلة عاجية، بلاطات
/// أقسام زمردية، بطاقة ذكر عاجية بحلقة عدّاد، وضع تركيز ليلي،
/// ومسبحة بخرز دائري. نفس المفاتيح والمنطق دون تغيير.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../adhkar_data.dart';
import '../adhkar_extra_data.dart';
import '../app_state.dart';
import '../theme.dart';
import '../ui/glass.dart';

/// ألوان الهوية الكحلية الذهبية (v2) — صريحة للبطاقات البارزة، وباقي
/// الأسطح من colorScheme كي تتبع ثيم المنسّق.
abstract final class _Emerald {
  static const primary = PColors.goldDeep;
  static const ivory = PColors.ivory;
}

const String _kFavorites = 'adhkar:v2:favorites';
const String _kAutoAdvance = 'adhkar:v2:autoAdvance';
const String _kFontSize = 'adhkar:v2:adhkarFontSize';
const String _favoritesKey = '__favorites__';

String _favId(String sectionKey, int index) => '$sectionKey:$index';

Set<String> _readFavorites(AppController app) =>
    (app.prefs.getStringList(_kFavorites) ?? const <String>[]).toSet();

Future<void> _toggleFavorite(AppController app, String id) async {
  final favs = _readFavorites(app);
  favs.contains(id) ? favs.remove(id) : favs.add(id);
  await app.prefs.setStringList(_kFavorites, favs.toList()..sort());
}

/// مرجع ذكر: قسم + موضعه فيه (يخدم قائمة المفضلة العابرة للأقسام).
typedef _Ref = ({AdhkarSection section, int index});

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key, this.initialSectionKey});

  /// قسم يُفتح عليه (من نقر إشعار أذكار الصباح/المساء مثلًا).
  final String? initialSectionKey;

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  late String _sectionKey = widget.initialSectionKey ?? _defaultSection();
  int? _current; // موضع الذكر الحالي داخل القائمة المعروضة
  final Map<String, GlobalKey> _cardKeys = {};

  @override
  void didUpdateWidget(AdhkarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final key = widget.initialSectionKey;
    if (key != null && key != oldWidget.initialSectionKey) {
      _sectionKey = key;
      _current = null;
    }
  }

  static String _defaultSection() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) return 'morning';
    if (hour >= 15 && hour < 21) return 'evening';
    if (hour >= 21 || hour < 4) return 'sleep';
    return 'afterPrayer';
  }

  bool get _showFavorites => _sectionKey == _favoritesKey;

  List<_Ref> _refs(AppController app) {
    if (!_showFavorites) {
      final section = adhkarSectionByKey(_sectionKey);
      return [
        for (var i = 0; i < section.items.length; i++)
          (section: section, index: i),
      ];
    }
    final favs = _readFavorites(app);
    return [
      for (final section in allAdhkarSections)
        for (var i = 0; i < section.items.length; i++)
          if (favs.contains(_favId(section.key, i)))
            (section: section, index: i),
    ];
  }

  int _remainingOf(AppController app, _Ref ref) =>
      app.remainingFor(ref.section)[ref.index];

  /// عدّ مرة واحدة لذكر، مع الانتقال التلقائي عند إكماله إن فُعّل.
  void _count(AppController app, List<_Ref> refs, int pos) {
    final ref = refs[pos];
    final remaining = app.remainingFor(ref.section);
    if (remaining[ref.index] <= 0) return;
    HapticFeedback.lightImpact();
    final next = [...remaining];
    next[ref.index] = next[ref.index] - 1;
    app.saveRemaining(ref.section, next);
    final autoAdvance = app.prefs.getBool(_kAutoAdvance) ?? true;
    if (next[ref.index] == 0) {
      if (next.every((v) => v == 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('أكملت ${ref.section.title} كاملة، تقبّل الله منك'),
          ),
        );
      }
      if (autoAdvance) {
        final nextPos = _nextIncomplete(app, refs, pos, next, ref);
        if (nextPos != null) {
          setState(() => _current = nextPos);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final ctx =
                _cardKeys[_favId(
                      refs[nextPos].section.key,
                      refs[nextPos].index,
                    )]
                    ?.currentContext;
            if (ctx != null && mounted) {
              Scrollable.ensureVisible(
                ctx,
                alignment: 0.25,
                duration: const Duration(milliseconds: 400),
              );
            }
          });
        }
      }
    }
  }

  int? _nextIncomplete(
    AppController app,
    List<_Ref> refs,
    int from,
    List<int> justSaved,
    _Ref justCounted,
  ) {
    for (var step = 1; step <= refs.length; step++) {
      final pos = (from + step) % refs.length;
      final ref = refs[pos];
      final remaining = ref.section.key == justCounted.section.key
          ? justSaved[ref.index]
          : _remainingOf(app, ref);
      if (remaining > 0) return pos;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final refs = _refs(app);
    final favorites = _readFavorites(app);
    final fontSize = (app.prefs.getDouble(_kFontSize) ?? 21)
        .clamp(17, 32)
        .toDouble();
    final autoAdvance = app.prefs.getBool(_kAutoAdvance) ?? true;

    // الذكر الحالي: المختار يدويًا، وإلا أول غير مكتمل.
    var current = _current;
    if (current == null || current >= refs.length) {
      current = refs.indexWhere((r) => _remainingOf(app, r) > 0);
      if (current < 0) current = refs.isEmpty ? null : 0;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        GlassHeader(
          title: 'الأذكار',
          subtitle: AppBrand.tagline,
          iconAsset: 'assets/icons/sunrise.png',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassIconButton(
                tooltip: 'تصغير الخط',
                icon: Icons.text_decrease,
                onPressed: () => app.prefs
                    .setDouble(
                      _kFontSize,
                      (fontSize - 1).clamp(17, 32).toDouble(),
                    )
                    .then((_) => setState(() {})),
              ),
              const SizedBox(width: 8),
              GlassIconButton(
                tooltip: 'تكبير الخط',
                icon: Icons.text_increase,
                onPressed: () => app.prefs
                    .setDouble(
                      _kFontSize,
                      (fontSize + 1).clamp(17, 32).toDouble(),
                    )
                    .then((_) => setState(() {})),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.lg),
        StaggerIn(index: 0, child: _DailyProgressCard(app: app)),
        const SizedBox(height: Space.md),
        StaggerIn(index: 1, child: _StreakCard(app: app)),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in allAdhkarSections) ...[
                _SectionChip(
                  icon: s.icon,
                  label: s.title.replaceFirst('أذكار ', ''),
                  progress: app.sectionProgress(s),
                  selected: s.key == _sectionKey,
                  onTap: () => setState(() {
                    _sectionKey = s.key;
                    _current = null;
                  }),
                ),
                const SizedBox(width: 8),
              ],
              _SectionChip(
                icon: 'assets/icons/heart.png',
                label: 'المفضلة',
                progress: null,
                selected: _showFavorites,
                onTap: () => setState(() {
                  _sectionKey = _favoritesKey;
                  _current = null;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionHeader(
          app: app,
          showFavorites: _showFavorites,
          refs: refs,
          autoAdvance: autoAdvance,
          onAutoAdvance: (v) =>
              app.prefs.setBool(_kAutoAdvance, v).then((_) => setState(() {})),
        ),
        const SizedBox(height: 12),
        if (refs.isEmpty)
          const _Card(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'لا أذكار مفضلة بعد — المس القلب على أي ذكر لإضافته هنا',
                textAlign: TextAlign.center,
              ),
            ),
          )
        else ...[
          if (current != null)
            _BigDhikrCard(
              ref: refs[current],
              remaining: _remainingOf(app, refs[current]),
              fontSize: fontSize,
              isFavorite: favorites.contains(
                _favId(refs[current].section.key, refs[current].index),
              ),
              onCount: () => _count(app, refs, current!),
              onToggleFavorite: () => _toggleFavorite(
                app,
                _favId(refs[current!].section.key, refs[current].index),
              ).then((_) => setState(() {})),
              onFocus: () => _openFocus(app, refs, current!),
            ),
          const SizedBox(height: 14),
          for (var pos = 0; pos < refs.length; pos++) ...[
            StaggerIn(
              index: pos,
              child: _DhikrCard(
                key: _cardKeys.putIfAbsent(
                  _favId(refs[pos].section.key, refs[pos].index),
                  GlobalKey.new,
                ),
                ref: refs[pos],
                remaining: _remainingOf(app, refs[pos]),
                fontSize: fontSize,
                isCurrent: pos == current,
                isFavorite: favorites.contains(
                  _favId(refs[pos].section.key, refs[pos].index),
                ),
                showSection: _showFavorites,
                onTap: () {
                  setState(() => _current = pos);
                  _count(app, refs, pos);
                },
                onSelect: () => setState(() => _current = pos),
                onToggleFavorite: () => _toggleFavorite(
                  app,
                  _favId(refs[pos].section.key, refs[pos].index),
                ).then((_) => setState(() {})),
                onFocus: () => _openFocus(app, refs, pos),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }

  void _openFocus(AppController app, List<_Ref> refs, int pos) {
    Navigator.of(context)
        .push(premiumRoute((_) => _FocusScreen(refs: refs, initialPos: pos)));
  }
}

/// سطح قائمة زجاجي رخيص دون blur (أداء القوائم الطويلة).
class _Card extends StatelessWidget {
  const _Card({required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) =>
      WashiCard(padding: padding, child: child);
}

/// تقدّم اليوم الكلي عبر كل الأقسام، بتدرّج كحلي ليلي بارز.
class _DailyProgressCard extends StatelessWidget {
  const _DailyProgressCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    var done = 0;
    var total = 0;
    for (final section in allAdhkarSections) {
      total += section.totalCount;
      done +=
          section.totalCount -
          app.remainingFor(section).fold(0, (a, b) => a + b);
    }
    final progress = total == 0 ? 0.0 : done / total;
    return Container(
      decoration: BoxDecoration(
        gradient: PColors.heroGradient,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: PColors.gold.withValues(alpha: 0.55)),
        boxShadow: CardTokens.shadow(true),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(Radii.xl),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: CrescentStarsPainter(
                  t: 0.5,
                  starCount: 30,
                  showCrescent: false,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AnimatedRing(
                        progress: progress,
                        size: 92,
                        strokeWidth: 10,
                        trackColor: Colors.white.withValues(alpha: 0.22),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: PColors.goldBright,
                              size: 20,
                            ),
                            Text(
                              '${(progress * 100).round()}٪',
                              style: const TextStyle(
                                color: PColors.ivory,
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'تقدّمك اليوم',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                              ),
                            ),
                            Text(
                              progress >= 1
                                  ? 'أنت على الطريق الصحيح، تقبّل الله'
                                  : 'واصل، فكل ذكر يقرّبك',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const FluentIcon('assets/icons/sparkles.png', size: 38),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      color: PColors.goldBright,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    progress >= 1
                        ? 'أكملت كل أذكار اليوم، تقبّل الله منك'
                        : 'أنجزت $done من $total تكرارًا في كل الأقسام',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// سلسلة الاستمرار: أيام متتالية اكتمل فيها الصباح والمساء.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final streak = app.streakCount;
    final week = app.last7Days;
    const dayNames = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ]; // weekday: الاثنين=1 .. الأحد=7
    final today = DateTime.now();
    return IvoryCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: PColors.gold.withValues(alpha: 0.18),
              border: Border.all(color: PColors.gold.withValues(alpha: 0.6)),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.local_fire_department,
              color: _Emerald.primary,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  streak == 0
                      ? 'ابدأ سلسلة الاستمرار اليوم'
                      : 'سلسلة الاستمرار: $streak ${streak == 1 ? 'يوم' : 'أيام'}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: PColors.ink),
                ),
                Text(
                  app.todayComplete
                      ? 'اكتمل صباحك ومساؤك اليوم'
                      : 'أكمل أذكار الصباح والمساء لتمديد السلسلة',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: PColors.inkSoft),
                ),
              ],
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < week.length; i++) ...[
                Tooltip(
                  message:
                      dayNames[today.subtract(Duration(days: 6 - i)).weekday -
                          1],
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: week[i]
                          ? PColors.navy
                          : PColors.gold.withValues(alpha: 0.35),
                    ),
                    child: week[i]
                        ? const Icon(Icons.check, size: 11, color: Colors.white)
                        : null,
                  ),
                ),
                if (i < week.length - 1) const SizedBox(width: 4),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.progress,
  });
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      child: AnimatedContainer(
        duration: MotionPrefs.duration(
          context,
          const Duration(milliseconds: 280),
        ),
        curve: Curves.easeOutCubic,
        width: 104,
        decoration: BoxDecoration(
          gradient: PColors.heroGradient,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(
            color: PColors.gold.withValues(alpha: selected ? 1 : 0.38),
            width: selected ? 2 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: PColors.navyDarkest.withValues(alpha: dark ? 0.3 : 0.06),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FluentIcon(icon, size: 38),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: PColors.ivory,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (progress != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        color: PColors.gold,
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                      ),
                    )
                  else
                    Icon(Icons.favorite, size: 14, color: PColors.goldBright),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// عنوان القسم + تقدّمه + إعادة تعيين + مفتاح الانتقال التلقائي.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.app,
    required this.showFavorites,
    required this.refs,
    required this.autoAdvance,
    required this.onAutoAdvance,
  });
  final AppController app;
  final bool showFavorites;
  final List<_Ref> refs;
  final bool autoAdvance;
  final ValueChanged<bool> onAutoAdvance;

  @override
  Widget build(BuildContext context) {
    final section = showFavorites ? null : refs.firstOrNull?.section;
    final progress = section == null ? null : app.sectionProgress(section);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FluentIcon(
                showFavorites
                    ? 'assets/icons/heart.png'
                    : (section?.icon ?? 'assets/icons/sunrise.png'),
                size: 40,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showFavorites ? 'الأذكار المفضلة' : section!.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      showFavorites
                          ? '${refs.length} ذكر محفوظ'
                          : section!.subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              if (progress != null)
                Text(
                  '${(progress * 100).round()}٪',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: context.palette.accentText,
                    fontSize: 17,
                  ),
                ),
              if (section != null)
                IconButton(
                  tooltip: 'إعادة تعيين اليوم',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => app.resetSection(section),
                ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: PColors.gold,
                backgroundColor: PColors.gold.withValues(alpha: 0.2),
              ),
            ),
            if (progress >= 1) ...[
              const SizedBox(height: 10),
              const Row(
                children: [
                  FluentIcon('assets/icons/check.png', size: 26),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('أكملت هذا القسم اليوم، تقبّل الله منك'),
                  ),
                ],
              ),
            ],
          ],
          const Divider(height: 22),
          Row(
            children: [
              Icon(Icons.skip_next, color: context.palette.accentText),
              const SizedBox(width: 8),
              const Expanded(child: Text('انتقال تلقائي للذكر التالي')),
              Switch(value: autoAdvance, onChanged: onAutoAdvance),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _copyDhikr(BuildContext context, _Ref ref) async {
  final item = ref.section.items[ref.index];
  await Clipboard.setData(
    ClipboardData(text: '${item.text}\n— ${item.title} (${ref.section.title})'),
  );
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('نُسخ الذكر — الصقه أينما تريد مشاركته')),
    );
  }
}

/// بطاقة الذكر الحالي الكبيرة: عدّاد دائري وزر زيادة ذهبي ممتلئ.
class _BigDhikrCard extends StatelessWidget {
  const _BigDhikrCard({
    required this.ref,
    required this.remaining,
    required this.fontSize,
    required this.isFavorite,
    required this.onCount,
    required this.onToggleFavorite,
    required this.onFocus,
  });
  final _Ref ref;
  final int remaining;
  final double fontSize;
  final bool isFavorite;
  final VoidCallback onCount;
  final VoidCallback onToggleFavorite;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    final item = ref.section.items[ref.index];
    final done = remaining <= 0;
    final doneCount = item.count - remaining;
    return IvoryCard(
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(
                    color: PColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              IconButton(
                tooltip: isFavorite ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: PColors.goldDeep,
                ),
                onPressed: onToggleFavorite,
              ),
              IconButton(
                tooltip: 'نسخ / مشاركة',
                icon: const Icon(Icons.copy, color: PColors.navy),
                onPressed: () => _copyDhikr(context, ref),
              ),
              IconButton(
                tooltip: 'وضع التركيز',
                icon: const Icon(Icons.fullscreen, color: PColors.navy),
                onPressed: onFocus,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.text,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: fontSize + 3,
              height: 1.9,
              color: PColors.ink,
            ),
          ),
          if (item.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(item.note, style: const TextStyle(color: PColors.inkSoft)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              _CounterRing(done: doneCount, total: item.count),
              const SizedBox(width: 14),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: PColors.navy,
                    foregroundColor: PColors.ivory,
                    minimumSize: const Size(0, 56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  onPressed: done ? null : onCount,
                  icon: Icon(done ? Icons.check : Icons.add),
                  label: Text(done ? 'اكتمل' : 'زيادة العداد +'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// حلقة تقدّم دائرية فيها المنجز/المجموع.
class _CounterRing extends StatelessWidget {
  const _CounterRing({
    required this.done,
    required this.total,
    this.onDark = false,
    this.size = 74,
  });
  final int done;
  final int total;
  final bool onDark;
  final double size;

  @override
  Widget build(BuildContext context) {
    final complete = done >= total;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: total == 0 ? 0 : done / total),
            duration: MotionPrefs.duration(
              context,
              const Duration(milliseconds: 420),
              Duration.zero,
            ),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => CustomPaint(
              size: Size(size, size),
              painter: _RingPainter(
                progress: value,
                color: onDark ? PColors.goldBright : _Emerald.primary,
                track: (onDark ? Colors.white : _Emerald.primary).withValues(
                  alpha: 0.25,
                ),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: complete
                  ? Icon(
                      Icons.check,
                      color: onDark ? PColors.goldBright : _Emerald.primary,
                      size: 30,
                    )
                  : Text(
                      '$done/$total',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: onDark
                            ? Colors.white
                            : Theme.of(context).colorScheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
  });
  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * 0.09;
    final inset = rect.deflate(stroke / 2);
    canvas.drawArc(
      inset,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    canvas.drawArc(
      inset,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    super.key,
    required this.ref,
    required this.remaining,
    required this.fontSize,
    required this.isCurrent,
    required this.isFavorite,
    required this.showSection,
    required this.onTap,
    required this.onSelect,
    required this.onToggleFavorite,
    required this.onFocus,
  });
  final _Ref ref;
  final int remaining;
  final double fontSize;
  final bool isCurrent;
  final bool isFavorite;
  final bool showSection;
  final VoidCallback onTap;
  final VoidCallback onSelect;
  final VoidCallback onToggleFavorite;
  final VoidCallback onFocus;

  @override
  Widget build(BuildContext context) {
    final item = ref.section.items[ref.index];
    final done = remaining <= 0;
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: done ? 0.62 : 1,
      child: AnimatedContainer(
        duration: MotionPrefs.duration(
          context,
          const Duration(milliseconds: 300),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: isCurrent
              ? Border.all(color: PColors.gold, width: 1.9)
              : null,
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: PColors.gold.withValues(alpha: 0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: _Card(
          padding: EdgeInsets.zero,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: onTap,
            onLongPress: onSelect,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            if (showSection)
                              Text(
                                ref.section.title,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: isFavorite
                            ? 'إزالة من المفضلة'
                            : 'إضافة للمفضلة',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: isFavorite
                              ? _Emerald.primary
                              : scheme.onSurfaceVariant,
                        ),
                        onPressed: onToggleFavorite,
                      ),
                      IconButton(
                        tooltip: 'نسخ / مشاركة',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.copy, color: scheme.onSurfaceVariant),
                        onPressed: () => _copyDhikr(context, ref),
                      ),
                      IconButton(
                        tooltip: 'وضع التركيز',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.fullscreen,
                          color: scheme.onSurfaceVariant,
                        ),
                        onPressed: onFocus,
                      ),
                      const SizedBox(width: 4),
                      _CounterRing(
                        done: item.count - remaining,
                        total: item.count,
                        size: 56,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.text,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: fontSize,
                      height: 1.9,
                    ),
                  ),
                  if (item.note.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      item.note,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    done
                        ? 'تم ✓'
                        : 'المتبقي $remaining من ${item.count} — المس البطاقة للعدّ، واضغط مطوّلًا لجعله الذكر الحالي',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// وضع التركيز: الذكر وحده بملء الشاشة مع عدّاد كبير وتنقّل.
class _FocusScreen extends StatefulWidget {
  const _FocusScreen({required this.refs, required this.initialPos});
  final List<_Ref> refs;
  final int initialPos;

  @override
  State<_FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<_FocusScreen> {
  late int _pos = widget.initialPos;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final ref = widget.refs[_pos];
        final item = ref.section.items[ref.index];
        final remaining = app.remainingFor(ref.section)[ref.index];
        final done = remaining <= 0;
        final fontSize = (app.prefs.getDouble(_kFontSize) ?? 21)
            .clamp(17, 32)
            .toDouble();
        return Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            title: Text('${ref.section.title} — ${item.title}'),
            actions: [
              IconButton(
                tooltip: 'نسخ / مشاركة',
                icon: const Icon(Icons.copy),
                onPressed: () => _copyDhikr(context, ref),
              ),
            ],
          ),
          body: PremiumBackground(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            const SizedBox(height: 24),
                            Text(
                              item.text,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Amiri',
                                fontSize: fontSize + 9,
                                height: 2,
                                color: _Emerald.ivory,
                              ),
                            ),
                            if (item.note.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text(
                                item.note,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    _CounterRing(
                      done: item.count - remaining,
                      total: item.count,
                      onDark: true,
                      size: 110,
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: PColors.gold,
                        foregroundColor: PColors.navy,
                        minimumSize: const Size(double.infinity, 60),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      onPressed: done
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              final next = app.remainingFor(ref.section);
                              next[ref.index] = next[ref.index] - 1;
                              app.saveRemaining(ref.section, next);
                              final autoAdvance =
                                  app.prefs.getBool(_kAutoAdvance) ?? true;
                              if (next[ref.index] == 0 && autoAdvance) {
                                // التالي غير المكتمل داخل القائمة نفسها.
                                for (
                                  var step = 1;
                                  step <= widget.refs.length;
                                  step++
                                ) {
                                  final p = (_pos + step) % widget.refs.length;
                                  final r = widget.refs[p];
                                  final rem = r.section.key == ref.section.key
                                      ? next[r.index]
                                      : app.remainingFor(r.section)[r.index];
                                  if (rem > 0) {
                                    setState(() => _pos = p);
                                    break;
                                  }
                                }
                              }
                            },
                      icon: Icon(done ? Icons.check : Icons.add),
                      label: Text(done ? 'اكتمل هذا الذكر' : 'زيادة العداد +'),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _pos > 0
                              ? () => setState(() => _pos--)
                              : null,
                          icon: const Icon(Icons.arrow_forward_ios, size: 16),
                          label: const Text('السابق'),
                        ),
                        Text(
                          '${_pos + 1} / ${widget.refs.length}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _pos < widget.refs.length - 1
                              ? () => setState(() => _pos++)
                              : null,
                          icon: const Icon(Icons.arrow_back_ios_new, size: 16),
                          label: const Text('التالي'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// المسبحة الإلكترونية 33/33/33 مع المجاميع والدورات (هوية كحلية/ذهبية).
class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tasbih = app.tasbih;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        GlassHeader(
          title: 'المسبحة',
          subtitle: 'سبحان الله، والحمد لله، والله أكبر',
          iconAsset: 'assets/icons/tasbih.png',
          trailing: GlassIconButton(
            tooltip: 'تصفير',
            icon: Icons.refresh,
            onPressed: () => app.saveTasbih(const TasbihState()),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: PressableScale(
            scale: 0.965,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                app.saveTasbih(tasbih.tap());
              },
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: PColors.heroGradient,
                  border: Border.all(
                    color: PColors.gold.withValues(alpha: 0.65),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: PColors.gold.withValues(alpha: 0.3),
                      blurRadius: 38,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(painter: _BeadsPainter()),
                    ),
                    CustomPaint(
                      size: const Size(238, 238),
                      painter: _RingPainter(
                        progress: tasbih.count / TasbihState.target,
                        color: PColors.goldBright,
                        track: Colors.white.withValues(alpha: 0.22),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tasbih.phrase,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: 'Amiri',
                                fontWeight: FontWeight.w700,
                                fontSize: 32,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '${tasbih.count} / ${TasbihState.target}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 42,
                                color: Colors.white,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              'المس للعدّ',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            for (var i = 0; i < TasbihState.phrases.length; i++) ...[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: i == tasbih.phraseIndex
                        ? PColors.emeraldGradient
                        : null,
                    color: i == tasbih.phraseIndex
                        ? null
                        : context.palette.glass,
                    border: Border.all(
                      color: PColors.gold.withValues(
                        alpha: i == tasbih.phraseIndex ? 0.9 : 0.35,
                      ),
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          TasbihState.phrases[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 16,
                            fontWeight: i == tasbih.phraseIndex
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: i == tasbih.phraseIndex
                                ? Colors.white
                                : null,
                          ),
                        ),
                      ),
                      Text(
                        i == tasbih.phraseIndex ? '${tasbih.count}/33' : '33',
                        style: TextStyle(
                          color: i == tasbih.phraseIndex
                              ? Colors.white.withValues(alpha: 0.9)
                              : Theme.of(context).textTheme.bodySmall?.color,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (i < TasbihState.phrases.length - 1) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Expanded(
                child: _stat(context, 'الدورات الكاملة', '${tasbih.cycles}'),
              ),
              Expanded(
                child: _stat(context, 'المجموع الكلي', '${tasbih.total}'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 24,
              color: context.palette.accentText,
            ),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// خرز مسبحة ذهبي/زمردي حول الدائرة (33 خرزة).
class _BeadsPainter extends CustomPainter {
  const _BeadsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 17;
    for (var i = 0; i < 33; i++) {
      final a = -math.pi / 2 + i * math.pi * 2 / 33;
      final c = center + Offset(radius * math.cos(a), radius * math.sin(a));
      final bead = Rect.fromCircle(center: c, radius: 8.5);
      canvas.drawCircle(
        c,
        8.5,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.4, -0.4),
            colors: [PColors.goldPale, PColors.gold, PColors.goldDeep],
          ).createShader(bead),
      );
      canvas.drawCircle(
        c + const Offset(-2.5, -2.5),
        2.2,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(_BeadsPainter old) => false;
}
