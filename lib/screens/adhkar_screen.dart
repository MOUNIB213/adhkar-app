/// الأذكار: الصباح/المساء/بعد الصلاة/النوم/الاستيقاظ بعدّادات لمس
/// وتقدّم يومي محفوظ محليًا (يُصفَّر كل يوم)، والمسبحة 33/33/33.
library;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../adhkar_data.dart';
import '../app_state.dart';
import '../theme.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key, this.initialSectionKey});

  /// قسم يُفتح عليه (من نقر إشعار أذكار الصباح/المساء مثلًا).
  final String? initialSectionKey;

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  late String _sectionKey = widget.initialSectionKey ?? _defaultSection();

  @override
  void didUpdateWidget(AdhkarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final key = widget.initialSectionKey;
    if (key != null && key != oldWidget.initialSectionKey) {
      _sectionKey = key;
    }
  }

  static String _defaultSection() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) return 'morning';
    if (hour >= 15 && hour < 21) return 'evening';
    if (hour >= 21 || hour < 4) return 'sleep';
    return 'afterPrayer';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final section = adhkarSectionByKey(_sectionKey);
    final remaining = app.remainingFor(section);
    final progress = app.sectionProgress(section);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/sunrise.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'الأذكار',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const HankoSeal(size: 38),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in adhkarSections) ...[
                ChoiceChip(
                  avatar: FluentIcon(s.icon, size: 22),
                  label: Text(s.title.replaceFirst('أذكار ', '')),
                  selected: s.key == _sectionKey,
                  onSelected: (_) => setState(() => _sectionKey = s.key),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FluentIcon(section.icon, size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          section.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          section.subtitle,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}٪',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    tooltip: 'إعادة تعيين اليوم',
                    icon: const Icon(Icons.refresh),
                    onPressed: () => app.resetSection(section),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: JColors.shu,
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
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < section.items.length; i++) ...[
          _DhikrCard(
            item: section.items[i],
            remaining: remaining[i],
            onTap: () {
              if (remaining[i] <= 0) return;
              HapticFeedback.lightImpact();
              final next = [...remaining];
              next[i] = next[i] - 1;
              app.saveRemaining(section, next);
              if (next.every((v) => v == 0)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'أكملت ${section.title} كاملة، تقبّل الله منك',
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    required this.item,
    required this.remaining,
    required this.onTap,
  });
  final DhikrItem item;
  final int remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final done = remaining <= 0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Opacity(
      opacity: done ? 0.62 : 1,
      child: WashiCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? JColors.shu
                            : (dark
                                  ? JColors.ai.withValues(alpha: 0.5)
                                  : JColors.ai.withValues(alpha: 0.1)),
                        border: Border.all(
                          color: done ? JColors.shu : JColors.ai,
                          width: 1.6,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: done
                          ? const Icon(Icons.check, color: Colors.white)
                          : Text(
                              '$remaining',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                color: dark ? JColors.nightText : JColors.ai,
                              ),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.text,
                  style: const TextStyle(
                    fontFamily: 'Amiri',
                    fontSize: 21,
                    height: 1.9,
                  ),
                ),
                if (item.note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(item.note, style: Theme.of(context).textTheme.bodySmall),
                ],
                const SizedBox(height: 4),
                Text(
                  done ? 'تم ✓' : 'المجموع ${item.count} — المس البطاقة للعدّ',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// المسبحة الإلكترونية 33/33/33 مع المجاميع والدورات.
class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tasbih = app.tasbih;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/tasbih.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'المسبحة',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: 'تصفير',
              icon: const Icon(Icons.refresh),
              onPressed: () => app.saveTasbih(const TasbihState()),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Center(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              app.saveTasbih(tasbih.tap());
            },
            child: SizedBox(
              width: 270,
              height: 270,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(270, 270),
                    painter: EnsoPainter(
                      color: dark ? JColors.nightText : JColors.ai,
                      progress: tasbih.count / TasbihState.target,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tasbih.phrase,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Amiri',
                            fontWeight: FontWeight.w700,
                            fontSize: 30,
                          ),
                        ),
                        Text(
                          '${tasbih.count} / ${TasbihState.target}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 40,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'المس للعدّ',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            for (var i = 0; i < TasbihState.phrases.length; i++) ...[
              Expanded(
                child: WashiCard(
                  padding: const EdgeInsets.symmetric(vertical: 12),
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
                                ? (dark ? JColors.sakura : JColors.shu)
                                : null,
                          ),
                        ),
                      ),
                      Text(
                        i == tasbih.phraseIndex ? '${tasbih.count}/33' : '33',
                        style: Theme.of(context).textTheme.bodySmall,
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
        WashiCard(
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
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 24),
          ),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
