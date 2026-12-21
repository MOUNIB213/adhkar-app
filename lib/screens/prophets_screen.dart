/// قصص الأنبياء (v5.2.0): قائمة الخمسة والعشرين المذكورين في
/// القرآن، بحث، قراءة القصة مع العبرة ومرجع الآيات، وتتبّع
/// ما قُرئ محليًا. بنفس هوية التطبيق الحليبية وأيقوناته.
library;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../location_data.dart' show normalizeArabicSearch;
import '../prophets_data.dart';
import '../theme.dart';
import '../ui/game.dart';
import '../ui/glass.dart';

const String prophetsReadKey = 'adhkar:v520:prophetsRead';

class ProphetsScreen extends StatefulWidget {
  const ProphetsScreen({super.key});

  @override
  State<ProphetsScreen> createState() => _ProphetsScreenState();
}

class _ProphetsScreenState extends State<ProphetsScreen> {
  String _query = '';

  Set<String> _read(AppController app) =>
      (app.prefs.getStringList(prophetsReadKey) ?? const []).toSet();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final read = _read(app);
    final q = normalizeArabicSearch(_query.trim());
    final results = q.isEmpty
        ? prophetStories
        : prophetStories
              .where(
                (s) =>
                    normalizeArabicSearch(s.name).contains(q) ||
                    normalizeArabicSearch(s.title).contains(q),
              )
              .toList();
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(title: const Text('قصص الأنبياء')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          const GlassHeader(
            title: 'قصص الأنبياء',
            subtitle: 'خمسة وعشرون نبيًا ذُكروا في القرآن — عبرة وهدى',
            iconAsset: 'assets/icons/book.png',
          ),
          const SizedBox(height: 12),
          Text(
            'قرأت ${read.length} من ${prophetStories.length} قصة',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: prophetStories.isEmpty
                ? 0
                : read.length / prophetStories.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ابحث باسم النبي…',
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
            ),
          ),
          const SizedBox(height: 14),
          if (results.isEmpty)
            const Center(child: Text('لا قصة مطابقة لبحثك'))
          else
            for (final story in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: WashiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  onTap: () async {
                    await Navigator.of(context).push(
                      premiumRoute<void>(
                        (_) => AppScope(
                          controller: app,
                          child: ProphetStoryScreen(story: story),
                        ),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          gradient:
                              GameColors.cycle[story.name.hashCode.abs() %
                                  GameColors.cycle.length],
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          read.contains(story.name)
                              ? Icons.check_circle_rounded
                              : Icons.menu_book_rounded,
                          color: GameColors.cycleForeground(
                            story.name.hashCode.abs() % GameColors.cycle.length,
                          ),
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              story.name,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              story.title,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left_rounded),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class ProphetStoryScreen extends StatelessWidget {
  const ProphetStoryScreen({super.key, required this.story});
  final ProphetStory story;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final read = (app.prefs.getStringList(prophetsReadKey) ?? const []).toSet();
    final isRead = read.contains(story.name);
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(title: Text('قصة ${story.name}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          GlassHeader(
            title: story.name,
            subtitle: story.title,
            iconAsset: 'assets/icons/crescent.png',
          ),
          const SizedBox(height: 16),
          WashiCard(
            padding: const EdgeInsets.all(18),
            child: Text(
              story.story,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 17,
                height: 1.9,
              ),
            ),
          ),
          const SizedBox(height: 12),
          WashiCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'العبرة',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                Text(story.lesson, style: const TextStyle(height: 1.8)),
                const SizedBox(height: 12),
                Text(
                  'اقرأها في القرآن: ${story.reference}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
            onPressed: isRead
                ? null
                : () async {
                    read.add(story.name);
                    await app.prefs.setStringList(
                      prophetsReadKey,
                      read.toList(),
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
            icon: const Icon(Icons.check_rounded),
            label: Text(isRead ? 'قرأتها من قبل' : 'أتممت قراءتها'),
          ),
        ],
      ),
    );
  }
}
