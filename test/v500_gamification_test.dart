/// اختبارات «ذكر» v5.0 Gamification: نقاط ومستويات وشارات
/// وتحديات من بيانات فعلية فقط، مكوّنات لعب متجاوبة،
/// أهداف لمس ≥48، ولا أبيض نقي.
library;

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/gamification.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/notifications.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/ui/game.dart';
import 'package:adhkar_app/ui/welcome.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameInput sample({
  int streak = 0,
  int completedDays = 0,
  Map<String, double> sections = const {},
  int tasbihTotal = 0,
  int tasbihCycles = 0,
  double tasbihCycleProgress = 0,
  double? khatmah,
  int favorites = 0,
}) => GameInput(
  streak: streak,
  completedDays: completedDays,
  todayComplete:
      (sections['morning'] ?? 0) >= 1 && (sections['evening'] ?? 0) >= 1,
  sectionProgress: sections,
  tasbihTotal: tasbihTotal,
  tasbihCycles: tasbihCycles,
  tasbihCycleProgress: tasbihCycleProgress,
  khatmahProgress: khatmah,
  favoritesCount: favorites,
);

void main() {
  test('النقاط من بيانات فعلية فقط وبمعادلة ثابتة', () {
    expect(gamePoints(sample()), 0);
    expect(
      gamePoints(
        sample(
          completedDays: 2,
          sections: {'morning': 1, 'evening': 0.5},
          tasbihCycles: 1,
          khatmah: 0.5,
        ),
      ),
      200 + 25 + 50 + 250,
    );
    // تقدّم جزئي لا يمنح نقاط قسم، والسلسلة وحدها لا تخترع نقاطاً.
    expect(gamePoints(sample(streak: 30, sections: {'morning': 0.9})), 0);
  });

  test('المستويات بعتبات متصاعدة وتقدّم صحيح', () {
    expect(gameLevelFor(0).level, 1);
    expect(gameLevelFor(149).level, 1);
    expect(gameLevelFor(150).level, 2);
    expect(gameLevelFor(150).progress, 0);
    expect(gameLevelFor(275).progress, closeTo(0.5, 0.001));
    expect(gameLevelFor(275).pointsToNext, 125);
    final top = gameLevelFor(99999);
    expect(top.level, gameLevels.length);
    expect(top.nextAt, isNull);
    expect(top.progress, 1);
  });

  test('الشارات تُفتح بالبيانات الحقيقية فقط', () {
    final fresh = gameBadges(sample());
    expect(fresh.where((b) => b.earned), isEmpty);
    final active = gameBadges(
      sample(
        streak: 7,
        completedDays: 7,
        sections: {'morning': 1},
        tasbihTotal: 1200,
        tasbihCycles: 12,
        khatmah: 0.6,
        favorites: 5,
      ),
    );
    final earned = active.where((b) => b.earned).map((b) => b.id).toSet();
    expect(
      earned,
      containsAll([
        'first-day',
        'streak-3',
        'streak-7',
        'tasbih-cycle',
        'tasbih-10',
        'tasbih-1000',
        'khatmah-quarter',
        'khatmah-half',
        'today-morning',
        'favorites-5',
      ]),
    );
    expect(earned, isNot(contains('streak-30')));
    expect(earned, isNot(contains('khatmah-full')));
    for (final badge in active) {
      expect(badge.progress, inInclusiveRange(0, 1));
      if (badge.earned) expect(badge.progress, 1);
    }
  });

  test('تحديات اليوم ونجومه من تقدّم الأقسام الفعلي', () {
    final input = sample(
      sections: {'morning': 1, 'evening': 0.5, 'afterPrayer': 1},
      tasbihCycleProgress: 0.5,
    );
    expect(input.starsToday, 2);
    final challenges = dailyChallenges(input);
    expect(challenges.length, 4);
    expect(challenges.where((c) => c.done).length, 2);
    expect(challenges[1].progress, 0.5);
    final path = adhkarPath(input);
    expect(path.first.done, isTrue);
    expect(path.length, greaterThanOrEqualTo(5));
  });

  test('تقدّم الختمة من علامة المصحف الحقيقية', () {
    expect(khatmahProgressOf(null), isNull);
    expect(
      khatmahProgressOf(const QuranBookmark(surah: 1, ayah: 7)),
      closeTo(7 / 6236, 0.001),
    );
    expect(
      khatmahProgressOf(const QuranBookmark(surah: 114, ayah: 6)),
      closeTo(1, 0.001),
    );
  });

  test('رسالة الاحتياطي تعرض سبب فشل التشغيل الأصلي', () {
    const result = AdhanTestResult(
      AdhanTestOutcome.fallback,
      error: 'cache file path: IOException: x',
    );
    expect(result.message, contains('تعذّر التشغيل الأصلي'));
    expect(result.message, contains('IOException'));
    expect(result.message, contains('احتياطيًا'));
  });

  Future<AppController> guestApp() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.setSession(
      const Session(type: SessionType.guest, displayName: 'منيب'),
    );
    return app;
  }

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0, 1024.0]) {
    testWidgets('الرئيسية Gamification متجاوبة بلا فيض عند $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await guestApp();
      await tester.pumpWidget(AdhkarApp(controller: app));
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(WelcomeSplash).evaluate().isNotEmpty) {
        await tester.tap(find.byType(WelcomeSplash));
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(PlayerHud), findsOneWidget);
      expect(find.textContaining('المستوى 1'), findsWidgets);
      // ساعة الصلاة القادمة تبقى في وسط الشاشة تماماً.
      final times = find.textContaining(RegExp(r'^\d{2}:\d{2}$'));
      var biggest = times.hitTestable().first;
      var biggestSize = 0.0;
      for (final element in times.hitTestable().evaluate()) {
        final widget = element.widget as Text;
        final size = widget.style?.fontSize ?? 0;
        if (size > biggestSize) {
          biggestSize = size;
          biggest = find.byWidget(widget);
        }
      }
      final center = tester.getCenter(biggest);
      expect((center.dx - width / 2).abs(), lessThan(2.0));
      // التحديات والمسار أسفل الطية: نمرّر حتى يُبنيا.
      await tester.scrollUntilVisible(
        find.byType(DailyChallengesCard),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(DailyChallengesCard), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(AdhkarPath),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(AdhkarPath), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('زر اللعب وشريط التقدّم والشارات بأهداف لمس سليمة', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        locale: const Locale('ar'),
        home: Scaffold(
          body: ListView(
            children: [
              GameButton(label: 'ابدأ التحدي', onPressed: () => taps++),
              const GameProgressBar(value: 0.6),
              BadgesGrid(badges: gameBadges(sample(streak: 3))),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(GameButton)).height,
      greaterThanOrEqualTo(48),
    );
    await tester.tap(find.byType(GameButton));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    expect(find.byType(BadgeMedal), findsWidgets);
  });

  testWidgets('الوضع الداكن Gamification بلا فيض', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        locale: const Locale('ar'),
        home: Scaffold(
          body: ListView(
            children: [
              PlayerHud(input: sample(streak: 5, completedDays: 5)),
              DailyChallengesCard(
                challenges: dailyChallenges(sample()),
                onOpenTab: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.byType(PlayerHud), findsOneWidget);
  });
}
