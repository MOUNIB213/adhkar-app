/// حالة التطبيق والإعدادات والجلسة — محفوظة محليًا بـshared_preferences.
/// كل الميزات تعمل كاملة بوضع الضيف/المحلي دون أي خادم.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhkar_data.dart';
import 'features.dart';
import 'prayer.dart';

enum SessionType { guest, email, google, telegram }

class Session {
  const Session({
    required this.type,
    required this.displayName,
    this.email,
    this.telegramId,
    this.telegramUsername,
  });

  final SessionType type;
  final String displayName;
  final String? email;
  final int? telegramId;
  final String? telegramUsername;

  String get typeLabel => switch (type) {
    SessionType.guest => 'ضيف',
    SessionType.email => 'إيميل',
    SessionType.google => 'غوغل',
    SessionType.telegram => 'تيليجرام',
  };

  Map<String, Object?> toJson() => {
    'type': type.name,
    'displayName': displayName,
    'email': email,
    'telegramId': telegramId,
    'telegramUsername': telegramUsername,
  };

  static Session? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final typeName = raw['type'];
    final type = SessionType.values.where((t) => t.name == typeName);
    if (type.isEmpty) return null;
    return Session(
      type: type.first,
      displayName: (raw['displayName'] as String?) ?? 'ضيف',
      email: raw['email'] as String?,
      telegramId: (raw['telegramId'] as num?)?.toInt(),
      telegramUsername: raw['telegramUsername'] as String?,
    );
  }
}

class AppController extends ChangeNotifier {
  AppController(this.prefs);

  final SharedPreferences prefs;

  static const _kSession = 'adhkar:session';
  static const _kWilaya = 'adhkar:wilaya';
  static const _kMethod = 'adhkar:method';
  static const _kAsr = 'adhkar:asr';
  static const _kTheme = 'adhkar:theme';
  static const _kReminders = 'adhkar:remindersEnabled';
  static const _kRemindBefore = 'adhkar:remindBefore';
  static const _kQuranFont = 'adhkar:quran:fontSize';
  static const _kBookmark = 'adhkar:quran:bookmark';
  static const _kTasbih = 'adhkar:tasbih';
  static const _kStreakDays = 'adhkar:streak:days';

  Session? get session {
    final raw = prefs.getString(_kSession);
    if (raw == null) return null;
    try {
      return Session.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  bool get isLoggedIn => session != null;

  Future<void> setSession(Session? value) async {
    if (value == null) {
      await prefs.remove(_kSession);
    } else {
      await prefs.setString(_kSession, jsonEncode(value.toJson()));
    }
    notifyListeners();
  }

  Wilaya get wilaya => wilayaByCode(prefs.getInt(_kWilaya) ?? 16);
  Future<void> setWilaya(int code) async {
    await prefs.setInt(_kWilaya, code);
    notifyListeners();
  }

  String get method => prefs.getString(_kMethod) ?? 'MWL';
  Future<void> setMethod(String value) async {
    await prefs.setString(_kMethod, value);
    notifyListeners();
  }

  int get asrFactor => prefs.getInt(_kAsr) ?? 1;
  Future<void> setAsrFactor(int value) async {
    await prefs.setInt(_kAsr, value);
    notifyListeners();
  }

  ThemeMode get themeMode => switch (prefs.getString(_kTheme)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  Future<void> setThemeMode(ThemeMode mode) async {
    await prefs.setString(_kTheme, mode.name);
    notifyListeners();
  }

  bool get remindersEnabled => prefs.getBool(_kReminders) ?? true;
  Future<void> setRemindersEnabled(bool value) async {
    await prefs.setBool(_kReminders, value);
    notifyListeners();
  }

  int get remindBefore => prefs.getInt(_kRemindBefore) ?? 10;
  Future<void> setRemindBefore(int value) async {
    await prefs.setInt(_kRemindBefore, value);
    notifyListeners();
  }

  double get quranFontSize =>
      (prefs.getDouble(_kQuranFont) ?? 28).clamp(20, 40);
  Future<void> setQuranFontSize(double value) async {
    await prefs.setDouble(_kQuranFont, value.clamp(20, 40));
    notifyListeners();
  }

  // ---- تقدّم الأذكار اليومي (يُصفَّر تلقائيًا كل يوم جديد) ----

  String _progressKey(String sectionKey, DateTime day) =>
      'adhkar:progress:${day.year}-${day.month}-${day.day}:$sectionKey';

  /// المتبقّي لكل ذكر في القسم اليوم.
  List<int> remainingFor(AdhkarSection section, {DateTime? day}) {
    final raw = prefs.getString(
      _progressKey(section.key, day ?? DateTime.now()),
    );
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List).cast<num>();
        if (list.length == section.items.length) {
          return [
            for (var i = 0; i < list.length; i++)
              list[i].toInt().clamp(0, section.items[i].count),
          ];
        }
      } catch (_) {
        // بيانات تالفة: نبدأ من جديد.
      }
    }
    return [for (final item in section.items) item.count];
  }

  Future<void> saveRemaining(AdhkarSection section, List<int> remaining) async {
    await prefs.setString(
      _progressKey(section.key, DateTime.now()),
      jsonEncode(remaining),
    );
    await _recordStreakIfDayComplete();
    notifyListeners();
  }

  Future<void> resetSection(AdhkarSection section) =>
      saveRemaining(section, [for (final i in section.items) i.count]);

