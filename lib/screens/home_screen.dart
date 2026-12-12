/// الرئيسية v5.0 Gamification: بطاقة لاعب (مستوى/XP/سلسلة/نجوم)،
/// تحديات يومية ومسار أذكار وشارات من بيانات فعلية، صلاة قادمة
/// بتدرج حي وساعة في المنتصف، مواقيت واختصارات ملوّنة Fluent.
library;

import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../adhkar_data.dart';
import '../app_state.dart';
import '../notifications.dart';
import '../features.dart';
import 'more_screen.dart';
import '../prayer.dart';
import '../theme.dart';
import '../gamification.dart';
import '../ui/game.dart';
import '../ui/glass.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenTab});
  final void Function(int tab) onOpenTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _countdown(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wilaya = app.wilaya;
    final today = DateTime(_now.year, _now.month, _now.day);
    final events = prayerEventsForDay(
      date: today,
      wilaya: wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
    );
    final next = nextPrayerEvent(
      now: _now,
      wilaya: wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
    );
    final session = app.session;
    final width = MediaQuery.sizeOf(context).width;
    final hPad = width > 760 ? (width - 720) / 2 : 18.0;

    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
      children: [
        Row(
          children: [
            const BrandLogo(size: 54),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    AppBrand.name,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.w700,
                      fontSize: 30,
                      height: 1.1,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    AppBrand.subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            GlassSurface(
              radius: Radii.pill,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              glow: false,
              onTap: () => widget.onOpenTab(MorePages.prayer),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.place_rounded,
                    size: 16,
                    color: context.palette.accentText,
                  ),
                  const SizedBox(width: 5),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 92),
                    child: Text(
                      wilaya.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded, size: 17),
                ],
              ),
            ),
          ],
        ),
        if (session != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'أهلًا، ${session.displayName}',
                maxLines: 1,
                softWrap: false,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        // التواريخ كاملة دون قص: جنباً إلى جنب وتصغّر عند الحاجة.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _DateCard(
                icon: Icons.calendar_month,
                title: hijriString(_now),
                subtitle: 'التاريخ الهجري',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DateCard(
                icon: Icons.today,
                title:
                    '${arabicWeekdays[_now.weekday - 1]} ${_now.day}/${_now.month}/${_now.year}',
                subtitle: 'التاريخ الميلادي',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          child: _NextPrayerHero(
            wilayaName: wilaya.name,
            methodName: methodByKey(app.method).name,
            nextName: next.info.name,
            isPrayer: next.info.isPrayer,
            timeText: next.timeText,
            countdown: _countdown(next.at.difference(_now)),
          ),
        ),
        const SizedBox(height: Space.md),
        StaggerIn(index: 1, child: PlayerHud(input: gameInputFrom(app))),
        const SizedBox(height: Space.md),
        StaggerIn(
          index: 2,
          child: DailyChallengesCard(
            challenges: dailyChallenges(gameInputFrom(app)),
            onOpenTab: widget.onOpenTab,
          ),
        ),
        const SizedBox(height: Space.md),
        StaggerIn(
          index: 3,
          child: AdhkarPath(
            stops: adhkarPath(gameInputFrom(app)),
            onOpen: () => widget.onOpenTab(1),
          ),
        ),
        const SizedBox(height: Space.md),
        StaggerIn(
          index: 4,
          child: _DailyDhikrQuote(dhikr: dailyDhikrFor(_now)),
        ),
        const SizedBox(height: Space.sectionGap),
        const SectionTitle('مواقيت اليوم'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: width >= 600 ? 6 : 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: width >= 600 ? 0.95 : 1.05,
          children: [
            for (final e in events)
              _PrayerTile(
                event: e,
                isNext: e.info.key == next.info.key && e.date == next.date,
                passed: e.at.isBefore(_now),
              ),
          ],
        ),
        const SizedBox(height: Space.lg),
        StaggerIn(index: 2, child: _TodayProgressCard(app: app)),
        const SizedBox(height: Space.md),
        StaggerIn(index: 3, child: _StreakCard(app: app)),
        const SizedBox(height: Space.md),
        StaggerIn(index: 4, child: _BadgesPreview(app: app)),
        const SizedBox(height: Space.md),
        StaggerIn(
          index: 4,
          child: _ResumeReadingCard(
            app: app,
            onOpen: () => widget.onOpenTab(2),
          ),
        ),
        const SizedBox(height: Space.sectionGap),
        const SectionTitle('اختصارات'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.82,
          children: [
            _Shortcut(
              'assets/icons/sunrise.png',
              'الأذكار',
              () => widget.onOpenTab(1),
            ),
            _Shortcut(
              'assets/icons/book.png',
              'المصحف',
              () => widget.onOpenTab(2),
            ),
            _Shortcut(
              'assets/icons/tasbih.png',
              'المسبحة',
              () => widget.onOpenTab(3),
            ),
            _Shortcut(
              'assets/icons/clock.png',
              'المواقيت',
              () => widget.onOpenTab(MorePages.prayer),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const SectionTitle('تقدّم أذكار اليوم'),
        const SizedBox(height: 10),
        for (final section in adhkarSections) ...[
          WashiCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                FluentIcon(section.icon, size: 38),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        section.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      GameProgressBar(
                        value: app.sectionProgress(section),
                        height: 12,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text('${(app.sectionProgress(section) * 100).round()}٪'),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// ذكر/آية اليوم في بطاقة كريمية مسطحة.
class _DailyDhikrQuote extends StatelessWidget {
  const _DailyDhikrQuote({required this.dhikr});
  final DailyDhikr dhikr;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(
      ClipboardData(text: '${dhikr.text}\n— ${dhikr.source}'),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('نُسخ ذكر اليوم — الصقه أينما تريد مشاركته'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return IvoryCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        children: [
          Text(
            'ذكر اليوم',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: const Color(0xFF8A6414),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(
            dhikr.text,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontSize: 20,
              height: 1.7,
              fontWeight: FontWeight.w700,
              color: PColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dhikr.source,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: PColors.inkSoft),
          ),
          const SizedBox(height: Space.md),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              GameButton(
                label: 'نسخ',
                icon: Icons.copy,
                onPressed: () => _copy(context),
              ),
              GameButton(
                label: 'مشاركة',
                icon: Icons.share,
                gradient: GameColors.goldGradient,
                edgeColor: const Color(0xFFC77F0A),
                foreground: GameColors.ink,
                onPressed: () => _copy(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// تقدّم اليوم: حلقة ذهبية بنسبة إكمال أقسام الأذكار.
class _TodayProgressCard extends StatelessWidget {
  const _TodayProgressCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final values = [
      for (final section in adhkarSections) app.sectionProgress(section),
    ];
    final avg = values.isEmpty
        ? 0.0
        : values.reduce((a, b) => a + b) / values.length;
    final pct = (avg * 100).round();
    return PremiumCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          AnimatedRing(
            progress: avg,
            size: 84,
            strokeWidth: 8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$pct٪',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تقدّمك اليوم',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  avg >= 1
                      ? 'أتممت أذكار اليوم — تقبّل الله'
                      : 'أنت على الطريق الصحيح، واصل',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                GameProgressBar(value: avg, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة سلسلة الأيام: إكمال أذكار الصباح والمساء أيامًا متتالية.
class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final streak = app.streakCount;
    final dots = app.last7Days;
    final today = DateTime.now();
    return IvoryCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FluentIcon('assets/icons/heart.png', size: 42),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سلسلة الأيام: $streak ${streak == 1 ? 'يوم' : 'أيام'}',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: PColors.ink),
                    ),
                    Text(
                      app.todayComplete
                          ? 'أحسنت! أكملت أذكار الصباح والمساء اليوم'
                          : 'أكمل أذكار الصباح والمساء لتمتدّ السلسلة',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: PColors.inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dots[i] ? GameColors.gold : Colors.transparent,
                        border: Border.all(
                          color: dots[i]
                              ? PColors.goldDeep
                              : PColors.gold.withValues(alpha: 0.55),
                          width: 1.6,
                        ),
                      ),
                      child: dots[i]
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: PColors.navyDarkest,
                            )
                          : null,
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 34,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          arabicWeekdays[today
                                  .subtract(Duration(days: 6 - i))
                                  .weekday -
                              1],
                          maxLines: 1,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: PColors.inkSoft,
                                fontSize: 10,
                                fontWeight: i == 6
                                    ? FontWeight.w800
                                    : FontWeight.w400,
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// معاينة الشارات: المفتوحة أولاً ثم الأقرب للفتح.
class _BadgesPreview extends StatelessWidget {
  const _BadgesPreview({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final badges = gameBadges(gameInputFrom(app));
    final sorted = [...badges]
      ..sort((a, b) {
        if (a.earned != b.earned) return a.earned ? -1 : 1;
        return b.progress.compareTo(a.progress);
      });
    final earned = badges.where((b) => b.earned).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(
          'شارات الإنجاز',
          trailing: Text(
            '$earned/${badges.length}',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 560 ? 6 : 3;
            final shown = sorted.take(columns).toList();
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: shown.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (context, i) =>
                  BadgeMedal(badge: shown[i], index: i),
            );
          },
        ),
      ],
    );
  }
}

class _PrayerTile extends StatelessWidget {
  const _PrayerTile({
    required this.event,
    required this.isNext,
    required this.passed,
  });
  final PrayerEvent event;
  final bool isNext;
  final bool passed;

  @override
  Widget build(BuildContext context) {
    final index = event.info.key.hashCode.abs() % GameColors.cycle.length;
    final fg = GameColors.cycleForeground(index);
    return Container(
      decoration: BoxDecoration(
        gradient: GameColors.cycle[index],
        borderRadius: BorderRadius.circular(Radii.md + 4),
        border: Border.all(
          color: isNext
              ? GameColors.gold
              : GameColors.cream.withValues(alpha: 0.3),
          width: isNext ? 2.6 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: GameColors.cycleEdge[index],
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: passed && !isNext ? 0.85 : 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: EdgeInsets.only(top: isNext ? 14 : 0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FluentIcon(event.info.icon, size: 26),
                      const SizedBox(height: 3),
                      Text(
                        event.info.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(color: fg),
                      ),
                      Text(
                        event.timeText,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: fg,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (isNext)
            PositionedDirectional(
              top: 5,
              start: 0,
              end: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: GameColors.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'قادم الآن',
                    style: TextStyle(
                      color: PColors.navyDarkest,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(this.icon, this.label, this.onTap);
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final index = label.hashCode.abs() % GameColors.cycle.length;
    final fg = GameColors.cycleForeground(index);
    return GameCard(
      gradient: GameColors.cycle[index],
      edgeColor: GameColors.cycleEdge[index],
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                FluentIcon(icon, size: 42),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: fg, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// شاشة المواقيت: اليوم + اختيار الولاية + ملاحظة الطريقة.
class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final events = prayerEventsForDay(
      date: today,
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
    );
    final next = nextPrayerEvent(
      now: now,
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
      offsetsMinutes: app.prayerOffsets,
    );

    final width = MediaQuery.sizeOf(context).width;
    final hPad = width > 760 ? (width - 720) / 2 : 18.0;
    return ListView(
      padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 24),
      children: [
        GlassHeader(
          title: 'مواقيت الصلاة',
          subtitle: hijriString(now),
          iconAsset: 'assets/icons/mosque.png',
        ),
        const SizedBox(height: 16),
        WashiCard(
          child: Row(
            children: [
              const FluentIcon('assets/icons/pin.png', size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: app.wilaya.code,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'الولاية (58 ولاية)',
                    border: InputBorder.none,
                    filled: false,
                  ),
                  items: [
                    for (final w in wilayas)
                      DropdownMenuItem(
                        value: w.code,
                        child: Text('${w.code} — ${w.name}'),
                      ),
                  ],
                  onChanged: (code) async {
                    if (code == null) return;
                    await app.setWilaya(code);
                    await PrayerNotificationService.instance.applySettings(app);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final e in events) ...[
          GlassSurface(
            radius: Radii.md,
            glow: false,
            borderColor: e.info.key == next.info.key && e.date == next.date
                ? PColors.gold
                : null,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                FluentIcon(e.info.icon, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    e.info.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (e.info.key == next.info.key && e.date == next.date)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: JColors.shu,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'القادمة',
                      style: TextStyle(
                        color: PColors.navyDarkest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                const SizedBox(width: 10),
                Text(
                  e.timeText,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 6),
        Text(
          'طريقة الحساب: ${methodByKey(app.method).name} • العصر: '
          '${app.asrFactor == 2 ? 'الحنفية (×2)' : 'الجمهور (×1)'} • '
          'تُحسب فلكيًا داخل الجهاز دون إنترنت، وقد تختلف دقيقة أو '
          'دقيقتين عن تقويم مسجدك المحلي.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) {
    return WashiCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: context.accentInk, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      height: 1.25,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// استكمال قراءة القرآن من آخر موضع محفوظ.
class _ResumeReadingCard extends StatelessWidget {
  const _ResumeReadingCard({required this.app, required this.onOpen});
  final AppController app;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final mark = app.bookmark;
    return WashiCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const FluentIcon('assets/icons/book.png', size: 40),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'استكمال القراءة',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  mark == null
                      ? 'ابدأ قراءة المصحف وسنحفظ موضعك'
                      : 'آخر موضع: سورة ${mark.surah} • الآية ${mark.ayah}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          GameButton(
            label: 'فتح',
            icon: Icons.play_arrow_rounded,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}

/// بطاقة الصلاة القادمة: سطح زمردي مسطّح نظيف، وكل المحتوى
/// (الولاية والطريقة، اسم الصلاة، الساعة، العدّاد) في الوسط تمامًا.
class _NextPrayerHero extends StatelessWidget {
  const _NextPrayerHero({
    required this.wilayaName,
    required this.methodName,
    required this.nextName,
    required this.isPrayer,
    required this.timeText,
    required this.countdown,
  });

  final String wilayaName;
  final String methodName;
  final String nextName;
  final bool isPrayer;
  final String timeText;
  final String countdown;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      decoration: BoxDecoration(
        gradient: GameColors.heroGradient,
        borderRadius: BorderRadius.circular(Radii.xl),
        boxShadow: [
          const BoxShadow(color: Color(0xFF075E4A), offset: Offset(0, 6)),
          BoxShadow(
            color: GameColors.teal.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '$wilayaName • $methodName',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PColors.ivory,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isPrayer ? 'الصلاة القادمة' : 'القادم',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: PColors.ivory,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              nextName,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: GameColors.gold,
                fontFamily: 'Amiri',
                fontWeight: FontWeight.w700,
                fontSize: 40,
                height: 1.25,
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              timeText,
              maxLines: 1,
              softWrap: false,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PColors.ivory,
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.w800,
                fontSize: 54,
                height: 1.05,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            decoration: BoxDecoration(
              color: GameColors.ink.withValues(alpha: 0.30),
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(
                color: GameColors.cream.withValues(alpha: 0.45),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'بعد $countdown',
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: PColors.ivory,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
