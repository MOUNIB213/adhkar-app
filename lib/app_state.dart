/// حالة التطبيق والإعدادات والجلسة — محفوظة محليًا بـshared_preferences.
/// كل الميزات تعمل كاملة بوضع الضيف/المحلي دون أي خادم.
library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'adhkar_data.dart';
import 'features.dart';
import 'location_data.dart';
import 'prayer.dart';
import 'prayer_times_source.dart';
import 'downloads.dart';
import 'recitation.dart';
import 'theme.dart' show MotionPrefs;

enum SessionType { guest, email, google, telegram }

/// مفاتيح تفضيلات مشتركة بين app_state وnotifications وsync.
const String notifyBeforePrefKey = 'adhkar:notifyBefore';
const String notifyAtPrefKey = 'adhkar:notifyAt';
const String adhanAtTimePrefKey = 'adhkar:adhanAtTime';
const String kahfReminderPrefKey = 'adhkar:kahfReminder';
const String adhkarMorningPrefKey = 'adhkar:adhkarMorningReminder';
const String adhkarEveningPrefKey = 'adhkar:adhkarEveningReminder';
const String syncSettingsUpdatedAtKey = 'adhkar:sync:settingsUpdatedAt';
const String syncBookmarkUpdatedAtKey = 'adhkar:sync:bookmarkUpdatedAt';
const String syncLastAtKey = 'adhkar:sync:lastAt';

class Session {
  const Session({
    required this.type,
    required this.displayName,
    this.email,
    this.telegramId,
    this.telegramUsername,
    this.uid,
  });

  final SessionType type;
  final String displayName;
  final String? email;
  final int? telegramId;
  final String? telegramUsername;

  /// معرّف Firebase Auth (إيميل/غوغل فقط) — أساس مزامنة الحساب.
  /// جلسات تيليجرام/الضيف بلا uid وتبقى محلية (انظر sync.dart).
  final String? uid;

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
    'uid': uid,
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
      uid: raw['uid'] as String?,
    );
  }
}

class AppController extends ChangeNotifier {
  AppController(this.prefs, {PrayerTimesFetcher? prayerTimesFetcher})
    : _prayerTimesSync = PrayerTimesSync(prefs, fetcher: prayerTimesFetcher) {
    // تطبيق إعداد تعطيل الحركة المحفوظ على نظام الحركة فورًا.
    MotionPrefs.reduceMotion.value = reduceMotion;
    // v5.2.0: تسجيل القرّاء/الأصوات المنزَّلة من الإنترنت.
    loadDownloadedReciters(prefs);
    loadDownloadedAdhanSounds(prefs);
  }

  final SharedPreferences prefs;
  final PrayerTimesSync _prayerTimesSync;

  static const _kSession = 'adhkar:session';
  static const _kWilaya = 'adhkar:wilaya';
  static const _kCommune = 'adhkar:v510:commune';
  static const _kMethod = 'adhkar:method';
  static const _kAsr = 'adhkar:asr';
  static const _kTheme = 'adhkar:theme';
  static const _kReminders = 'adhkar:remindersEnabled';
  static const _kRemindBefore = 'adhkar:remindBefore';
  static const _kQuranFont = 'adhkar:quran:fontSize';
  static const _kBookmark = 'adhkar:quran:bookmark';
  static const _kTasbih = 'adhkar:tasbih';
  static const _kStreakDays = 'adhkar:streak:days';
  static const _kOffsets = 'adhkar:v2:prayerOffsets';
  static const _kDisabledPrayers = 'adhkar:v2:disabledPrayerNotify';
  static const _kSavedCities = 'adhkar:v2:savedCities';
  static const _kOnboarded = 'adhkar:v2:onboarded';
  // مفاتيح v2.1 الجديدة فقط (لا تُمسّ المفاتيح القائمة).
  static const _kReciter = 'adhkar:v21:reciter';
  static const _kReduceMotion = 'adhkar:v21:reduceMotion';
  static const _kAutoNextSurah = 'adhkar:v21:autoNextSurah';
  static const _kRepeatMode = 'adhkar:v21:repeatMode';
  static const _kLastRecitation = 'adhkar:v21:lastRecitation';

