/// الرئيسية v3.0 زجاجية: ترويسة زجاجية، بطاقة بطل سينمائية
/// بقوس محراب مموّج وفوانيس وعدّاد حي وإضاءة ذهبية تتنفس،
/// مواقيت زجاجية، ذكر اليوم العاجي، حلقة تقدّم اليوم، سلسلة
/// الاستمرار، واختصارات Fluent 3D. وشاشة المواقيت الكاملة.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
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
                    maxLines: 1,
                    softWrap: false,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            GlassSurface(
              radius: Radii.pill,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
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
        Row(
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
        // بطاقة الصلاة القادمة السينمائية (ليلي/فجري حسب الوقت).
        FadeSlideIn(
          child: _NextPrayerHero(
            wilayaName: wilaya.name,
            methodName: methodByKey(app.method).name,
            nextName: next.info.name,
            isPrayer: next.info.isPrayer,
            timeText: next.timeText,
            countdown: _countdown(next.at.difference(_now)),
            dawn:
                next.info.key == 'fajr' ||
                next.info.key == 'sunrise' ||
                (_now.hour >= 4 && _now.hour < 7),
          ),
        ),
        const SizedBox(height: Space.md),
        StaggerIn(
          index: 1,
          child: _DailyDhikrQuote(dhikr: dailyDhikrFor(_now)),
        ),
        const SizedBox(height: Space.sectionGap),
        const SectionTitle('مواقيت اليوم'),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 1.05,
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
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: app.sectionProgress(section),
                          minHeight: 7,
                          backgroundColor: dark
                              ? JColors.nightLine
                              : JColors.paperLine,
                          color: JColors.shu,
                        ),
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

/// ذكر/آية اليوم أسفل الإنسو في بطاقة البطل.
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
      child: Stack(
        children: [
          // قوس محراب شبحي خلف النص.
          PositionedDirectional(
            start: -6,
            top: -4,
            width: 74,
            height: 104,
            child: CustomPaint(
              painter: _ArchGhostPainter(
                color: PColors.gold.withValues(alpha: 0.4),
              ),
            ),
          ),
          Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const FluentIcon('assets/icons/sparkles.png', size: 22),
                  const SizedBox(width: 6),
                  Text(
                    'ذكر اليوم',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: PColors.goldDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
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
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: PColors.navy,
                        foregroundColor: PColors.ivory,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      onPressed: () => _copy(context),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('نسخ'),
                    ),
                    const SizedBox(width: Space.sm),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PColors.navy,
                        minimumSize: const Size(0, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                      ),
                      onPressed: () => _copy(context),
                      icon: const Icon(Icons.share, size: 16),
                      label: const Text('مشاركة'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// قوس محراب مفرّغ خفيف لزخرفة البطاقات العاجية.
class _ArchGhostPainter extends CustomPainter {
  _ArchGhostPainter({required this.color});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = color;
    canvas.drawPath(mihrabArchPath(Offset.zero & size), paint);
    canvas.drawPath(
      mihrabArchPath((Offset.zero & size).deflate(7)),
      paint..color = color.withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(_ArchGhostPainter old) => old.color != color;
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
                Icon(
                  Icons.star_rounded,
                  size: 17,
                  color: context.palette.accentText,
                ),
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: avg,
                    minHeight: 8,
                    backgroundColor: PColors.gold.withValues(alpha: 0.2),
                    color: PColors.gold,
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
                        color: dots[i] ? PColors.gold : Colors.transparent,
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
                              color: Colors.white,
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
    return Container(
      decoration: BoxDecoration(
        gradient: isNext
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [PColors.teal, PColors.deepBlue, PColors.navy],
              )
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  PColors.deepBlue.withValues(alpha: 0.88),
                  PColors.navyDarkest.withValues(alpha: 0.94),
                ],
              ),
        borderRadius: BorderRadius.circular(Radii.md + 4),
        border: Border.all(
          color: PColors.gold.withValues(alpha: isNext ? 1 : 0.38),
          width: isNext ? 2.2 : 1.1,
        ),
        boxShadow: isNext
            ? [
                BoxShadow(
                  color: PColors.gold.withValues(alpha: 0.5),
                  blurRadius: 14,
                  spreadRadius: 1,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: passed && !isNext ? 0.55 : 1,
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
                            ?.copyWith(color: PColors.ivory),
                      ),
                      Text(
                        event.timeText,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: isNext ? PColors.goldBright : PColors.ivory,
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
                    color: JColors.gold,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'قادم الآن',
                    style: TextStyle(
                      color: Colors.white,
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
    return NavyCard(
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
                      ?.copyWith(color: PColors.ivory, fontSize: 15),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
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
            glow: e.info.key == next.info.key && e.date == next.date,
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
                        color: Colors.white,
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: PColors.gold, size: 20),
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
                      fontSize: 13,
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
          FilledButton(onPressed: onOpen, child: const Text('فتح')),
        ],
      ),
    );
  }
}

/// بطاقة الصلاة القادمة السينمائية: سماء ليلية/فجرية، هلال ونجوم،
/// أفق مسجد مرسوم، فانوسان، وإضاءة ذهبية تتنفس ببطء شديد.
/// تتوقف الحركة خارج الشاشة (TickerMode) وعند تعطيل الحركة.
class _NextPrayerHero extends StatefulWidget {
  const _NextPrayerHero({
    required this.wilayaName,
    required this.methodName,
    required this.nextName,
    required this.isPrayer,
    required this.timeText,
    required this.countdown,
    required this.dawn,
  });

  final String wilayaName;
  final String methodName;
  final String nextName;
  final bool isPrayer;
  final String timeText;
  final String countdown;
  final bool dawn;

  @override
  State<_NextPrayerHero> createState() => _NextPrayerHeroState();
}

class _NextPrayerHeroState extends State<_NextPrayerHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glow;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPrefs.enabled(context)) {
      if (!_glow.isAnimating) _glow.repeat(reverse: true);
    } else {
      _glow.stop();
      _glow.value = 0.5;
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dawn = widget.dawn;
    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: PColors.navy.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: ClipPath(
          clipper: const ScallopArchClipper(),
          child: AnimatedBuilder(
            animation: _glow,
            builder: (context, _) {
              final t = _glow.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // خلفية القوس: تدرّج ليلي/فجري.
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: dawn
                              ? const [
                                  PColors.skyTop,
                                  PColors.deepBlue,
                                  PColors.dawnWarm,
                                ]
                              : const [
                                  PColors.skyTop,
                                  PColors.navy,
                                  PColors.navyDeep,
                                ],
                        ),
                      ),
                    ),
                  ),
                  // سماء: نجوم وهلال + توهج أفق ذهبي يتنفس.
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CrescentStarsPainter(
                        t: t,
                        starCount: dawn ? 22 : 44,
                        showCrescent: false,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, 1.25),
                          radius: 1.05,
                          colors: [
                            PColors.goldBright.withValues(
                              alpha: (dawn ? 0.34 : 0.2) + 0.13 * t,
                            ),
                            PColors.goldBright.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // أفق المسجد أسفل البطاقة.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 92,
                    child: CustomPaint(
                      painter: MosqueSkylinePainter(
                        silhouette: PColors.navyDarkest.withValues(alpha: 0.82),
                        glow: 0.45 + 0.5 * t,
                      ),
                    ),
                  ),
                  // فانوسان جانبيان.
                  Positioned(
                    top: 52,
                    right: 10,
                    width: 42,
                    height: 96,
                    child: CustomPaint(painter: LanternPainter(glow: t)),
                  ),
                  Positioned(
                    top: 52,
                    left: 10,
                    width: 42,
                    height: 96,
                    child: CustomPaint(painter: LanternPainter(glow: 1 - t)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 62, 20, 50),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GlassCard(
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.place,
                                    size: 15,
                                    color: PColors.goldBright,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${widget.wilayaName} • ${widget.methodName}',
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: PColors.ivory,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            widget.isPrayer ? 'الصلاة القادمة' : 'القادم',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: PColors.ivory.withValues(alpha: 0.85),
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          Text(
                            widget.nextName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: PColors.goldBright,
                              fontFamily: 'Amiri',
                              fontWeight: FontWeight.w700,
                              fontSize: 40,
                              height: 1.25,
                              shadows: [
                                Shadow(
                                  color: PColors.navyDarkest,
                                  blurRadius: 12,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                          GoldGradientText(
                            widget.timeText,
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.w800,
                              fontSize: 54,
                              height: 1.05,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 10),
                          GlassCard(
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 7,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // حبة زجاجية ذهبية نابضة بهدوء.
                                  Container(
                                    width: 13,
                                    height: 13,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        center: const Alignment(-0.4, -0.4),
                                        colors: [
                                          PColors.goldPale,
                                          PColors.goldBright.withValues(
                                            alpha: 0.75 + 0.25 * t,
                                          ),
                                          PColors.goldDeep,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: PColors.goldBright.withValues(
                                            alpha: 0.35 + 0.4 * t,
                                          ),
                                          blurRadius: 10,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'بعد ${widget.countdown}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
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
                  // حدّ ذهبي مزدوج على قوس المحراب.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: ScallopArchBorderPainter(glow: t),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
