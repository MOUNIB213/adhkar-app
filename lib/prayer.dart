// حساب مواقيت الصلاة الفلكي (خوارزمية PrayTimes) منقول بأمانة من
// tgcloud/lib/prayer.js في بوت الأذكار، مع 69 ولاية جزائرية (الأكواد 1–58 كما كانت،
// و59–69 الولايات الجديدة بقانون 2026).
// الجزائر UTC+1 ثابت (لا توقيت صيفي) — يُمرَّر صراحة كي لا تعتمد
// النتيجة على منطقة الجهاز الزمنية.
library;

import 'dart:math' as math;

const double algiersTzOffsetHours = 1;

class Wilaya {
  const Wilaya(this.code, this.name, this.lat, this.lng);
  final int code;
  final String name;
  final double lat;
  final double lng;
}

/// 69 ولاية: [الرمز، الاسم، خط العرض، خط الطول] (إحداثيات العاصمة).
/// إحداثيات 59–69 من مستودع algeria-wilayas-communes (MIT)؛
/// بلديات كل ولاية في assets/data/communes.json (انظر location_data.dart).
const List<Wilaya> wilayas = [
  Wilaya(1, 'أدرار', 27.8742, -0.2939),
  Wilaya(2, 'الشلف', 36.1647, 1.3317),
  Wilaya(3, 'الأغواط', 33.8, 2.8833),
  Wilaya(4, 'أم البواقي', 35.8756, 7.1131),
  Wilaya(5, 'باتنة', 35.5559, 6.1741),
  Wilaya(6, 'بجاية', 36.7525, 5.0688),
  Wilaya(7, 'بسكرة', 34.848, 5.728),
  Wilaya(8, 'بشار', 31.6167, -2.2167),
  Wilaya(9, 'البليدة', 36.47, 2.83),
  Wilaya(10, 'البويرة', 36.38, 3.9),
  Wilaya(11, 'تمنراست', 22.785, 5.5228),
  Wilaya(12, 'تبسة', 35.4042, 8.1242),
  Wilaya(13, 'تلمسان', 34.8828, -1.3167),
  Wilaya(14, 'تيارت', 35.3711, 1.3217),
  Wilaya(15, 'تيزي وزو', 36.7118, 4.0459),
  Wilaya(16, 'الجزائر العاصمة', 36.7538, 3.0588),
  Wilaya(17, 'الجلفة', 34.67, 3.25),
  Wilaya(18, 'جيجل', 36.8206, 5.7667),
  Wilaya(19, 'سطيف', 36.19, 5.41),
  Wilaya(20, 'سعيدة', 34.8303, 0.1517),
  Wilaya(21, 'سكيكدة', 36.8667, 6.9),
  Wilaya(22, 'سيدي بلعباس', 35.1897, -0.6308),
  Wilaya(23, 'عنابة', 36.9, 7.7667),
  Wilaya(24, 'قالمة', 36.4667, 7.4333),
  Wilaya(25, 'قسنطينة', 36.365, 6.6147),
  Wilaya(26, 'المدية', 36.2642, 2.7539),
  Wilaya(27, 'مستغانم', 35.9311, 0.0892),
  Wilaya(28, 'المسيلة', 35.7058, 4.5419),
  Wilaya(29, 'معسكر', 35.3964, 0.1403),
  Wilaya(30, 'ورقلة', 31.9497, 5.325),
  Wilaya(31, 'وهران', 35.6969, -0.6331),
  Wilaya(32, 'البيض', 33.6833, 1.0167),
  Wilaya(33, 'إليزي', 26.4833, 8.4667),
  Wilaya(34, 'برج بوعريريج', 36.0667, 4.7667),
  Wilaya(35, 'بومرداس', 36.7667, 3.4667),
  Wilaya(36, 'الطارف', 36.7667, 8.3167),
  Wilaya(37, 'تندوف', 27.6742, -8.1478),
  Wilaya(38, 'تيسمسيلت', 35.6072, 1.8106),
  Wilaya(39, 'الوادي', 33.3563, 6.8631),
  Wilaya(40, 'خنشلة', 35.4333, 7.1333),
  Wilaya(41, 'سوق أهراس', 36.2864, 7.9511),
  Wilaya(42, 'تيبازة', 36.5897, 2.4472),
  Wilaya(43, 'ميلة', 36.45, 6.2667),
  Wilaya(44, 'عين الدفلى', 36.2639, 1.9678),
  Wilaya(45, 'النعامة', 33.2667, -0.3167),
  Wilaya(46, 'عين تموشنت', 35.3, -1.1333),
  Wilaya(47, 'غرداية', 32.4833, 3.6667),
  Wilaya(48, 'غليزان', 35.7375, 0.5558),
  Wilaya(49, 'تيميمون', 29.25, 0.2333),
  Wilaya(50, 'برج باجي مختار', 21.3289, 0.9539),
  Wilaya(51, 'أولاد جلال', 34.4167, 5.0667),
  Wilaya(52, 'بني عباس', 30.1333, -2.1667),
  Wilaya(53, 'عين صالح', 27.1933, 2.4608),
  Wilaya(54, 'عين قزام', 19.5667, 5.7667),
  Wilaya(55, 'تقرت', 33.1, 6.0667),
  Wilaya(56, 'جانت', 24.55, 9.4833),
  Wilaya(57, 'المغير', 33.95, 5.9167),
  Wilaya(58, 'المنيعة', 30.5833, 2.8833),
  Wilaya(59, 'أفلو', 34.1167, 2.1),
  Wilaya(60, 'بريكة', 35.3833, 5.3667),
  Wilaya(61, 'القنطرة', 35.2167, 5.7),
  Wilaya(62, 'بئر العاتر', 34.75, 8.05),
  Wilaya(63, 'العريشة', 34.25, -1.35),
  Wilaya(64, 'قصر الشلالة', 35.1667, 2.3167),
  Wilaya(65, 'عين وسارة', 35.45, 2.9),
  Wilaya(66, 'مسعد', 34.1667, 3.5),
  Wilaya(67, 'قصر البخاري', 35.8833, 2.75),
  Wilaya(68, 'بوسعادة', 35.2167, 4.1833),
  Wilaya(69, 'الأبيض سيدي الشيخ', 32.9, 0.5333),
];