  /// ختم وقت آخر تغيير إعدادات/علامة (ميلي ثانية) لدمج المزامنة
  /// «الأحدث يفوز». صفر يعني لم يتغيّر منذ ما قبل v1.3.0.
  /// تعديل يدوي بالدقائق لكل صلاة (v2، مفتاح جديد فقط).
  Map<String, int> get prayerOffsets {
    try {
      final raw = prefs.getString(_kOffsets);
      if (raw == null) return const {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return const {};
    }
  }

  Future<void> setPrayerOffset(String key, int minutes) async {
    final next = Map<String, int>.from(prayerOffsets);
    if (minutes == 0) {
      next.remove(key);
    } else {
      next[key] = minutes.clamp(-60, 60);
    }
    await prefs.setString(_kOffsets, jsonEncode(next));
    await _stampSettings();
    notifyListeners();
  }

  /// صلوات أوقف المستخدم تنبيهاتها فردياً (v2).
  Set<String> get disabledPrayerNotify =>
      (prefs.getStringList(_kDisabledPrayers) ?? const []).toSet();

  Future<void> setPrayerNotifyEnabled(String key, bool enabled) async {
    final next = disabledPrayerNotify;
    enabled ? next.remove(key) : next.add(key);
    await prefs.setStringList(_kDisabledPrayers, next.toList());
    notifyListeners();
  }

  /// مدن/ولايات محفوظة للتبديل السريع ووضع السفر (رموز ولايات).
  List<int> get savedCities => (prefs.getStringList(_kSavedCities) ?? const [])
      .map(int.tryParse)
      .whereType<int>()
      .toList();

  Future<void> toggleSavedCity(int code) async {
    final next = savedCities;
    next.contains(code) ? next.remove(code) : next.add(code);
    await prefs.setStringList(_kSavedCities, next.map((e) => '$e').toList());
    notifyListeners();
  }

  bool get onboarded => prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded() async {
    await prefs.setBool(_kOnboarded, true);
    notifyListeners();
  }

  /// هل توجد إعدادات سابقة؟ (مستخدم حالي لا يرى Onboarding)
  bool get hasExistingSettings =>
      prefs.containsKey(_kWilaya) || prefs.containsKey(_kSession);

  int get settingsUpdatedAt => prefs.getInt(syncSettingsUpdatedAtKey) ?? 0;
  int get bookmarkUpdatedAt => prefs.getInt(syncBookmarkUpdatedAtKey) ?? 0;

  Future<void> _stampSettings() => prefs.setInt(
    syncSettingsUpdatedAtKey,
    DateTime.now().millisecondsSinceEpoch,
  );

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
    // بلدية من ولاية أخرى لا تبقى مختارة بعد تغيير الولاية.
    if (commune != null && commune!.wilayaCode != code) {
      await prefs.remove(_kCommune);
    }
    await _stampSettings();
    notifyListeners();
  }

  // ---- الموقع بمرحلتين: ولاية ثم بلدية (v5.1.0) ----

  /// كتالوج البلديات المحمّل من الأصل (يُحمّل عند الإقلاع).
  List<Commune> _communes = const [];
  List<Commune> get communes => _communes;
  bool get communesLoaded => _communes.isNotEmpty;

  Future<void> loadCommuneCatalog({
    Future<String> Function(String path)? loader,
  }) async {
    try {
      _communes = await loadCommunes(loader: loader);
      notifyListeners();
    } catch (_) {
      // أصل مفقود/تالف: يبقى الاختيار على عاصمة الولاية دون كسر.
    }
  }

