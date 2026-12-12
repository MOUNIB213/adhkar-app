// منطق نقي لـ v2.0.0 — بلا Flutter وبلا SharedPreferences مباشرة:
// كل دالة تأخذ قيمًا وتعيد قيمًا، لتكون قابلة للاختبار وللاستعمال من أي شاشة.
//
// التحويل الهجري الجدولي (الحسابي/المدني) موجود أصلًا في prayer.dart
// (gregorianToHijri) — يُعاد تصديره هنا ويُبنى فوقه دون تغيير سلوكه.
// ملاحظة: التقويم الجدولي قد يختلف عن رؤية الهلال بيوم أو يومين؛
// لذلك توجد إمكانية التعديل ±يوم (adjustDays) في واجهات هذا الملف.
import 'dart:convert';

import 'prayer.dart' show gregorianToHijri, hijriMonths, prayers;

export 'prayer.dart'
    show gregorianToHijri, hijriMonths, arabicWeekdays, hijriString;

// ---------------------------------------------------------------------------
// التقويم الهجري
// ---------------------------------------------------------------------------

/// تاريخ هجري جدولي (سنة/شهر/يوم) مع مساواة وترتيب.
class HijriDate implements Comparable<HijriDate> {
  const HijriDate(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12),
      assert(day >= 1 && day <= 30);

  final int year;
  final int month; // 1..12
  final int day; // 1..30

  String get monthName => hijriMonths[month - 1];

  /// «20 جمادى الآخرة 1447 هـ»
  String format() => '$day $monthName $year هـ';

  /// من الأيام البيض (13 و14 و15 من كل شهر)؟
  bool get isWhiteDay => day >= 13 && day <= 15;

  bool get isRamadan => month == 9;

  HijriDate addDays(int days) => HijriCalendar.fromGregorian(
    HijriCalendar.toGregorian(this).add(Duration(days: days)),
  );

