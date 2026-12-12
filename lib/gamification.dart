/// منطق Gamification «ذكر» v5.0 — نقاط ومستويات وشارات وتحديات
/// مشتقة حصراً من بيانات المستخدم الفعلية المحفوظة على الجهاز:
/// أيام مكتملة (صباح+مساء)، سلسلة الأيام، تقدّم أقسام اليوم،
/// المسبحة (مجموع ودورات)، علامة المصحف (تقدّم الختمة)، المفضلة.
/// لا أرقام وهمية ولا عملات مشتراة؛ النقاط مرآة للمواظبة فقط.
library;

import 'adhkar_data.dart';
import 'adhkar_extra_data.dart';
import 'app_state.dart';
import 'quran_data.dart';

/// لقطة بيانات حقيقية تُحسب منها عناصر اللعب.
class GameInput {
  const GameInput({
    required this.streak,
    required this.completedDays,
    required this.todayComplete,
    required this.sectionProgress,
    required this.tasbihTotal,
    required this.tasbihCycles,
    required this.tasbihCycleProgress,
    required this.khatmahProgress,
    required this.favoritesCount,
  });

  final int streak;
  final int completedDays;
  final bool todayComplete;

  /// تقدّم كل قسم اليوم بمفتاحه (0..1).
  final Map<String, double> sectionProgress;
  final int tasbihTotal;
  final int tasbihCycles;

  /// تقدّم الدورة الحالية في المسبحة (0..1) من 99.
  final double tasbihCycleProgress;

  /// تقدّم الختمة من علامة المصحف (0..1)، أو null بلا علامة.
  final double? khatmahProgress;
  final int favoritesCount;

  double progressOf(String key) => (sectionProgress[key] ?? 0).clamp(0, 1);
  int get sectionsDoneToday =>
      sectionProgress.values.where((v) => v >= 1).length;

  /// نجوم اليوم 0..3: الصباح، المساء، أذكار بعد الصلاة.
  int get starsToday => [
    progressOf('morning') >= 1,
    progressOf('evening') >= 1,
    progressOf('afterPrayer') >= 1,
  ].where((v) => v).length;
}

/// تقدّم الختمة من علامة المصحف (آيات متراكمة / مجموع الآيات).
double? khatmahProgressOf(QuranBookmark? bookmark) {
  if (bookmark == null) return null;
  var done = 0;
  var total = 0;
  for (final s in surahs) {
    total += s.ayahCount;
    if (s.number < bookmark.surah) done += s.ayahCount;
  }
  final current = surahs[bookmark.surah - 1];
  done += bookmark.ayah.clamp(0, current.ayahCount);
  return total == 0 ? null : (done / total).clamp(0.0, 1.0);
}

/// بناء اللقطة من حالة التطبيق الفعلية.
GameInput gameInputFrom(AppController app) {
  final tasbih = app.tasbih;
  final favorites = app.prefs.getStringList('adhkar:v2:favorites')?.length ?? 0;
  return GameInput(
    streak: app.streakCount,
    completedDays: app.completedDays.length,
    todayComplete: app.todayComplete,
    sectionProgress: {
      for (final s in allAdhkarSections) s.key: app.sectionProgress(s),
    },
    tasbihTotal: tasbih.total,
    tasbihCycles: tasbih.cycles,
    tasbihCycleProgress:
        (tasbih.phraseIndex * TasbihState.target + tasbih.count) /
        (TasbihState.target * TasbihState.phrases.length),
    khatmahProgress: khatmahProgressOf(app.bookmark),
    favoritesCount: favorites,
  );
}

/// نقاط المواظبة: يوم مكتمل 100، قسم مكتمل اليوم 25،
/// دورة مسبحة 50، وتقدّم الختمة حتى 500. كلها من بيانات فعلية.
int gamePoints(GameInput input) =>
    input.completedDays * 100 +
    input.sectionsDoneToday * 25 +
    input.tasbihCycles * 50 +
    ((input.khatmahProgress ?? 0) * 500).round();