  /// البلدية المختارة (محفوظة بإحداثياتها فتعمل قبل تحميل الكتالوج)،
  /// أو null لمن بقي على عاصمة ولايته كما كان قبل v5.1.0.
  Commune? get commune {
    final raw = prefs.getString(_kCommune);
    if (raw == null) return null;
    try {
      final parsed = Commune.fromJson(jsonDecode(raw));
      if (parsed == null || parsed.wilayaCode != wilaya.code) return null;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  Future<void> setCommune(Commune? value) async {
    if (value == null) {
      await prefs.remove(_kCommune);
    } else {
      await prefs.setInt(_kWilaya, value.wilayaCode);
      await prefs.setString(_kCommune, jsonEncode(value.toJson()));
    }
    await _stampSettings();
    notifyListeners();
  }

  /// نقطة الموقع الواحدة لكل التطبيق (مواقيت/أذان/تذكيرات/قبلة):
  /// إحداثيات البلدية إن اختيرت، وإلا عاصمة الولاية كما كانت.
  Wilaya get place {
    final selected = commune;
    if (selected == null) return wilaya;
    return Wilaya(
      wilaya.code,
      '${selected.name}، ${wilaya.name}',
      selected.lat,
      selected.lng,
    );
  }

  /// اسم قصير للعرض: البلدية أو الولاية.
  String get placeShortName => commune?.name ?? wilaya.name;

  // ---- مواقيت محدّثة عند الاتصال (AlAdhan) + حساب محلي ----

  PrayerTimesCache? get prayerTimesCache => _prayerTimesSync.cache;

  /// هل مواقيت اليوم من كاش الشبكة الصالح؟
  bool get prayerTimesFromNetwork {
    if (method != 'Algeria') return false;
    final now = DateTime.now();
    return prayerTimesCache?.dayTimes(
          DateTime(now.year, now.month, now.day),
          lat: place.lat,
          lng: place.lng,
          asrFactor: asrFactor,
          now: now,
        ) !=
        null;
  }

  /// سطر شفافية المصدر للواجهة.
  String get prayerTimesSourceLabel {
    final cache = prayerTimesCache;
    if (prayerTimesFromNetwork && cache != null) {
      final at = cache.fetchedAt;
      String two(int v) => v.toString().padLeft(2, '0');
      return 'محدّثة من AlAdhan (طريقة الجزائر) + احتياط المساجد، '
          'آخر تحديث: ${at.day}/${at.month}/${at.year} '
          '${two(at.hour)}:${two(at.minute)}';
    }
    return 'حساب محلي معاير';
  }

  /// أحداث يوم بالمصدر المحلول (كاش الشبكة ثم الحساب المحلي).
  List<PrayerEvent> prayerEvents(DateTime date, {DateTime? now}) =>
      resolvedPrayerEventsForDay(
        date: date,
        place: place,
        method: method,
        asrFactor: asrFactor,
        offsetsMinutes: prayerOffsets,
        cache: prayerTimesCache,
        now: now,
      );

  PrayerEvent nextPrayer(DateTime now) => resolvedNextPrayerEvent(
    now: now,
    place: place,
    method: method,
    asrFactor: asrFactor,
    offsetsMinutes: prayerOffsets,
    cache: prayerTimesCache,
  );

  /// تحديث المواقيت عند توفر إنترنت (عند الفتح/تغيير البلدية).
  /// صامت عند الفشل؛ يرجع true إن حُدّث الكاش فعلاً.
  Future<bool> refreshPrayerTimes({bool force = false, DateTime? now}) async {
    if (method != 'Algeria') return false;
    final updated = await _prayerTimesSync.refreshIfNeeded(
      lat: place.lat,
      lng: place.lng,
      asrFactor: asrFactor,
      force: force,
      now: now,
    );
    if (updated) notifyListeners();
    return updated;
  }

  /// الافتراضي طريقة الجزائر؛ من اختار طريقة أخرى صراحة يبقى اختياره،
  /// وتعديلاته اليدوية بالدقائق تعمل فوق أي طريقة كما هي.
  String get method => prefs.getString(_kMethod) ?? 'Algeria';
  Future<void> setMethod(String value) async {
    await prefs.setString(_kMethod, value);
    await _stampSettings();
    notifyListeners();
  }

  int get asrFactor => prefs.getInt(_kAsr) ?? 1;
  Future<void> setAsrFactor(int value) async {
    await prefs.setInt(_kAsr, value);
    await _stampSettings();
    notifyListeners();
  }

  /// الافتراضي عند أول تشغيل/غياب اختيار محفوظ: النهاري.
  /// اختيار المستخدم (نهاري/ليلي/حسب النظام) يُحفظ ولا يُفرض عليه تغيير.
  ThemeMode get themeMode => switch (prefs.getString(_kTheme)) {
    'dark' => ThemeMode.dark,
    'system' => ThemeMode.system,
    _ => ThemeMode.light,
  };
  Future<void> setThemeMode(ThemeMode mode) async {
    await prefs.setString(_kTheme, mode.name);
    await _stampSettings();
    notifyListeners();
  }

  // ---- v2.1: القارئ والتلاوة والحركة ----

  /// القارئ المختار (يبقى بعد إعادة التشغيل؛ الافتراضي العفاسي).
  Reciter get reciter => reciterByEdition(prefs.getString(_kReciter));
  Future<void> setReciter(Reciter value) async {
    await prefs.setString(_kReciter, value.edition);
    notifyListeners();
  }

  /// تعطيل الحركات والأنيميشن داخل التطبيق (فوق Reduce Motion).
  bool get reduceMotion => prefs.getBool(_kReduceMotion) ?? false;
  Future<void> setReduceMotion(bool value) async {
    await prefs.setBool(_kReduceMotion, value);
    MotionPrefs.reduceMotion.value = value;
    notifyListeners();
  }

  /// تشغيل السورة التالية تلقائيًا عند نهاية السورة.
  bool get autoNextSurah => prefs.getBool(_kAutoNextSurah) ?? false;
  Future<void> setAutoNextSurah(bool value) async {
    await prefs.setBool(_kAutoNextSurah, value);
    notifyListeners();
  }

  /// وضع تكرار التلاوة: بلا/آية/سورة.
  RecitationRepeat get repeatMode =>
      recitationRepeatFromName(prefs.getString(_kRepeatMode));
  Future<void> setRepeatMode(RecitationRepeat value) async {
    await prefs.setString(_kRepeatMode, value.name);
    notifyListeners();
  }

  /// آخر موضع تلاوة (سورة:آية) — مستقل عن علامة القراءة.
  QuranBookmark? get lastRecitation {
    final raw = prefs.getString(_kLastRecitation);
    if (raw == null) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final surah = int.tryParse(parts[0]);
    final ayah = int.tryParse(parts[1]);
    if (surah == null || ayah == null) return null;
    if (surah < 1 || surah > 114 || ayah < 1) return null;
    return QuranBookmark(surah: surah, ayah: ayah);
  }

  Future<void> saveLastRecitation(int surah, int ayah) async {
    await prefs.setString(_kLastRecitation, '$surah:$ayah');
    notifyListeners();
  }

  bool get remindersEnabled => prefs.getBool(_kReminders) ?? true;
  Future<void> setRemindersEnabled(bool value) async {
    await prefs.setBool(_kReminders, value);
    await _stampSettings();
    notifyListeners();
  }

  int get remindBefore => prefs.getInt(_kRemindBefore) ?? 10;
  Future<void> setRemindBefore(int value) async {
    await prefs.setInt(_kRemindBefore, value);
    await _stampSettings();
    notifyListeners();
  }

  double get quranFontSize =>
      (prefs.getDouble(_kQuranFont) ?? 28).clamp(20, 40);
  Future<void> setQuranFontSize(double value) async {
    await prefs.setDouble(_kQuranFont, value.clamp(20, 40));
    await _stampSettings();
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
    await prefs.setInt(
      syncBookmarkUpdatedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    notifyListeners();
  }

  // ---- لقطة المزامنة (v1.3.0، انظر sync.dart) ----

  /// لقطة قابلة للحفظ في Firestore `users/{uid}`: تقدّم أذكار اليوم،
  /// أيام السلسلة، الإعدادات، علامة المصحف، وأختام الأحدث-يفوز.
  Map<String, Object?> syncSnapshot({DateTime? now}) {
    final today = now ?? DateTime.now();
    return {
      'progress': {
        for (final section in adhkarSections)
          section.key: {
            'date': streakDayKey(today),
            'remaining': remainingFor(section, day: today),
          },
      },
      'streakDays':
          (prefs.getStringList(_kStreakDays) ?? const <String>[]).toList()
            ..sort(),
      'settings': {
        'wilaya': wilaya.code,
        'commune': commune?.toJson(),
        'method': method,
        'asr': asrFactor,
        'theme': themeMode.name,
        'reminders': remindersEnabled,
        'remindBefore': remindBefore,
        'quranFont': quranFontSize,
        'notifyBefore': prefs.getBool(notifyBeforePrefKey) ?? true,
        'notifyAt': prefs.getBool(notifyAtPrefKey) ?? true,
        'adhanAtTime': prefs.getBool(adhanAtTimePrefKey) ?? true,
        'adhanSound': prefs.getString('adhkar:adhan:sound') ?? 'beautiful',
        'adhanPrayers': {
          for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
            k: prefs.getBool('adhkar:adhan:prayer:$k') ?? true,
        },
        'kahf': prefs.getBool(kahfReminderPrefKey) ?? true,
        'adhkarMorning': prefs.getBool(adhkarMorningPrefKey) ?? true,
        'adhkarEvening': prefs.getBool(adhkarEveningPrefKey) ?? true,
      },
      'settingsUpdatedAt': settingsUpdatedAt,
      'bookmark': bookmark?.toJson(),
      'bookmarkUpdatedAt': bookmarkUpdatedAt,
    };
  }

  /// تطبيق لقطة مدموجة على التفضيلات المحلية دون إعادة ختم الأوقات
  /// (الأختام تأتي من اللقطة نفسها كي لا يبدو المدموج أحدث زورًا).
  Future<void> applySyncSnapshot(Map<String, Object?> snapshot) async {
    final progress = snapshot['progress'];
    if (progress is Map) {
      for (final section in adhkarSections) {
        final entry = progress[section.key];
        if (entry is! Map) continue;
        final date = parseStreakDayKey('${entry['date']}');
        final remaining = entry['remaining'];
        if (date == null || remaining is! List) continue;
        if (remaining.length != section.items.length) continue;
        await prefs.setString(
          _progressKey(section.key, date),
          jsonEncode([
            for (var i = 0; i < remaining.length; i++)
              (remaining[i] as num).toInt().clamp(0, section.items[i].count),
          ]),
        );
      }
    }
    final streak = snapshot['streakDays'];
    if (streak is List) {
      final days = <String>{
        for (final d in streak)
          if (parseStreakDayKey('$d') != null) '$d',
      }.toList()..sort();
      await prefs.setStringList(_kStreakDays, days);
    }
    final settings = snapshot['settings'];
    if (settings is Map) {
      int? asInt(String k) => (settings[k] as num?)?.toInt();
      bool? asBool(String k) =>
          settings[k] is bool ? settings[k] as bool : null;
      if (asInt('wilaya') != null) {
        await prefs.setInt(_kWilaya, asInt('wilaya')!);
      }
      if (settings.containsKey('commune')) {
        final syncedCommune = Commune.fromJson(settings['commune']);
        if (syncedCommune != null && syncedCommune.wilayaCode == wilaya.code) {
          await prefs.setString(_kCommune, jsonEncode(syncedCommune.toJson()));
        } else {
          await prefs.remove(_kCommune);
        }
      }
      if (settings['method'] is String) {
        await prefs.setString(_kMethod, settings['method'] as String);
      }
      if (asInt('asr') != null) await prefs.setInt(_kAsr, asInt('asr')!);
      if (settings['theme'] is String) {
        await prefs.setString(_kTheme, settings['theme'] as String);
      }
      if (asBool('reminders') != null) {
        await prefs.setBool(_kReminders, asBool('reminders')!);
      }
      if (asInt('remindBefore') != null) {
        await prefs.setInt(_kRemindBefore, asInt('remindBefore')!);
      }
      if (settings['quranFont'] is num) {
        await prefs.setDouble(
          _kQuranFont,
          (settings['quranFont'] as num).toDouble().clamp(20, 40),
        );
      }
      const toggleKeys = {
        'notifyBefore': notifyBeforePrefKey,
        'notifyAt': notifyAtPrefKey,
        'adhanAtTime': adhanAtTimePrefKey,
        'kahf': kahfReminderPrefKey,
        'adhkarMorning': adhkarMorningPrefKey,
        'adhkarEvening': adhkarEveningPrefKey,
      };
      for (final e in toggleKeys.entries) {
        if (asBool(e.key) != null) await prefs.setBool(e.value, asBool(e.key)!);
      }
      if (settings['adhanSound'] is String) {
        await prefs.setString(
          'adhkar:adhan:sound',
          settings['adhanSound'] as String,
        );
      }
      final adhanPrayers = settings['adhanPrayers'];
      if (adhanPrayers is Map) {
        for (final k in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha']) {
          if (adhanPrayers[k] is bool) {
            await prefs.setBool(
              'adhkar:adhan:prayer:$k',
              adhanPrayers[k] as bool,
            );
          }
        }
      }
    }
    final settingsAt = (snapshot['settingsUpdatedAt'] as num?)?.toInt();
    if (settingsAt != null) {
      await prefs.setInt(syncSettingsUpdatedAtKey, settingsAt);
    }
    final mark = QuranBookmark.fromJson(snapshot['bookmark']);
    if (mark != null) {
      await prefs.setString(_kBookmark, jsonEncode(mark.toJson()));
    }
    final bookmarkAt = (snapshot['bookmarkUpdatedAt'] as num?)?.toInt();
    if (bookmarkAt != null) {
      await prefs.setInt(syncBookmarkUpdatedAtKey, bookmarkAt);
    }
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