Wilaya wilayaByCode(int code) =>
    wilayas.firstWhere((w) => w.code == code, orElse: () => wilayas[15]);

class CalcMethod {
  const CalcMethod(
    this.key,
    this.name,
    this.fajrAngle,
    this.ishaAngle, {
    this.ihtiyatMinutes = const {},
  });
  final String key;
  final String name;
  final double fajrAngle;

  /// null يعني: العشاء = المغرب + 90 دقيقة (أم القرى).
  final double? ishaAngle;

  /// دقائق احتياط تُضاف بعد الحساب الفلكي كما في تقاويم المساجد
  /// (طريقة الجزائر مثلاً)، فوقها تعمل تعديلات المستخدم اليدوية.
  final Map<String, int> ihtiyatMinutes;
}

const List<CalcMethod> calcMethods = [
  // وزارة الشؤون الدينية والأوقاف الجزائرية: فجر 18° وعشاء 17°
  // (كزوايا رابطة العالم الإسلامي) مع دقائق احتياط تقاويم المساجد
  // الجزائرية، عُيّرت على مواقيت مسجد الخلفاء الراشدين بقايس
  // (خنشلة) 2026-12-12: فجر/ظهر/عصر +2، مغرب +4، عشاء +1.
  CalcMethod(
    'Algeria',
    'الجزائر — وزارة الشؤون الدينية',
    18,
    17,
    ihtiyatMinutes: {'fajr': 2, 'dhuhr': 2, 'asr': 2, 'maghrib': 4, 'isha': 1},
  ),
  CalcMethod('MWL', 'رابطة العالم الإسلامي', 18, 17),
  CalcMethod('Egypt', 'الهيئة المصرية العامة للمساحة', 19.5, 17.5),
  CalcMethod('Makkah', 'أم القرى — مكة المكرمة', 18.5, null),
  CalcMethod('ISNA', 'أمريكا الشمالية (ISNA)', 15, 15),
  CalcMethod('Diyanet', 'تركيا (ديانت)', 18, 17),
  CalcMethod('Karachi', 'كراتشي', 18, 18),
];

CalcMethod methodByKey(String key) => calcMethods.firstWhere(
  (m) => m.key == key,
  orElse: () => calcMethods.first,
);

class PrayerInfo {
  const PrayerInfo(this.key, this.name, this.icon, this.isPrayer);
  final String key;
  final String name;
  final String icon;
  final bool isPrayer;
}

/// ترتيب العرض. الشروق يُعرض لكنه ليس صلاة.
const List<PrayerInfo> prayers = [
  PrayerInfo('fajr', 'الفجر', 'assets/icons/crescent.png', true),
  PrayerInfo('sunrise', 'الشروق', 'assets/icons/sunrise.png', false),
  PrayerInfo('dhuhr', 'الظهر', 'assets/icons/sun.png', true),
  PrayerInfo('asr', 'العصر', 'assets/icons/clock.png', true),
  PrayerInfo('maghrib', 'المغرب', 'assets/icons/sunset.png', true),
  PrayerInfo('isha', 'العشاء', 'assets/icons/moon.png', true),
];