/// مستويات لطيفة بأسماء مشجعة، عتباتها نقاط متراكمة.
const List<(int, String)> gameLevels = [
  (0, 'خطوة أولى'),
  (150, 'مواظب'),
  (400, 'محافظ'),
  (800, 'مثابر'),
  (1400, 'راسخ'),
  (2200, 'متقدّم'),
  (3200, 'صاحب ورد'),
  (4500, 'نور الطريق'),
  (6000, 'ثابت القلب'),
  (8000, 'أهل الذكر'),
  (10500, 'منارة الذكر'),
];

class GameLevel {
  const GameLevel({
    required this.level,
    required this.title,
    required this.points,
    required this.levelStart,
    required this.nextAt,
  });

  /// رقم المستوى بدءاً من 1.
  final int level;
  final String title;
  final int points;
  final int levelStart;

  /// نقاط المستوى التالي، أو null في أعلى مستوى.
  final int? nextAt;

  double get progress {
    final next = nextAt;
    if (next == null || next <= levelStart) return 1;
    return ((points - levelStart) / (next - levelStart)).clamp(0.0, 1.0);
  }

  int get pointsToNext =>
      nextAt == null ? 0 : (nextAt! - points).clamp(0, 1 << 30);
}

GameLevel gameLevelFor(int points) {
  var index = 0;
  for (var i = 0; i < gameLevels.length; i++) {
    if (points >= gameLevels[i].$1) index = i;
  }
  return GameLevel(
    level: index + 1,
    title: gameLevels[index].$2,
    points: points,
    levelStart: gameLevels[index].$1,
    nextAt: index + 1 < gameLevels.length ? gameLevels[index + 1].$1 : null,
  );
}

/// شارة إنجاز: مفتوحة فعلاً أو مقفلة مع تقدّم نحوها.
class GameBadge {
  const GameBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.iconAsset,
    required this.earned,
    required this.progress,
  });

  final String id;
  final String title;
  final String description;

  /// أيقونة Fluent 3D الحالية.
  final String iconAsset;
  final bool earned;

  /// التقدّم نحو الشارة 0..1 من البيانات الفعلية.
  final double progress;
}

double _toward(num value, num target) =>
    target <= 0 ? 1 : (value / target).clamp(0.0, 1.0);

List<GameBadge> gameBadges(GameInput input) {
  final khatmah = input.khatmahProgress ?? 0;
  GameBadge badge(
    String id,
    String title,
    String desc,
    String icon,
    bool earned,
    double progress,
  ) => GameBadge(
    id: id,
    title: title,
    description: desc,
    iconAsset: icon,
    earned: earned,
    progress: earned ? 1 : progress.clamp(0.0, 1.0),
  );
  return [
    badge(
      'first-day',
      'أول يوم مكتمل',
      'أكمل أذكار الصباح والمساء في يوم واحد',
      'assets/icons/sunrise.png',
      input.completedDays >= 1,
      _toward(
        (input.progressOf('morning') + input.progressOf('evening')) / 2,
        1,
      ),
    ),
    badge(
      'streak-3',
      'سلسلة 3 أيام',
      'واظب على الصباح والمساء 3 أيام متتالية',
      'assets/icons/heart.png',
      input.streak >= 3,
      _toward(input.streak, 3),
    ),
    badge(
      'streak-7',
      'أسبوع كامل',
      'سلسلة 7 أيام متتالية',
      'assets/icons/calendar.png',
      input.streak >= 7,
      _toward(input.streak, 7),
    ),
    badge(
      'streak-30',
      'شهر المواظبة',
      'سلسلة 30 يوماً متتالية',
      'assets/icons/crescent.png',
      input.streak >= 30,
      _toward(input.streak, 30),
    ),
    badge(
      'days-100',
      'مئة يوم نور',
      '100 يوم مكتمل (صباح ومساء)',
      'assets/icons/sparkles.png',
      input.completedDays >= 100,
      _toward(input.completedDays, 100),
    ),
    badge(
      'tasbih-cycle',
      'أول دورة مسبحة',
      'أتمّ 33/33/33 مرة كاملة',
      'assets/icons/tasbih.png',
      input.tasbihCycles >= 1,
      input.tasbihCycleProgress,
    ),
    badge(
      'tasbih-10',
      'عشر دورات',
      '10 دورات مسبحة كاملة',
      'assets/icons/tasbih.png',
      input.tasbihCycles >= 10,
      _toward(input.tasbihCycles, 10),
    ),
    badge(
      'tasbih-1000',
      'ألف تسبيحة',
      'بلغ مجموع مسبحتك 1000',
      'assets/icons/check.png',
      input.tasbihTotal >= 1000,
      _toward(input.tasbihTotal, 1000),
    ),
    badge(
      'khatmah-quarter',
      'ربع الختمة',
      'تقدّم علامة مصحفك إلى ربع القرآن',
      'assets/icons/book.png',
      khatmah >= 0.25,
      _toward(khatmah, 0.25),
    ),
    badge(
      'khatmah-half',
      'نصف الختمة',
      'تقدّم علامة مصحفك إلى نصف القرآن',
      'assets/icons/book.png',
      khatmah >= 0.5,
      _toward(khatmah, 0.5),
    ),
    badge(
      'khatmah-full',
      'ختمة كاملة',
      'أوصل علامة مصحفك إلى آخر القرآن',
      'assets/icons/mosque.png',
      khatmah >= 0.999,
      khatmah,
    ),
    badge(
      'today-morning',
      'صباح اليوم',
      'أكمل أذكار الصباح اليوم',
      'assets/icons/sun.png',
      input.progressOf('morning') >= 1,
      input.progressOf('morning'),
    ),
    badge(
      'today-evening',
      'مساء اليوم',
      'أكمل أذكار المساء اليوم',
      'assets/icons/sunset.png',
      input.progressOf('evening') >= 1,
      input.progressOf('evening'),
    ),
    badge(
      'favorites-5',
      'مكتبة القلب',
      'احفظ 5 أذكار في المفضلة',
      'assets/icons/heart.png',
      input.favoritesCount >= 5,
      _toward(input.favoritesCount, 5),
    ),
  ];
}

