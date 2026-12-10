/// الرئيسية: التاريخ الهجري، الصلاة القادمة بعدّاد داخل إنسو،
/// مواقيت اليوم الستة، واختصارات بأيقونات Fluent 3D.
/// وشاشة المواقيت الكاملة مع اختيار الولاية.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../adhkar_data.dart';
import '../app_state.dart';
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
    );
    final next = nextPrayerEvent(
      now: _now,
      wilaya: wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
    );
    final session = app.session;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const HankoSeal(size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session == null
                        ? 'أهلًا بك'
                        : 'أهلًا، ${session.displayName}',
                    style: Theme.of(context).textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    hijriString(_now),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const VerticalJapanese(),
          ],
        ),
        const SizedBox(height: 18),
        // الصلاة القادمة داخل إنسو
        WashiCard(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const FluentIcon('assets/icons/pin.png', size: 22),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${wilaya.name} • ${methodByKey(app.method).name}',
                      style: Theme.of(context).textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 228,
                height: 228,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(228, 228),
                      painter: EnsoPainter(
                        color: dark ? JColors.nightText : JColors.ai,
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FluentIcon(next.info.icon, size: 54),
                        const SizedBox(height: 4),
                        Text(
                          next.info.isPrayer
                              ? 'الصلاة القادمة: ${next.info.name}'
                              : 'القادم: ${next.info.name}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          next.timeText,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 34,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          'بعد ${_countdown(next.at.difference(_now))}',
                          style: TextStyle(
                            color: dark ? JColors.sakura : JColors.shu,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('مواقيت اليوم', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.78,
          children: [
            for (final e in events)
              _PrayerTile(
                event: e,
                isNext: e.info.key == next.info.key && e.date == next.date,
                passed: e.at.isBefore(_now),
              ),
          ],
        ),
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
              'assets/icons/tasbih.png',
              'المسبحة',
              () => widget.onOpenTab(2),
            ),
            _Shortcut(
              'assets/icons/book.png',
              'المصحف',
              () => widget.onOpenTab(3),
            ),
            _Shortcut(
              'assets/icons/mosque.png',
              'المواقيت',
              () => widget.onOpenTab(4),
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
            ? JColors.ai.withValues(alpha: dark ? 0.45 : 0.1)
            : (dark ? JColors.sumiCard : JColors.washiCard),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNext
              ? JColors.shu
              : (dark ? JColors.nightLine : JColors.paperLine),
          width: isNext ? 1.8 : 1,
        ),
      ),
      child: Opacity(
        opacity: passed && !isNext ? 0.55 : 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FluentIcon(event.info.icon, size: 32),
              const SizedBox(height: 4),
              Text(
                event.info.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                event.timeText,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FluentIcon(icon, size: 46),
            const SizedBox(height: 6),
            Text(label, style: Theme.of(context).textTheme.titleMedium),
          ],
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
    );
    final next = nextPrayerEvent(
      now: now,
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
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
                  onChanged: (code) {
                    if (code != null) app.setWilaya(code);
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