const double _d2r = math.pi / 180;
const double _r2d = 180 / math.pi;
double _dsin(double d) => math.sin(d * _d2r);
double _dcos(double d) => math.cos(d * _d2r);
double _dtan(double d) => math.tan(d * _d2r);
double _darcsin(double x) => math.asin(x) * _r2d;
double _darccos(double x) => math.acos(x.clamp(-1, 1)) * _r2d;
double _darctan2(double y, double x) => math.atan2(y, x) * _r2d;
double _darccot(double x) => math.atan(1 / x) * _r2d;
double _fixAngle(double a) {
  a %= 360;
  return a < 0 ? a + 360 : a;
}

double _fixHour(double h) {
  h %= 24;
  return h < 0 ? h + 24 : h;
}

double _julianDate(int y, int m, int d) {
  if (m <= 2) {
    y -= 1;
    m += 12;
  }
  final a = (y / 100).floor();
  final b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floor() +
      (30.6001 * (m + 1)).floor() +
      d +
      b -
      1524.5;
}

({double declination, double equation}) _sunPosition(double jd) {
  final d = jd - 2451545.0;
  final g = _fixAngle(357.529 + 0.98560028 * d);
  final q = _fixAngle(280.459 + 0.98564736 * d);
  final l = _fixAngle(q + 1.915 * _dsin(g) + 0.020 * _dsin(2 * g));
  final e = 23.439 - 0.00000036 * d;
  final ra = _fixHour(_darctan2(_dcos(e) * _dsin(l), _dcos(l)) / 15);
  final decl = _darcsin(_dsin(e) * _dsin(l));
  return (declination: decl, equation: q / 15 - ra);
}

/// مواقيت يوم واحد بساعات عشرية محلية.
/// يرجع خريطة: fajr, sunrise, dhuhr, asr, maghrib, isha.
Map<String, double> computePrayerTimesForDate({
  required int year,
  required int month,
  required int day,
  required double lat,
  required double lng,
  double tzOffsetHours = algiersTzOffsetHours,
  String method = 'Algeria',
  int asrFactor = 1,
}) {
  final m = methodByKey(method);
  final factor = asrFactor == 2 ? 2 : 1;
  final jDate = _julianDate(year, month, day) - lng / (15 * 24);
  double midDay(double t) => _fixHour(12 - _sunPosition(jDate + t).equation);
  double sunAngleTime(double angle, double t, bool ccw) {
    final decl = _sunPosition(jDate + t).declination;
    final noon = midDay(t);
    final arg =
        (-_dsin(angle) - _dsin(decl) * _dsin(lat)) / (_dcos(decl) * _dcos(lat));
    final dt = _darccos(arg) / 15;
    return noon + (ccw ? -dt : dt);
  }

  double asrTime(int f, double t) {
    final decl = _sunPosition(jDate + t).declination;
    final angle = -_darccot(f + _dtan((lat - decl).abs()));
    return sunAngleTime(angle, t, false);
  }

  var times = <String, double>{
    'fajr': 5,
    'sunrise': 6,
    'dhuhr': 12,
    'asr': 13,
    'sunset': 18,
    'maghrib': 18,
    'isha': 18,
  };
  for (var pass = 0; pass < 2; pass++) {
    final p = times.map((k, v) => MapEntry(k, v / 24));
    times = {
      'fajr': sunAngleTime(m.fajrAngle, p['fajr']!, true),
      'sunrise': sunAngleTime(0.833, p['sunrise']!, true),
      'dhuhr': midDay(p['dhuhr']!),
      'asr': asrTime(factor, p['asr']!),
      'sunset': sunAngleTime(0.833, p['sunset']!, false),
      'maghrib': sunAngleTime(0.833, p['maghrib']!, false),
      'isha': m.ishaAngle != null
          ? sunAngleTime(m.ishaAngle!, p['isha']!, false)
          : 0,
    };
  }
  final adj = tzOffsetHours - lng / 15;
  times.updateAll((k, v) => _fixHour(v + adj));
  if (m.ishaAngle == null) {
    times['isha'] = _fixHour(times['maghrib']! + 1.5); // أم القرى: 90 دقيقة
  }
  m.ihtiyatMinutes.forEach((k, mins) {
    if (times.containsKey(k)) times[k] = _fixHour(times[k]! + mins / 60);
  });
  times.remove('sunset');
  return times;
}

