/// ميزات v1.2.0 النقية (دون واجهة): اتجاه القبلة، ذكر اليوم،
/// وسلسلة أيام إكمال الأذكار — دوال قابلة للاختبار مباشرة.
library;

import 'dart:math' as math;

/// إحداثيات الكعبة المشرفة.
const double kaabaLat = 21.4225;
const double kaabaLng = 39.8262;

/// زاوية اتجاه القبلة (initial bearing على الدائرة العظمى) من نقطة
/// [lat]/[lng] إلى الكعبة، بالدرجات من الشمال باتجاه عقارب الساعة،
/// مُطبَّعة إلى المجال 0..360 (0 = الشمال، 90 = الشرق).
double qiblaBearing(double lat, double lng) {
  const d2r = math.pi / 180;
  final phi1 = lat * d2r;
  final phi2 = kaabaLat * d2r;
  final dLambda = (kaabaLng - lng) * d2r;
  final y = math.sin(dLambda) * math.cos(phi2);
  final x =
      math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
  final bearing = math.atan2(y, x) / d2r;
  return (bearing + 360) % 360;
}

/// اسم الاتجاه الأساسي (8 اتجاهات) لزاوية [bearing] بالعربية.
String cardinalName(double bearing) {
  const names = [
    'الشمال',
    'الشمال الشرقي',
    'الشرق',
    'الجنوب الشرقي',
    'الجنوب',
    'الجنوب الغربي',
    'الغرب',
    'الشمال الغربي',
  ];
  final normalized = ((bearing % 360) + 360) % 360;
  final index = ((normalized + 22.5) / 45).floor() % 8;
  return names[index];
}

// ---- ذكر / آية اليوم ----

class DailyDhikr {
  const DailyDhikr(this.text, this.source);
  final String text;

  /// مصدر النص (سورة ورقم الآية، أو تخريج الحديث باختصار).
  final String source;
}

/// نصوص قصيرة صحيحة تتناوب يوميًا.
const List<DailyDhikr> dailyAdhkar = [
  DailyDhikr(
    '﴿أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ﴾',
    'سورة الرعد — الآية 28',
  ),
  DailyDhikr(
    'كلمتان خفيفتان على اللسان، ثقيلتان في الميزان: '
        'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'متفق عليه',
  ),
  DailyDhikr(
    '﴿فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ﴾',
    'سورة البقرة — الآية 152',
  ),
  DailyDhikr('لا حول ولا قوة إلا بالله كنزٌ من كنوز الجنة', 'متفق عليه'),
  DailyDhikr('﴿إِنَّ مَعَ الْعُسْرِ يُسْرًا﴾', 'سورة الشرح — الآية 6'),
  DailyDhikr(
    'من قال: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، في يومٍ مائة مرة، '
        'حُطَّتْ خطاياه وإن كانت مثل زَبَدِ البحر',
    'متفق عليه',
  ),
  DailyDhikr(
    '﴿حَسْبُنَا اللَّهُ وَنِعْمَ الْوَكِيلُ﴾',
    'سورة آل عمران — الآية 173',
  ),
  DailyDhikr(
    'أحبُّ الكلام إلى الله أربع: سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، '
        'وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
    'رواه مسلم',
  ),
  DailyDhikr('﴿وَقُل رَّبِّ زِدْنِي عِلْمًا﴾', 'سورة طه — الآية 114'),
  DailyDhikr(
    'اللَّهُمَّ إِنِّي أَسْأَلُكَ عِلْمًا نَافِعًا، وَرِزْقًا طَيِّبًا، '
        'وَعَمَلًا مُتَقَبَّلًا',
    'رواه ابن ماجه',
  ),
  DailyDhikr(
    '﴿لَا إِلَهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ﴾',
    'سورة الأنبياء — الآية 87',
  ),
  DailyDhikr(
    'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لَا إِلَهَ إِلَّا هُوَ '
        'الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ',
    'رواه أبو داود والترمذي',
  ),
  DailyDhikr(
    '﴿وَالْبَاقِيَاتُ الصَّالِحَاتُ خَيْرٌ عِندَ رَبِّكَ ثَوَابًا '
        'وَخَيْرٌ أَمَلًا﴾',
    'سورة الكهف — الآية 46',
  ),
  DailyDhikr(
    'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالْإِسْلَامِ دِينًا، '
        'وَبِمُحَمَّدٍ ﷺ نَبِيًّا',
    'رواه أبو داود',
  ),
  DailyDhikr(
    '﴿رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً '
        'وَقِنَا عَذَابَ النَّارِ﴾',
    'سورة البقرة — الآية 201',
  ),
  DailyDhikr(
    'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي '
        'كُلَّهُ، وَلَا تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ',
    'رواه الترمذي',
  ),
  DailyDhikr(
    '﴿وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا﴾',
    'سورة الطلاق — الآية 2',
  ),
  DailyDhikr(
    'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'من أذكار الصلاة على النبي ﷺ',
  ),
];

/// رقم اليوم في السنة (1..366).
int dayOfYear(DateTime date) {
  final start = DateTime(date.year);
  final day = DateTime(date.year, date.month, date.day);
  return day.difference(start).inDays + 1;
}

/// ذكر اليوم: تناوب حتمي بحسب رقم اليوم في السنة.
DailyDhikr dailyDhikrFor(DateTime date) =>
    dailyAdhkar[(dayOfYear(date) - 1) % dailyAdhkar.length];

// ---- سلسلة الأيام (streak) ----

/// تاريخ بلا وقت (منتصف الليل المحلي).
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

/// مفتاح يوم بصيغة yyyy-mm-dd (للحفظ في shared_preferences).
String streakDayKey(DateTime date) {
  final d = dateOnly(date);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// تحليل مفتاح yyyy-mm-dd، أو null إن كان تالفًا.
DateTime? parseStreakDayKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  final y = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  final d = int.tryParse(parts[2]);
  if (y == null || m == null || d == null) return null;
  if (m < 1 || m > 12 || d < 1 || d > 31) return null;
  return DateTime(y, m, d);
}

/// طول السلسلة الحالية: أيام متتالية مكتملة تنتهي اليوم، أو أمس
/// إن لم يُكمل اليوم بعد (لا تنقطع السلسلة قبل نهاية اليوم).
int computeStreak(Set<DateTime> completedDays, DateTime today) {
  final days = completedDays.map(dateOnly).toSet();
  var cursor = dateOnly(today);
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!days.contains(cursor)) return 0;
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// آخر 7 أيام (من الأقدم إلى اليوم): هل اكتمل كل يوم؟
List<bool> weekDots(Set<DateTime> completedDays, DateTime today) {
  final days = completedDays.map(dateOnly).toSet();
  final end = dateOnly(today);
  return [
    for (var i = 6; i >= 0; i--) days.contains(end.subtract(Duration(days: i))),
  ];
}