  @override
  int compareTo(HijriDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  bool operator <(HijriDate other) => compareTo(other) < 0;
  bool operator >(HijriDate other) => compareTo(other) > 0;
  bool operator <=(HijriDate other) => compareTo(other) <= 0;
  bool operator >=(HijriDate other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is HijriDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => 'HijriDate($year-$month-$day)';
}

/// مناسبة هجرية (عيد/موسم) مرتبطة بيوم أو مدى من الأيام.
class HijriOccasion {
  const HijriOccasion(this.key, this.title, {this.note = ''});
  final String key;
  final String title;
  final String note;

  @override
  bool operator ==(Object other) => other is HijriOccasion && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => 'HijriOccasion($key)';
}

/// يوم واحد في شبكة شهر هجري: التاريخ الهجري ومقابله الميلادي ومناسباته.
class HijriMonthDay {
  const HijriMonthDay({
    required this.hijri,
    required this.gregorian,
    required this.occasions,
  });
  final HijriDate hijri;
  final DateTime gregorian;
  final List<HijriOccasion> occasions;
  bool get isWhiteDay => hijri.isWhiteDay;
}

/// تحويلات وحسابات التقويم الهجري الجدولي.
abstract final class HijriCalendar {
  /// أسماء الأشهر الهجرية بالعربية (من prayer.dart).
  static const List<String> monthNames = hijriMonths;

  static String monthName(int month) => hijriMonths[month - 1];

  /// ميلادي ← هجري، مع تعديل اختياري ±يوم لمطابقة الرؤية المحلية.
  /// [adjustDays] يُضاف إلى التاريخ الميلادي قبل التحويل.
  static HijriDate fromGregorian(DateTime date, {int adjustDays = 0}) {
    final d = DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(days: adjustDays));
    final h = gregorianToHijri(d);
    return HijriDate(h.year, h.month, h.day);
  }

  /// هجري ← ميلادي (عكس [fromGregorian] عند adjustDays = 0).
  /// التعديل هنا يُطرح: إن كان المستخدم يضيف +1 عند التحويل إلى هجري،
  /// فاليوم الهجري المعروض يقابل ميلاديًا اليومَ قبله.
  static DateTime toGregorian(HijriDate h, {int adjustDays = 0}) {
    // رقم اليوم اليولياني (JDN) في التقويم الإسلامي المدني،
    // الحقبة 1948440 = 1 محرم 1 هـ.
    final jdn =
        h.day +
        ((29.5 * (h.month - 1)).ceil()) +
        (h.year - 1) * 354 +
        ((3 + 11 * h.year) ~/ 30) +
        1948439;
    // JDN ← ميلادي (Fliegel–Van Flandern).
    final l = jdn + 68569;
    final n = (4 * l) ~/ 146097;
    final l2 = l - ((146097 * n + 3) ~/ 4);
    final i = (4000 * (l2 + 1)) ~/ 1461001;
    final l3 = l2 - ((1461 * i) ~/ 4) + 31;
    final j = (80 * l3) ~/ 2447;
    final day = l3 - ((2447 * j) ~/ 80);
    final l4 = j ~/ 11;
    final month = j + 2 - 12 * l4;
    final year = 100 * (n - 49) + i + l4;
    return DateTime(year, month, day).subtract(Duration(days: adjustDays));
  }

  /// سنة هجرية كبيسة (355 يومًا) في الدورة الجدولية ذات الـ30 سنة.
  static bool isLeapYear(int year) => ((11 * year + 14) % 30) < 11;

  static int daysInYear(int year) => isLeapYear(year) ? 355 : 354;

  /// أيام الشهر الجدولي: الفردي 30 والزوجي 29، وذو الحجة 30 في الكبيسة.
  static int daysInMonth(int year, int month) {
    if (month == 12) return isLeapYear(year) ? 30 : 29;
    return month.isOdd ? 30 : 29;
  }

  /// مناسبات يوم هجري معيّن (قد تكون أكثر من واحدة، كالأيام البيض في رمضان).
  /// ليلة القدر تُذكر ضمن العشر الأواخر دون جزم بيوم بعينه.
  static List<HijriOccasion> occasionsFor(HijriDate h) {
    final out = <HijriOccasion>[];
    if (h.month == 1 && h.day == 1) {
      out.add(const HijriOccasion('newYear', 'رأس السنة الهجرية'));
    }
    if (h.month == 1 && h.day == 10) {
      out.add(const HijriOccasion('ashura', 'يوم عاشوراء'));
    }
    if (h.month == 3 && h.day == 12) {
      out.add(const HijriOccasion('mawlid', 'المولد النبوي'));
    }
    if (h.month == 9 && h.day == 1) {
      out.add(const HijriOccasion('ramadanStart', 'بداية شهر رمضان'));
    }
    if (h.month == 9 && h.day >= 21) {
      out.add(
        const HijriOccasion(
          'lastTenRamadan',
          'العشر الأواخر من رمضان',
          note: 'تُتحرّى فيها ليلة القدر، دون جزم بيوم بعينه.',
        ),
      );
    }
    if (h.month == 10 && h.day == 1) {
      out.add(const HijriOccasion('eidFitr', 'عيد الفطر'));
    }
    if (h.month == 12 && h.day == 9) {
      out.add(const HijriOccasion('arafah', 'يوم عرفة'));
    }
    if (h.month == 12 && h.day == 10) {
      out.add(const HijriOccasion('eidAdha', 'عيد الأضحى'));
    }
    if (h.month == 12 && h.day >= 11 && h.day <= 13) {
      out.add(const HijriOccasion('tashreeq', 'أيام التشريق'));
    }
    if (h.isWhiteDay) {
      out.add(const HijriOccasion('whiteDays', 'الأيام البيض'));
    }
    return out;
  }

  /// شبكة أيام شهر هجري كامل مع مقابلها الميلادي ومناسباتها.
  static List<HijriMonthDay> monthDays(
    int year,
    int month, {
    int adjustDays = 0,
  }) {
    final count = daysInMonth(year, month);
    return [
      for (var d = 1; d <= count; d++)
        HijriMonthDay(
          hijri: HijriDate(year, month, d),
          gregorian: toGregorian(
            HijriDate(year, month, d),
            adjustDays: adjustDays,
          ),
          occasions: occasionsFor(HijriDate(year, month, d)),
        ),
    ];
  }

  /// أول مناسبة قادمة (غير الأيام البيض) ابتداءً من يوم هجري،
  /// مع عدد الأيام المتبقية لها (0 إن كانت اليوم).
  static ({HijriOccasion occasion, HijriDate date, int daysUntil})?
  nextOccasion(HijriDate from, {int searchDays = 400}) {
    for (var i = 0; i <= searchDays; i++) {
      final d = from.addDays(i);
      for (final o in occasionsFor(d)) {
        if (o.key != 'whiteDays') {
          return (occasion: o, date: d, daysUntil: i);
        }
      }
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// تعديل دقائق الصلوات
// ---------------------------------------------------------------------------

/// تعديل يدوي بالدقائق لكل صلاة (موجب = تأخير، سالب = تقديم).
/// المفاتيح هي مفاتيح prayer.dart: fajr/sunrise/dhuhr/asr/maghrib/isha.
class PrayerOffsets {
  PrayerOffsets(Map<String, int> offsets)
    : _offsets = Map.unmodifiable({
        for (final e in offsets.entries)
          if (keys.contains(e.key) && e.value != 0)
            e.key: e.value.clamp(-maxMinutes, maxMinutes),
      });

  const PrayerOffsets.empty() : _offsets = const {};

  static const int maxMinutes = 60;

  /// مفاتيح الصلوات المعروفة (من قائمة prayers في prayer.dart).
  static final List<String> keys = [for (final p in prayers) p.key];

  final Map<String, int> _offsets;

  Map<String, int> get offsets => _offsets;
  bool get isEmpty => _offsets.isEmpty;

  int offsetFor(String key) => _offsets[key] ?? 0;

  /// نسخة جديدة مع تعديل صلاة واحدة (0 يحذف التعديل، ويُقصّ إلى ±60).
  PrayerOffsets withOffset(String key, int minutes) {
    final next = Map<String, int>.of(_offsets);
    if (minutes == 0) {
      next.remove(key);
    } else {
      next[key] = minutes;
    }
    return PrayerOffsets(next);
  }

  /// تطبيق التعديل على وقت.
  DateTime apply(String key, DateTime time) =>
      time.add(Duration(minutes: offsetFor(key)));

  /// تطبيق التعديل على وقت بصيغة ساعات عشرية (كما في prayer.dart).
  double applyToHours(String key, double hours) =>
      hours + offsetFor(key) / 60.0;

  Map<String, int> toJson() => Map.of(_offsets);

  /// فك متسامح: يتجاهل المفاتيح غير المعروفة والقيم غير الرقمية.
  factory PrayerOffsets.fromJson(Object? json) {
    if (json is! Map) return const PrayerOffsets.empty();
    return PrayerOffsets({
      for (final e in json.entries)
        if (e.key is String && e.value is num)
          e.key as String: (e.value as num).round(),
    });
  }

  String encode() => jsonEncode(toJson());

  static PrayerOffsets decode(String? raw) {
    if (raw == null || raw.isEmpty) return const PrayerOffsets.empty();
    try {
      return PrayerOffsets.fromJson(jsonDecode(raw));
    } on FormatException {
      return const PrayerOffsets.empty();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is PrayerOffsets &&
      other._offsets.length == _offsets.length &&
      _offsets.entries.every((e) => other._offsets[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
    _offsets.entries.map((e) => Object.hash(e.key, e.value)),
  );
}

// ---------------------------------------------------------------------------
// المفضلة الموحدة
// ---------------------------------------------------------------------------

enum FavoriteType {
  dhikr('ذكر'),
  ayah('آية'),
  faida('فائدة');

  const FavoriteType(this.label);
  final String label;

  static FavoriteType? fromKey(String? key) {
    for (final t in values) {
      if (t.name == key) return t;
    }
    return null;
  }
}

/// عنصر مفضلة واحد: نوع + معرّف ثابت + عنوان + نص.
class FavoriteItem {
  const FavoriteItem({
    required this.type,
    required this.id,
    required this.title,
    required this.text,
    this.createdAtMillis = 0,
  });

  final FavoriteType type;

  /// معرّف ثابت داخل نوعه، مثل 'morning:0' أو '2:255' للآية.
  final String id;
  final String title;
  final String text;
  final int createdAtMillis;

  /// مفتاح فريد عبر الأنواع.
  String get uniqueKey => '${type.name}:$id';

  Map<String, Object?> toJson() => {
    'type': type.name,
    'id': id,
    'title': title,
    'text': text,
    'createdAt': createdAtMillis,
  };

  static FavoriteItem? fromJson(Object? json) {
    if (json is! Map) return null;
    final type = FavoriteType.fromKey(json['type'] as String?);
    final id = json['id'];
    final text = json['text'];
    if (type == null || id is! String || id.isEmpty || text is! String) {
      return null;
    }
    return FavoriteItem(
      type: type,
      id: id,
      title: json['title'] is String ? json['title'] as String : '',
      text: text,
      createdAtMillis: json['createdAt'] is num
          ? (json['createdAt'] as num).toInt()
          : 0,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FavoriteItem && other.uniqueKey == uniqueKey;

  @override
  int get hashCode => uniqueKey.hashCode;
}

/// مجموعة مفضلة غير قابلة للتعديل في مكانها؛ كل عملية تعيد نسخة جديدة.
class Favorites {
  Favorites(List<FavoriteItem> items)
    : items = List.unmodifiable(_dedupe(items));

  const Favorites.empty() : items = const [];

  final List<FavoriteItem> items;

  static List<FavoriteItem> _dedupe(List<FavoriteItem> items) {
    final seen = <String>{};
    return [
      for (final i in items)
        if (seen.add(i.uniqueKey)) i,
    ];
  }

  bool get isEmpty => items.isEmpty;
  int get length => items.length;

  bool contains(FavoriteType type, String id) =>
      items.any((i) => i.type == type && i.id == id);

  bool containsItem(FavoriteItem item) => contains(item.type, item.id);

  List<FavoriteItem> byType(FavoriteType type) =>
      items.where((i) => i.type == type).toList();

  /// إضافة إن لم يوجد، وإزالة إن وجد. يعيد (المجموعة الجديدة، هل أُضيف).
  (Favorites, bool) toggle(FavoriteItem item) {
    if (containsItem(item)) {
      return (
        Favorites(items.where((i) => i.uniqueKey != item.uniqueKey).toList()),
        false,
      );
    }
    return (Favorites([...items, item]), true);
  }

  Favorites add(FavoriteItem item) =>
      containsItem(item) ? this : Favorites([...items, item]);

  Favorites remove(FavoriteType type, String id) =>
      Favorites(items.where((i) => !(i.type == type && i.id == id)).toList());

  String encode() => jsonEncode([for (final i in items) i.toJson()]);

  /// فك متسامح: العناصر التالفة تُتخطى، والنص التالف يعيد مجموعة فارغة.
  static Favorites decode(String? raw) {
    if (raw == null || raw.isEmpty) return const Favorites.empty();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const Favorites.empty();
      return Favorites([for (final e in decoded) ?FavoriteItem.fromJson(e)]);
    } on FormatException {
      return const Favorites.empty();
    }
  }
}

// ---------------------------------------------------------------------------
// هدف الورد اليومي
// ---------------------------------------------------------------------------

/// هدف ورد يومي (عدد تسبيحات/أذكار) وتقدّم اليوم الحالي.
class WirdGoal {
  const WirdGoal({
    this.dailyTarget = 100,
    this.doneToday = 0,
    this.dateKey = '',
  });

  /// الهدف اليومي؛ 0 أو أقل يعني بلا هدف.
  final int dailyTarget;
  final int doneToday;

  /// مفتاح يوم التقدّم بصيغة yyyy-MM-dd (انظر [dateKeyOf]).
  final String dateKey;

  bool get hasGoal => dailyTarget > 0;
  bool get isComplete => hasGoal && doneToday >= dailyTarget;
  int get remaining =>
      hasGoal ? (dailyTarget - doneToday).clamp(0, dailyTarget) : 0;

  /// نسبة الإنجاز 0..1 (تُقصّ عند 1 حتى لو تجاوز التقدّم الهدف).
  double get progress {
    if (!hasGoal) return 0;
    return (doneToday / dailyTarget).clamp(0.0, 1.0);
  }

  int get percent => (progress * 100).round();

  /// إضافة تقدّم؛ إن تغيّر اليوم بدأ العدّ من الصفر قبل الإضافة.
  WirdGoal addProgress(int amount, {required DateTime today}) {
    final key = dateKeyOf(today);
    final base = key == dateKey ? doneToday : 0;
    return WirdGoal(
      dailyTarget: dailyTarget,
      doneToday: (base + amount).clamp(0, 1 << 31),
      dateKey: key,
    );
  }

  /// تصفير التقدّم إن كان مسجلًا ليوم سابق (يُستدعى عند فتح التطبيق).
  WirdGoal rollover(DateTime today) {
    final key = dateKeyOf(today);
    if (key == dateKey) return this;
    return WirdGoal(dailyTarget: dailyTarget, doneToday: 0, dateKey: key);
  }

  WirdGoal withTarget(int target) => WirdGoal(
    dailyTarget: target.clamp(0, 100000),
    doneToday: doneToday,
    dateKey: dateKey,
  );

  Map<String, Object?> toJson() => {
    'target': dailyTarget,
    'done': doneToday,
    'date': dateKey,
  };

  factory WirdGoal.fromJson(Object? json) {
    if (json is! Map) return const WirdGoal();
    return WirdGoal(
      dailyTarget: json['target'] is num
          ? (json['target'] as num).toInt().clamp(0, 100000)
          : 100,
      doneToday: json['done'] is num
          ? (json['done'] as num).toInt().clamp(0, 1 << 31)
          : 0,
      dateKey: json['date'] is String ? json['date'] as String : '',
    );
  }

  String encode() => jsonEncode(toJson());

  static WirdGoal decode(String? raw) {
    if (raw == null || raw.isEmpty) return const WirdGoal();
    try {
      return WirdGoal.fromJson(jsonDecode(raw));
    } on FormatException {
      return const WirdGoal();
    }
  }
}

/// مفتاح تاريخ بصيغة yyyy-MM-dd (محلي).
String dateKeyOf(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// تحليل مفتاح yyyy-MM-dd، أو null إن كان تالفًا.
DateTime? parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  final date = DateTime(y, m, d);
  // DateTime يفيض بصمت (2026-02-31 ← مارس)؛ نرفض ما لا يطابق.
  if (date.year != y || date.month != m || date.day != d) return null;
  return date;
}

// ---------------------------------------------------------------------------
// تجميع الإحصائيات
// ---------------------------------------------------------------------------

/// نشاط يوم واحد.
class DayActivity {
  const DayActivity(this.date, this.count);
  final DateTime date;
  final int count;
  String get dateKey => dateKeyOf(date);
}

/// تجميع نشاط (أذكار/تسبيحات...) من خريطة yyyy-MM-dd ← عدد.
class ActivityStats {
  ActivityStats(Map<String, int> dailyCounts)
    : dailyCounts = Map.unmodifiable({
        for (final e in dailyCounts.entries)
          if (parseDateKey(e.key) != null && e.value > 0) e.key: e.value,
      });

  const ActivityStats.empty() : dailyCounts = const {};

  final Map<String, int> dailyCounts;

  int countOn(DateTime date) => dailyCounts[dateKeyOf(date)] ?? 0;

  int get total => dailyCounts.values.fold(0, (s, v) => s + v);
  int get activeDays => dailyCounts.length;

  double get averagePerActiveDay => activeDays == 0 ? 0 : total / activeDays;

  /// سلسلة آخر [days] يومًا منتهية بـ[end] (شاملة)، الأقدم أولًا،
  /// مع أصفار للأيام بلا نشاط — صالحة مباشرة لرسم الأعمدة.
  List<DayActivity> lastDays(DateTime end, int days) {
    final last = DateTime(end.year, end.month, end.day);
    return [
      for (var i = days - 1; i >= 0; i--)
        DayActivity(
          last.subtract(Duration(days: i)),
          countOn(last.subtract(Duration(days: i))),
        ),
    ];
  }

  /// آخر 7 أيام منتهية بـ[end].
  List<DayActivity> weeklySeries(DateTime end) => lastDays(end, 7);

  /// آخر 30 يومًا منتهية بـ[end].
  List<DayActivity> monthlySeries(DateTime end) => lastDays(end, 30);

  int totalLastDays(DateTime end, int days) =>
      lastDays(end, days).fold(0, (s, d) => s + d.count);

  int weeklyTotal(DateTime end) => totalLastDays(end, 7);
  int monthlyTotal(DateTime end) => totalLastDays(end, 30);

  /// مجموع شهر ميلادي بعينه.
  int totalInMonth(int year, int month) {
    var sum = 0;
    for (final e in dailyCounts.entries) {
      final d = parseDateKey(e.key)!;
      if (d.year == year && d.month == month) sum += e.value;
    }
    return sum;
  }

  /// أفضل يوم نشاطًا، أو null إن لا نشاط.
  DayActivity? get bestDay {
    DayActivity? best;
    for (final e in dailyCounts.entries) {
      if (best == null || e.value > best.count) {
        best = DayActivity(parseDateKey(e.key)!, e.value);
      }
    }
    return best;
  }

  /// سلسلة أيام متتالية بنشاط منتهية اليوم، أو أمس إن لم يبدأ نشاط اليوم بعد
  /// (حتى لا تنكسر السلسلة صباحًا قبل أول ذكر).
  int currentStreak(DateTime today) {
    var cursor = DateTime(today.year, today.month, today.day);
    if (countOn(cursor) == 0) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (countOn(cursor) == 0) return 0;
    }
    var streak = 0;
    while (countOn(cursor) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// أطول سلسلة أيام متتالية بنشاط في كل البيانات.
  int get longestStreak {
    if (dailyCounts.isEmpty) return 0;
    final dates =
        dailyCounts.keys.map(parseDateKey).whereType<DateTime>().toList()
          ..sort();
    var longest = 1;
    var run = 1;
    for (var i = 1; i < dates.length; i++) {
      final diff = dates[i].difference(dates[i - 1]).inDays;
      run = diff == 1 ? run + 1 : 1;
      if (run > longest) longest = run;
    }
    return longest;
  }

  Map<String, int> toJson() => Map.of(dailyCounts);

  factory ActivityStats.fromJson(Object? json) {
    if (json is! Map) return const ActivityStats.empty();
    return ActivityStats({
      for (final e in json.entries)
        if (e.key is String && e.value is num)
          e.key as String: (e.value as num).toInt(),
    });
  }

  String encode() => jsonEncode(toJson());

  static ActivityStats decode(String? raw) {
    if (raw == null || raw.isEmpty) return const ActivityStats.empty();
    try {
      return ActivityStats.fromJson(jsonDecode(raw));
    } on FormatException {
      return const ActivityStats.empty();
    }
  }

  /// نسخة مع إضافة نشاط ليوم (تُستعمل عند إتمام ذكر/تسبيح).
  ActivityStats add(DateTime date, int amount) {
    if (amount <= 0) return this;
    final next = Map<String, int>.of(dailyCounts);
    next[dateKeyOf(date)] = (next[dateKeyOf(date)] ?? 0) + amount;
    return ActivityStats(next);
  }
}

// ---------------------------------------------------------------------------
// تصدير/استعادة البيانات
// ---------------------------------------------------------------------------

/// حزمة تصدير مُتحقق منها، جاهزة للكتابة في SharedPreferences.
class ExportBundle {
  const ExportBundle({
    required this.data,
    required this.exportedAt,
    required this.version,
  });

  /// مفاتيح SharedPreferences وقيمها (String/num/bool/`List<String>` فقط).
  final Map<String, Object?> data;
  final DateTime? exportedAt;
  final int version;
}

/// بناء وفك JSON تصدير إعدادات التطبيق وبياناته.
/// دوال نقية: تأخذ Map وتعيد Map/String، بلا لمس SharedPreferences فعليًا.
abstract final class ExportData {
  static const String appId = 'adhkar_app';
  static const int currentVersion = 1;

  static bool _isSafeValue(Object? v) =>
      v is String ||
      v is num ||
      v is bool ||
      (v is List && v.every((e) => e is String));

  /// بناء خريطة التصدير من قيم SharedPreferences.
  /// القيم غير الآمنة لـJSON (أو غير المدعومة في SharedPreferences) تُستبعد.
  static Map<String, Object?> buildExport(
    Map<String, Object?> prefs, {
    DateTime? exportedAt,
  }) {
    return {
      'app': appId,
      'version': currentVersion,
      'exportedAt': (exportedAt ?? DateTime.now()).toIso8601String(),
      'data': {
        for (final e in prefs.entries)
          if (e.key.isNotEmpty && _isSafeValue(e.value))
            e.key: e.value is List
                ? List<String>.from(e.value as List)
                : e.value,
      },
    };
  }

  static String encodeExport(
    Map<String, Object?> prefs, {
    DateTime? exportedAt,
  }) => jsonEncode(buildExport(prefs, exportedAt: exportedAt));

  /// فك نص تصدير والتحقق منه. يرمي [FormatException] برسالة عربية
  /// عند أي خلل: JSON تالف، تطبيق مختلف، إصدار أحدث من المدعوم،
  /// أو قيم غير صالحة للاستعادة.
  static ExportBundle parseExport(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const FormatException('ملف التصدير ليس JSON صالحًا.');
    }
    if (decoded is! Map) {
      throw const FormatException('بنية ملف التصدير غير صالحة.');
    }
    if (decoded['app'] != appId) {
      throw const FormatException('هذا الملف ليس تصديرًا من هذا التطبيق.');
    }
    final version = decoded['version'];
    if (version is! num || version < 1) {
      throw const FormatException('إصدار ملف التصدير غير صالح.');
    }
    if (version > currentVersion) {
      throw const FormatException(
        'ملف التصدير من إصدار أحدث من التطبيق؛ حدّث التطبيق أولًا.',
      );
    }
    final data = decoded['data'];
    if (data is! Map) {
      throw const FormatException('لا توجد بيانات في ملف التصدير.');
    }
    final clean = <String, Object?>{};
    for (final e in data.entries) {
      final key = e.key;
      if (key is! String || key.isEmpty) {
        throw const FormatException('مفتاح غير صالح في ملف التصدير.');
      }
      final value = e.value;
      if (!_isSafeValue(value)) {
        throw FormatException('قيمة غير صالحة للمفتاح «$key».');
      }
      clean[key] = value is List ? List<String>.from(value) : value;
    }
    return ExportBundle(
      data: Map.unmodifiable(clean),
      exportedAt: decoded['exportedAt'] is String
          ? DateTime.tryParse(decoded['exportedAt'] as String)
          : null,
      version: version.toInt(),
    );
  }

  // مفاتيح معروفة بأنواعها (L-4): الاستعادة لا تكتب إلا مفتاحًا
  // معروفًا بنوعه الصحيح، كي لا يزرع JSON معدّل يدويًا قيمة بنوع
  // خاطئ تنفجر لاحقًا عند قراءتها بـgetBool/getInt. الجلسة مستبعدة
  // دائمًا. المفاتيح الديناميكية (تقدم يومي/كاش سورة/صلاة على النبي)
  // تُفحص بأنماطها.
  static const Set<String> _boolKeys = {
    'adhkar:notifyBefore',
    'adhkar:notifyAt',
    'adhkar:adhanAtTime',
    'adhkar:adhan:prayer:fajr',
    'adhkar:adhan:prayer:dhuhr',
    'adhkar:adhan:prayer:asr',
    'adhkar:adhan:prayer:maghrib',
    'adhkar:adhan:prayer:isha',
    'adhkar:kahfReminder',
    'adhkar:adhkarMorningReminder',
    'adhkar:adhkarEveningReminder',
    'adhkar:remindersEnabled',
    'adhkar:v2:onboarded',
    'adhkar:v2:autoAdvance',
    'adhkar:v21:reduceMotion',
    'adhkar:v21:autoNextSurah',
  };
  static const Set<String> _intKeys = {
    'adhkar:wilaya',
    'adhkar:asr',
    'adhkar:remindBefore',
    'adhkar:sync:settingsUpdatedAt',
    'adhkar:sync:bookmarkUpdatedAt',
    'adhkar:sync:lastAt',
    'adhkar:v2:khatma:dailyGoal',
    'adhkar:v2:hijriAdjust',
    'adhkar:v2:imsakMinutes',
    'adhkar:v2:salawatGoal',
  };
  static const Set<String> _doubleKeys = {
    'adhkar:quran:fontSize',
    'adhkar:v2:recitationRate',
    'adhkar:v2:adhkarFontSize',
  };
  static const Set<String> _stringKeys = {
    'adhkar:method',
    'adhkar:theme',
    'adhkar:quran:bookmark',
    'adhkar:tasbih',
    'adhkar:v2:prayerOffsets',
    'adhkar:v2:khatma:dayStart',
    'adhkar:v21:reciter',
    'adhkar:v21:repeatMode',
    'adhkar:v21:lastRecitation',
    'adhkar:adhan:sound',
    'adhkar:v510:commune',
  };
  static const Set<String> _stringListKeys = {
    'adhkar:streak:days',
    'adhkar:v2:disabledPrayerNotify',
    'adhkar:v2:savedCities',
    'adhkar:v2:quran:bookmarks',
  };

  /// هل هذا المفتاح من مفاتيح double؟ (لتحويل num عند الاستعادة)
  static bool isDoubleKey(String key) => _doubleKeys.contains(key);

  /// هل يجوز استعادة هذا المفتاح بهذه القيمة؟ (L-4)
  static bool isRestorableEntry(String key, Object? value) {
    if (key == 'adhkar:session') return false;
    if (_boolKeys.contains(key)) return value is bool;
    if (_intKeys.contains(key)) return value is int;
    // JSON قد يفك 22.0 عددًا صحيحًا؛ نقبل num ونحوّله عند الكتابة.
    if (_doubleKeys.contains(key)) return value is num;
    if (_stringKeys.contains(key)) {
      return value is String && value.length <= 100000;
    }
    if (_stringListKeys.contains(key)) {
      return value is List &&
          value.length <= 5000 &&
          value.every((e) => e is String && e.length <= 1000);
    }
    // المفضلة: JSON نصي في v2_screens وقائمة نصوص في adhkar_screen
    // (ازدواج قائم) — نقبل الصيغتين كما هما دون تغيير سلوك.
    if (key == 'adhkar:v2:favorites') {
      return (value is String && value.length <= 100000) ||
          (value is List &&
              value.length <= 5000 &&
              value.every((e) => e is String && e.length <= 1000));
    }
    // مفاتيح ديناميكية معروفة الأنماط.
    if (RegExp(r'^adhkar:progress:\d+-\d+-\d+:[a-zA-Z]+$').hasMatch(key) ||
        RegExp(r'^adhkar:v2:fridayChecklist:').hasMatch(key)) {
      return value is String && value.length <= 10000;
    }
    if (RegExp(r'^adhkar:v2:salawat:').hasMatch(key)) return value is int;
    if (RegExp(r'^adhkar:quran:surah:\d+$').hasMatch(key)) {
      // كاش نص سورة قد يكون كبيرًا؛ حدّ سخي يمنع العبث فقط.
      return value is String && value.length <= 2000000;
    }
    return false;
  }
}

// ---------------------------------------------------------------------------
// حسابات رمضان
// ---------------------------------------------------------------------------

/// معلومات يوم رمضاني واحد.
class RamadanDayInfo {
  const RamadanDayInfo({
    required this.dayOfRamadan,
    required this.daysInMonth,
    required this.imsak,
    required this.iftar,
  });

  final int dayOfRamadan;
  final int daysInMonth;
  final DateTime imsak;
  final DateTime iftar;

  /// الأيام المتبقية بعد اليوم الحالي.
  int get remainingAfterToday => daysInMonth - dayOfRamadan;

  bool get isLastTen => dayOfRamadan >= 21;

  Duration get fastingDuration => iftar.difference(imsak);
}

/// حسابات الإمساك والإفطار وأيام رمضان — نقية، تأخذ أوقات الصلاة جاهزة.
abstract final class RamadanCalc {
  /// الدقائق الافتراضية قبل الفجر للإمساك.
  static const int defaultImsakMinutes = 10;

  /// وقت الإمساك = الفجر ناقص [minutesBefore] دقيقة (قابلة للضبط، ≥ 0).
  static DateTime imsak(
    DateTime fajr, {
    int minutesBefore = defaultImsakMinutes,
  }) => fajr.subtract(Duration(minutes: minutesBefore.clamp(0, 120)));

  /// وقت الإفطار = المغرب.
  static DateTime iftar(DateTime maghrib) => maghrib;

  /// مدة الصيام من الإمساك إلى الإفطار.
  static Duration fastingDuration({
    required DateTime fajr,
    required DateTime maghrib,
    int imsakMinutes = defaultImsakMinutes,
  }) => maghrib.difference(imsak(fajr, minutesBefore: imsakMinutes));

  /// المتبقي حتى الإفطار، أو null إن مرّ وقت الإفطار.
  static Duration? untilIftar(DateTime now, DateTime maghrib) {
    final d = maghrib.difference(now);
    return d.isNegative ? null : d;
  }

  /// المتبقي حتى الإمساك، أو null إن مرّ.
  static Duration? untilImsak(
    DateTime now,
    DateTime fajr, {
    int imsakMinutes = defaultImsakMinutes,
  }) {
    final d = imsak(fajr, minutesBefore: imsakMinutes).difference(now);
    return d.isNegative ? null : d;
  }

  /// هل التاريخ الهجري في رمضان؟ ويومه إن كان.
  static int? ramadanDay(HijriDate h) => h.isRamadan ? h.day : null;

  /// أيام متبقية في رمضان بعد اليوم الحالي، أو null خارج رمضان.
  static int? daysRemainingInRamadan(HijriDate h) =>
      h.isRamadan ? HijriCalendar.daysInMonth(h.year, 9) - h.day : null;

  /// أيام حتى بداية رمضان القادم (0 إن كنا فيه).
  static int daysUntilRamadan(HijriDate h) {
    if (h.isRamadan) return 0;
    final target = h.month < 9
        ? HijriDate(h.year, 9, 1)
        : HijriDate(h.year + 1, 9, 1);
    return HijriCalendar.toGregorian(target)
        .difference(HijriCalendar.toGregorian(h))
        .inDays;
  }

  /// معلومات يوم رمضاني كاملة، أو null إن لم يكن التاريخ في رمضان.
  static RamadanDayInfo? dayInfo({
    required HijriDate hijri,
    required DateTime fajr,
    required DateTime maghrib,
    int imsakMinutes = defaultImsakMinutes,
  }) {
    if (!hijri.isRamadan) return null;
    return RamadanDayInfo(
      dayOfRamadan: hijri.day,
      daysInMonth: HijriCalendar.daysInMonth(hijri.year, 9),
      imsak: imsak(fajr, minutesBefore: imsakMinutes),
      iftar: maghrib,
    );
  }
}

// ---------------------------------------------------------------------------
// فائدة اليوم
// ---------------------------------------------------------------------------

/// فائدة قصيرة: نص آية أو حديث مشهور مع مصدره.
class Faida {
  const Faida(this.text, this.source, {this.isQuran = false});
  final String text;
  final String source;
  final bool isQuran;

  /// معرّف ثابت للمفضلة (ترتيبها في قائمة [faidas]).
  String get id => 'faida-${faidas.indexOf(this)}';
}

/// فوائد قصيرة موثوقة: آيات بنصها المعروف وأحاديث مشهورة متفق عليها غالبًا.
const List<Faida> faidas = [
  Faida(
    'أَلَا بِذِكْرِ ٱللَّٰهِ تَطْمَئِنُّ ٱلْقُلُوبُ',
    'سورة الرعد — 28',
    isQuran: true,
  ),
  Faida(
    'إِنَّ ٱللَّٰهَ مَعَ ٱلصَّٰبِرِينَ',
    'سورة البقرة — 153',
    isQuran: true,
  ),
  Faida(
    'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا ۝ إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
    'سورة الشرح — 5-6',
    isQuran: true,
  ),
  Faida(
    'وَمَن يَتَّقِ ٱللَّٰهَ يَجْعَل لَّهُۥ مَخْرَجًا وَيَرْزُقْهُ مِنْ حَيْثُ لَا يَحْتَسِبُ',
    'سورة الطلاق — 2-3',
    isQuran: true,
  ),
  Faida('وَقُل رَّبِّ زِدْنِى عِلْمًا', 'سورة طه — 114', isQuran: true),
  Faida('ٱدْعُونِىٓ أَسْتَجِبْ لَكُمْ', 'سورة غافر — 60', isQuran: true),
  Faida(
    'لَا يُكَلِّفُ ٱللَّٰهُ نَفْسًا إِلَّا وُسْعَهَا',
    'سورة البقرة — 286',
    isQuran: true,
  ),
  Faida(
    'إِنَّ ٱللَّٰهَ يُحِبُّ ٱلتَّوَّٰبِينَ وَيُحِبُّ ٱلْمُتَطَهِّرِينَ',
    'سورة البقرة — 222',
    isQuran: true,
  ),
  Faida(
    'فَٱذْكُرُونِىٓ أَذْكُرْكُمْ وَٱشْكُرُوا۟ لِى وَلَا تَكْفُرُونِ',
    'سورة البقرة — 152',
    isQuran: true,
  ),
  Faida(
    'وَمَن يَتَوَكَّلْ عَلَى ٱللَّٰهِ فَهُوَ حَسْبُهُۥٓ',
    'سورة الطلاق — 3',
    isQuran: true,
  ),
  Faida(
    'قُلْ يَٰعِبَادِىَ ٱلَّذِينَ أَسْرَفُوا۟ عَلَىٰٓ أَنفُسِهِمْ لَا تَقْنَطُوا۟ مِن رَّحْمَةِ ٱللَّٰهِ ۚ إِنَّ ٱللَّٰهَ يَغْفِرُ ٱلذُّنُوبَ جَمِيعًا',
    'سورة الزمر — 53',
    isQuran: true,
  ),
  Faida(
    'وَإِذَا سَأَلَكَ عِبَادِى عَنِّى فَإِنِّى قَرِيبٌ ۖ أُجِيبُ دَعْوَةَ ٱلدَّاعِ إِذَا دَعَانِ',
    'سورة البقرة — 186',
    isQuran: true,
  ),
  Faida('لَئِن شَكَرْتُمْ لَأَزِيدَنَّكُمْ', 'سورة إبراهيم — 7', isQuran: true),
  Faida('إِنَّمَا ٱلْمُؤْمِنُونَ إِخْوَةٌ', 'سورة الحجرات — 10', isQuran: true),
  Faida(
    'وَتَعَاوَنُوا۟ عَلَى ٱلْبِرِّ وَٱلتَّقْوَىٰ',
    'سورة المائدة — 2',
    isQuran: true,
  ),
  Faida(
    'يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ ٱتَّقُوا۟ ٱللَّٰهَ وَكُونُوا۟ مَعَ ٱلصَّٰدِقِينَ',
    'سورة التوبة — 119',
    isQuran: true,
  ),
  Faida(
    'وَأَحْسِن كَمَآ أَحْسَنَ ٱللَّٰهُ إِلَيْكَ',
    'سورة القصص — 77',
    isQuran: true,
  ),
  Faida(
    'وَٱصْبِرْ فَإِنَّ ٱللَّٰهَ لَا يُضِيعُ أَجْرَ ٱلْمُحْسِنِينَ',
    'سورة هود — 115',
    isQuran: true,
  ),
  Faida('إنما الأعمال بالنيات، وإنما لكل امرئ ما نوى', 'متفق عليه'),
  Faida('الطُّهور شطر الإيمان، والحمد لله تملأ الميزان', 'رواه مسلم'),
  Faida('خيركم من تعلّم القرآن وعلّمه', 'رواه البخاري'),
  Faida('الدعاء هو العبادة', 'رواه الترمذي'),
  Faida(
    'اتقِ الله حيثما كنت، وأتبع السيئة الحسنة تمحها، وخالق الناس بخلق حسن',
    'رواه الترمذي',
  ),
  Faida('لا يؤمن أحدكم حتى يحب لأخيه ما يحب لنفسه', 'متفق عليه'),
  Faida('المسلم من سلم المسلمون من لسانه ويده', 'متفق عليه'),
  Faida('من كان يؤمن بالله واليوم الآخر فليقل خيرًا أو ليصمت', 'متفق عليه'),
  Faida('أحب الأعمال إلى الله أدومها وإن قلّ', 'متفق عليه'),
  Faida('الكلمة الطيبة صدقة', 'متفق عليه'),
  Faida('من صلّى البردين دخل الجنة', 'متفق عليه'),
  Faida('من يُرد الله به خيرًا يفقّهه في الدين', 'متفق عليه'),
  Faida('الدين النصيحة', 'رواه مسلم'),
  Faida('اقرؤوا القرآن فإنه يأتي يوم القيامة شفيعًا لأصحابه', 'رواه مسلم'),
  Faida('من صام رمضان إيمانًا واحتسابًا غُفر له ما تقدّم من ذنبه', 'متفق عليه'),
  Faida(
    'من غدا إلى المسجد أو راح أعدّ الله له في الجنة نُزُلًا كلما غدا أو راح',
    'متفق عليه',
  ),
];

/// فائدة اليوم: اختيار حتمي حسب التاريخ (نفس اليوم ← نفس الفائدة دائمًا،
/// وتتغير كل يوم، وتدور على القائمة كاملة).
Faida faidaForDay(DateTime date) {
  final day = DateTime.utc(date.year, date.month, date.day);
  final epochDays = day.difference(DateTime.utc(1970)).inDays;
  final index = ((epochDays % faidas.length) + faidas.length) % faidas.length;
  return faidas[index];
}