/// تحدٍّ يومي من ميزة موجودة، بتقدّم حقيقي ونجمة عند الإتمام.
class GameChallenge {
  const GameChallenge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.progress,
    required this.tab,
  });

  final String id;
  final String title;
  final String subtitle;
  final String iconAsset;
  final double progress;

  /// تبويب الوجهة في الهيكل الرئيسي.
  final int tab;

  bool get done => progress >= 1;
}

List<GameChallenge> dailyChallenges(GameInput input) => [
  GameChallenge(
    id: 'morning',
    title: 'أذكار الصباح',
    subtitle: 'أكمل قسم الصباح اليوم',
    iconAsset: 'assets/icons/sunrise.png',
    progress: input.progressOf('morning'),
    tab: 1,
  ),
  GameChallenge(
    id: 'evening',
    title: 'أذكار المساء',
    subtitle: 'أكمل قسم المساء اليوم',
    iconAsset: 'assets/icons/sunset.png',
    progress: input.progressOf('evening'),
    tab: 1,
  ),
  GameChallenge(
    id: 'after-prayer',
    title: 'أذكار بعد الصلاة',
    subtitle: 'أكمل أذكار دبر الصلاة اليوم',
    iconAsset: 'assets/icons/mosque.png',
    progress: input.progressOf('afterPrayer'),
    tab: 1,
  ),
  GameChallenge(
    id: 'tasbih',
    title: 'دورة مسبحة',
    subtitle: 'أتمّ 33/33/33 في المسبحة',
    iconAsset: 'assets/icons/tasbih.png',
    progress: input.tasbihCycles >= 1 && input.tasbihCycleProgress == 0
        ? 1
        : input.tasbihCycleProgress,
    tab: 3,
  ),
];

/// محطة في مسار تقدّم الأذكار (قسم اليوم).
class GamePathStop {
  const GamePathStop({required this.section, required this.progress});
  final AdhkarSection section;
  final double progress;
  bool get done => progress >= 1;
  bool get started => progress > 0;
}

List<GamePathStop> adhkarPath(GameInput input) => [
  for (final section in adhkarSections)
    GamePathStop(section: section, progress: input.progressOf(section.key)),
];
