/// الرئيسية: التاريخ الهجري، الصلاة القادمة بعدّاد داخل إنسو،
/// مواقيت اليوم الستة، واختصارات بأيقونات Fluent 3D.
/// وشاشة المواقيت الكاملة مع اختيار الولاية.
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
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                gradient: MColors.heroGradient,
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
              child: const Icon(Icons.mosque, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Adhkar & Mawaqit',
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    session == null
                        ? 'أذكار ومواقيت الصلاة'
                        : 'أهلًا، ${session.displayName}',
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Flexible(
              child: Chip(
                avatar: const Icon(Icons.place, size: 16),
                label: Text(
                  wilaya.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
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
        const SizedBox(height: 18),
        // بطاقة الصلاة القادمة بتدرج أخضر كما الصورة المرجعية
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
          decoration: BoxDecoration(
            gradient: MColors.heroGradient,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: MColors.emeraldDeep.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                '${wilaya.name} • ${methodByKey(app.method).name}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Text(
                next.info.isPrayer
                    ? 'الصلاة القادمة: ${next.info.name}'
                    : 'القادم: ${next.info.name}',
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 24,
                ),
              ),
              Text(
                next.timeText,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 40,
                  height: 1.15,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.schedule, color: Colors.white70, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'بعد ${_countdown(next.at.difference(_now))}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DailyDhikrQuote(dhikr: dailyDhikrFor(_now)),
        const SizedBox(height: 14),
        Text('مواقيت اليوم', style: Theme.of(context).textTheme.titleLarge),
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
        const SizedBox(height: 16),
        _StreakCard(app: app),
        const SizedBox(height: 12),
        _ResumeReadingCard(app: app, onOpen: () => widget.onOpenTab(2)),
        const SizedBox(height: 20),
        Text('اختصارات', style: Theme.of(context).textTheme.titleLarge),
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
        Text(
          'تقدّم أذكار اليوم',
          style: Theme.of(context).textTheme.titleLarge,
        ),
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

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: JColors.gold.withValues(alpha: dark ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: JColors.gold.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FluentIcon('assets/icons/sparkles.png', size: 20),
              const SizedBox(width: 6),
              Text(
                'ذكر اليوم',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: JColors.gold,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            dhikr.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Amiri',
              fontSize: 17,
              height: 1.5,
              fontWeight: FontWeight.w700,
              color: dark ? JColors.nightText : JColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dhikr.source,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: '${dhikr.text}\n— ${dhikr.source}'),
              );
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('نُسخ ذكر اليوم للمشاركة')),
                );
              }
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('نسخ / مشاركة'),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    final streak = app.streakCount;
    final dots = app.last7Days;
    final today = DateTime.now();
    return WashiCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FluentIcon('assets/icons/heart.png', size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سلسلة الأيام 🔥 $streak',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      app.todayComplete
                          ? 'أحسنت! أكملت أذكار الصباح والمساء اليوم'
                          : 'أكمل أذكار الصباح والمساء لتمتدّ السلسلة',
                      style: Theme.of(context).textTheme.bodySmall,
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
                        color: dots[i] ? JColors.gold : Colors.transparent,
                        border: Border.all(
                          color: dots[i]
                              ? JColors.gold
                              : (dark ? JColors.nightLine : JColors.paperLine),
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isNext
            ? JColors.gold.withValues(alpha: dark ? 0.22 : 0.14)
            : (dark ? JColors.sumiCard : JColors.washiCard),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNext
              ? JColors.gold
              : (dark ? JColors.nightLine : JColors.paperLine),
          width: isNext ? 2.2 : 1,
        ),
        boxShadow: isNext
            ? [
                BoxShadow(
                  color: JColors.gold.withValues(alpha: 0.45),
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
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        event.timeText,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          fontFeatures: [FontFeature.tabularFigures()],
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
                    'القادمة',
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
    return WashiCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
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
                  style: Theme.of(context).textTheme.titleMedium,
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
        Row(
          children: [
            const FluentIcon('assets/icons/mosque.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'مواقيت الصلاة',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    hijriString(now),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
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
          WashiCard(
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: MColors.emerald, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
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