/// ساعات عشرية ← "HH:MM" (تقريب لأقرب دقيقة، كالـMini App).
String formatTime(double hours) {
  if (!hours.isFinite) return '--:--';
  final mins = (_fixHour(hours) * 60).round() % 1440;
  final h = mins ~/ 60;
  final mm = mins % 60;
  return '${h.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';
}

class PrayerEvent {
  const PrayerEvent({
    required this.info,
    required this.date,
    required this.hours,
  });
  final PrayerInfo info;

  /// تاريخ اليوم المحلي (الجزائر) الذي يخصه الحدث.
  final DateTime date;
  final double hours;

  String get timeText => formatTime(hours);

  /// لحظة الحدث كـDateTime محلي على الجهاز (مقرّبة للدقيقة المعروضة).
  DateTime get at => DateTime(
    date.year,
    date.month,
    date.day,
  ).add(Duration(minutes: (hours * 60).round()));
}

/// أحداث اليوم (ستة) لولاية وإعدادات معينة.
List<PrayerEvent> prayerEventsForDay({
  required DateTime date,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
}) {
  final times = computePrayerTimesForDate(
    year: date.year,
    month: date.month,
    day: date.day,
    lat: wilaya.lat,
    lng: wilaya.lng,
    method: method,
    asrFactor: asrFactor,
  );
  return [
    for (final p in prayers)
      PrayerEvent(
        info: p,
        date: date,
        hours: times[p.key]! + (offsetsMinutes[p.key] ?? 0) / 60,
      ),
  ];
}

/// الصلاة القادمة (أو الشروق إن كان الأقرب) من لحظة [now]،
/// مع النظر لفجر الغد بعد العشاء.
PrayerEvent nextPrayerEvent({
  required DateTime now,
  required Wilaya wilaya,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
}) {
  final today = DateTime(now.year, now.month, now.day);
  for (final offset in [0, 1]) {
    final date = today.add(Duration(days: offset));
    for (final e in prayerEventsForDay(
      date: date,
      wilaya: wilaya,
      method: method,
      asrFactor: asrFactor,
      offsetsMinutes: offsetsMinutes,
    )) {
      if (e.at.isAfter(now)) return e;
    }
  }
  // لا يحدث عمليًا: فجر الغد دائمًا بعد الآن.
  return prayerEventsForDay(
    date: today.add(const Duration(days: 1)),
    wilaya: wilaya,
    method: method,
    asrFactor: asrFactor,
    offsetsMinutes: offsetsMinutes,
  ).first;
}

/// أسماء الأشهر الهجرية.
const List<String> hijriMonths = [
  'محرم',
  'صفر',
  'ربيع الأول',
  'ربيع الآخر',
  'جمادى الأولى',
  'جمادى الآخرة',
  'رجب',
  'شعبان',
  'رمضان',
  'شوال',
  'ذو القعدة',
  'ذو الحجة',
];

const List<String> arabicWeekdays = [
  'الاثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];

/// تحويل ميلادي ← هجري (تقويم حسابي/مدني — قد يختلف يومًا عن الرؤية).
({int year, int month, int day}) gregorianToHijri(DateTime date) {
  // Julian day number (Fliegel-Van Flandern).
  var jd =
      (1461 * (date.year + 4800 + ((date.month - 14) ~/ 12))) ~/ 4 +
      (367 * (date.month - 2 - 12 * ((date.month - 14) ~/ 12))) ~/ 12 -
      (3 * ((date.year + 4900 + ((date.month - 14) ~/ 12)) ~/ 100)) ~/ 4 +
      date.day -
      32075;
  // Islamic civil calendar from JD (epoch 1948440).
  jd -= 1948440;
  final year = (30 * jd + 10646) ~/ 10631;
  // يوم السنة (0-based) ثم أشهر متناوبة 30/29 تبدأ بـ30.
  var dayOfYear = jd - ((year - 1) * 354 + (3 + 11 * year) ~/ 30);
  var month = 1;
  while (month < 12) {
    final monthLength = month.isOdd ? 30 : 29;
    if (dayOfYear < monthLength) break;
    dayOfYear -= monthLength;
    month++;
  }
  return (year: year, month: month, day: dayOfYear + 1);
}

/// نص التاريخ الهجري: «الخميس 20 جمادى الآخرة 1447 هـ».
String hijriString(DateTime date) {
  final h = gregorianToHijri(date);
  final weekday = arabicWeekdays[date.weekday - 1];
  return '$weekday ${h.day} ${hijriMonths[h.month - 1]} ${h.year} هـ';
}