  /// نسبة إنجاز قسم اليوم 0..1.
  double sectionProgress(AdhkarSection section) =>
      sectionProgressForDay(section, DateTime.now());

  /// نسبة إنجاز قسم في يوم معيّن 0..1 (من مفاتيح التقدّم المحفوظة).
  double sectionProgressForDay(AdhkarSection section, DateTime day) {
    final remaining = remainingFor(section, day: day);
    final done = section.totalCount - remaining.fold(0, (a, b) => a + b);
    return section.totalCount == 0 ? 0 : done / section.totalCount;
  }

  // ---- سلسلة الأيام: يوم مكتمل = الصباح والمساء 100٪ ----

  /// الأيام المكتملة المحفوظة (yyyy-mm-dd).
  Set<DateTime> get completedDays {
    final raw = prefs.getStringList(_kStreakDays) ?? const <String>[];
    return {
      for (final key in raw)
        if (parseStreakDayKey(key) != null) parseStreakDayKey(key)!,
    };
  }

  /// طول السلسلة الحالية (تنتهي اليوم أو أمس).
  int get streakCount => computeStreak(completedDays, DateTime.now());

  /// آخر 7 أيام من الأقدم إلى اليوم: هل اكتمل كل يوم؟
  List<bool> get last7Days => weekDots(completedDays, DateTime.now());

  /// هل اكتمل اليوم (الصباح والمساء معًا)؟
  bool get todayComplete => completedDays.contains(dateOnly(DateTime.now()));

  Future<void> _recordStreakIfDayComplete() async {
    final morning = adhkarSectionByKey('morning');
    final evening = adhkarSectionByKey('evening');
    final complete =
        sectionProgress(morning) >= 1 && sectionProgress(evening) >= 1;
    if (!complete) return;
    final todayKey = streakDayKey(DateTime.now());
    final days = prefs.getStringList(_kStreakDays) ?? <String>[];
    if (days.contains(todayKey)) return;
    days.add(todayKey);
    days.sort();
    await prefs.setStringList(_kStreakDays, days);
  }

  // ---- المسبحة ----

  TasbihState get tasbih {
    final raw = prefs.getString(_kTasbih);
    if (raw != null) {
      try {
        return TasbihState.fromJson(jsonDecode(raw));
      } catch (_) {}
    }
    return const TasbihState();
  }

  Future<void> saveTasbih(TasbihState value) async {
    await prefs.setString(_kTasbih, jsonEncode(value.toJson()));
    notifyListeners();
  }

  // ---- علامة المصحف ----

  QuranBookmark? get bookmark {
    final raw = prefs.getString(_kBookmark);
    if (raw == null) return null;
    try {
      return QuranBookmark.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBookmark(QuranBookmark value) async {
    await prefs.setString(_kBookmark, jsonEncode(value.toJson()));
    notifyListeners();
  }
}

/// حالة المسبحة: 33/33/33 مع المجاميع والدورات.
class TasbihState {
  const TasbihState({
    this.phraseIndex = 0,
    this.count = 0,
    this.cycles = 0,
    this.total = 0,
  });

  static const phrases = [
    'سُبْحَانَ ٱللَّٰهِ',
    'ٱلْحَمْدُ لِلَّٰهِ',
    'ٱللَّٰهُ أَكْبَرُ',
  ];
  static const target = 33;

  final int phraseIndex;
  final int count;
  final int cycles;
  final int total;

  String get phrase => phrases[phraseIndex.clamp(0, phrases.length - 1)];

  /// ضغطة واحدة: عند بلوغ 33 تنتقل للعبارة التالية، وبعد الثالثة دورة جديدة.
  TasbihState tap() {
    var nextPhrase = phraseIndex;
    var nextCount = count + 1;
    var nextCycles = cycles;
    if (nextCount >= target) {
      nextCount = 0;
      nextPhrase = phraseIndex + 1;
      if (nextPhrase >= phrases.length) {
        nextPhrase = 0;
        nextCycles = cycles + 1;
      }
    }
    return TasbihState(
      phraseIndex: nextPhrase,
      count: nextCount,
      cycles: nextCycles,
      total: total + 1,
    );
  }

  Map<String, Object?> toJson() => {
    'phraseIndex': phraseIndex,
    'count': count,
    'cycles': cycles,
    'total': total,
  };

  static TasbihState fromJson(Object? raw) {
    if (raw is! Map) return const TasbihState();
    int read(String k) => (raw[k] as num?)?.toInt() ?? 0;
    return TasbihState(
      phraseIndex: read('phraseIndex').clamp(0, 2),
      count: read('count').clamp(0, target - 1),
      cycles: read('cycles'),
      total: read('total'),
    );
  }
}

class QuranBookmark {
  const QuranBookmark({required this.surah, required this.ayah});
  final int surah;
  final int ayah;

  Map<String, Object?> toJson() => {'surah': surah, 'ayah': ayah};

  static QuranBookmark? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final surah = (raw['surah'] as num?)?.toInt();
    final ayah = (raw['ayah'] as num?)?.toInt();
    if (surah == null || ayah == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    return QuranBookmark(surah: surah, ayah: ayah);
  }
}

/// وصول سريع للمتحكم من الشجرة.
class AppScope extends InheritedNotifier<AppController> {
  const AppScope({
    super.key,
    required AppController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope غير موجود في الشجرة');
    return scope!.notifier!;
  }
}
