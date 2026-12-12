/// شاشات التقويم الهجري، رمضان، يوم الجمعة، البحث، المفضلة،
/// الإحصائيات — كلها ببيانات محلية وتفضيلات.
///
/// الهوية v4.0 النظيفة: أسطح مسطحة هادئة زمردية/ذهبية/رملية
/// كريمية، Tajawal، RTL. مفاتيح التفضيلات كما هي. بلا زخارف
/// أو تدرجات أو توهجات.
///
/// ملاحظة: المسبحة موجودة أصلًا في adhkar_screen.dart
/// (TasbihScreen، تبويب رئيسي) فلا تُكرَّر هنا.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../adhkar_data.dart';
import '../app_state.dart';
import '../features.dart';
import '../prayer.dart';
import '../quran_data.dart';
import '../theme.dart';
import '../ui/glass.dart';

// ---------------------------------------------------------------------------
// الهوية المشتركة لشاشات v2 (تستعملها أيضًا القبلة و«المزيد»).
// ---------------------------------------------------------------------------

abstract final class V2Colors {
  // أسماء قديمة محفوظة، قيمها من طبقة tokens فقط.
  static const emerald = PColors.goldDeep;
  static const emeraldBright = PColors.deepBlue;
  static const emeraldDeep = PColors.navyDeep;
  static const ivory = PColors.ivory;
  static const darkBg = PColors.darkBg;
  static const darkCard = PColors.darkCard;
  static const ink = PColors.ink;
  static const inkSoft = PColors.inkSoft;
  static const nightText = PColors.nightText;
  static const nightSoft = PColors.nightSoft;
  static const line = PColors.line;
  static const nightLine = PColors.nightLine;
  static const warm = PColors.gold;
}

bool v2IsDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

/// بطاقة مسطحة هادئة (قوائم طويلة).
class V2Card extends StatelessWidget {
  const V2Card({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return WashiCard(padding: padding, onTap: onTap, child: child);
  }
}

/// هيكل شاشة v2 تُفتح بالتنقّل: شريط علوي بعنوان ورجوع تلقائي.
class V2Scaffold extends StatelessWidget {
  const V2Scaffold({
    super.key,
    required this.title,
    required this.children,
    this.actions,
  });

  final String title;
  final List<Widget> children;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final dark = v2IsDark(context);
    final width = MediaQuery.sizeOf(context).width;
    final hPad = width > 760 ? (width - 720) / 2 : Space.page;
    return Scaffold(
      backgroundColor: context.palette.page,
      appBar: AppBar(
        backgroundColor: context.palette.page,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: dark ? V2Colors.nightText : V2Colors.ink,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: actions,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(hPad, 6, hPad, 28),
          children: [
            for (var i = 0; i < children.length; i++)
              FadeSlideIn(
                delay: MotionTokens.staggerStep * i.clamp(0, 7),
                child: children[i],
              ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة رأس مسطحة زمردية داكنة (الاسم القديم محفوظ للتوافق).
class V2GradientHeader extends StatelessWidget {
  const V2GradientHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PColors.navy,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: PColors.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: PColors.ivory.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: PColors.gold.withValues(alpha: 0.55)),
            ),
            child: Icon(icon, color: PColors.goldBright, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                    height: 1.35,
                    color: PColors.ivory,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13.5,
                    height: 1.45,
                    color: PColors.ivory.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class V2SectionTitle extends StatelessWidget {
  const V2SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: SectionTitle(text),
    );
  }
}

TextStyle v2Body(BuildContext context, {double size = 14.5}) => TextStyle(
  fontFamily: 'Tajawal',
  fontSize: size,
  height: 1.55,
  color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
);

TextStyle v2Soft(BuildContext context, {double size = 13}) => TextStyle(
  fontFamily: 'Tajawal',
  fontSize: size,
  height: 1.5,
  color: v2IsDark(context) ? V2Colors.nightSoft : V2Colors.inkSoft,
);

void v2Snack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: const TextStyle(fontFamily: 'Tajawal')),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}

Future<void> v2Copy(BuildContext context, String text, String done) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) v2Snack(context, done);
}

// ---------------------------------------------------------------------------
// مفاتيح تفضيلات v2 والهجري المعدَّل.
// ---------------------------------------------------------------------------

const String v2HijriAdjustKey = 'adhkar:v2:hijriAdjust';
const String v2ImsakMinutesKey = 'adhkar:v2:imsakMinutes';
const String v2FavoritesKey = 'adhkar:v2:favorites';
const String v2SalawatGoalKey = 'adhkar:v2:salawatGoal';
String v2SalawatKey(DateTime day) => 'adhkar:v2:salawat:${streakDayKey(day)}';
String v2FridayChecklistKey(DateTime day) =>
    'adhkar:v2:fridayChecklist:${streakDayKey(day)}';

/// تعديل الهجري ‎-1/0/+1‎ لمطابقة رؤية الهلال المحلية.
int v2HijriAdjust(SharedPreferences prefs) =>
    (prefs.getInt(v2HijriAdjustKey) ?? 0).clamp(-1, 1);

/// التاريخ الهجري (جدولي/حسابي من prayer.dart) مع تعديل المستخدم.
({int year, int month, int day}) v2HijriOf(
  DateTime date,
  SharedPreferences prefs,
) => gregorianToHijri(date.add(Duration(days: v2HijriAdjust(prefs))));

/// طول الشهر الهجري في التقويم الجدولي (متناوب 30/29،
/// وذو الحجة 30 في السنة الكبيسة).
int v2HijriMonthLength(int year, int month) {
  if (month == 12) return ((11 * year + 14) % 30) < 11 ? 30 : 29;
  return month.isOdd ? 30 : 29;
}

/// عكس [gregorianToHijri]: هجري ← ميلادي (نفس الحقبة الجدولية،
/// رحلة ذهاب/عودة دقيقة). دون تعديل المستخدم.
DateTime v2GregorianOfHijri(int year, int month, int day) {
  var days = (year - 1) * 354 + (3 + 11 * year) ~/ 30;
  for (var m = 1; m < month; m++) {
    days += m.isOdd ? 30 : 29;
  }
  final jd = 1948440 + days + day - 1;
  // Julian day ← Gregorian (Fliegel–Van Flandern).
  var l = jd + 68569;
  final n = (4 * l) ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = (4000 * (l + 1)) ~/ 1461001;
  l = l - (1461 * i) ~/ 4 + 31;
  final j = (80 * l) ~/ 2447;
  final d = l - (2447 * j) ~/ 80;
  l = j ~/ 11;
  final m = j + 2 - 12 * l;
  final y = 100 * (n - 49) + i + l;
  return DateTime(y, m, d);
}

const List<String> v2GregorianMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String v2GregorianText(DateTime d) =>
    '${arabicWeekdays[d.weekday - 1]} ${d.day} '
    '${v2GregorianMonths[d.month - 1]} ${d.year}';

/// المناسبات الهجرية المعروفة: (شهر، يوم) ← الاسم.
const Map<(int, int), String> v2Occasions = {
  (1, 1): 'رأس السنة الهجرية',
  (1, 10): 'يوم عاشوراء',
  (3, 12): 'المولد النبوي الشريف',
  (7, 27): 'الإسراء والمعراج',
  (9, 1): 'أول رمضان',
  (9, 27): 'ليلة القدر (تُتحرّى في العشر الأواخر)',
  (10, 1): 'عيد الفطر',
  (12, 9): 'يوم عرفة',
  (12, 10): 'عيد الأضحى',
  (12, 11): 'أيام التشريق',
  (12, 12): 'أيام التشريق',
  (12, 13): 'أيام التشريق',
};

bool v2IsWhiteDay(int hijriDay) =>
    hijriDay == 13 || hijriDay == 14 || hijriDay == 15;

// ---------------------------------------------------------------------------
// المفضلة: JSON قائمة خرائط {type, id, title, text}.
// ---------------------------------------------------------------------------

class V2Favorite {
  const V2Favorite({
    required this.type,
    required this.id,
    required this.title,
    required this.text,
  });

  final String type; // dhikr | surah | faida | friday | ...
  final String id;
  final String title;
  final String text;

  Map<String, Object?> toJson() => {
    'type': type,
    'id': id,
    'title': title,
    'text': text,
  };

  static V2Favorite? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final title = raw['title'];
    final text = raw['text'];
    if (title is! String || text is! String) return null;
    return V2Favorite(
      type: '${raw['type'] ?? 'dhikr'}',
      id: '${raw['id'] ?? title}',
      title: title,
      text: text,
    );
  }

  bool sameAs(V2Favorite other) => type == other.type && id == other.id;
}

List<V2Favorite> v2LoadFavorites(SharedPreferences prefs) {
  final raw = prefs.getString(v2FavoritesKey);
  if (raw == null) return const [];
  try {
    return [
      for (final e in jsonDecode(raw) as List)
        if (V2Favorite.fromJson(e) != null) V2Favorite.fromJson(e)!,
    ];
  } catch (_) {
    return const [];
  }
}

Future<void> v2SaveFavorites(SharedPreferences prefs, List<V2Favorite> items) =>
    prefs.setString(
      v2FavoritesKey,
      jsonEncode([for (final f in items) f.toJson()]),
    );

bool v2IsFavorite(SharedPreferences prefs, V2Favorite item) =>
    v2LoadFavorites(prefs).any(item.sameAs);

/// إضافة/إزالة من المفضلة؛ يرجع true إن أصبحت مفضلة.
Future<bool> v2ToggleFavorite(SharedPreferences prefs, V2Favorite item) async {
  final items = [...v2LoadFavorites(prefs)];
  final index = items.indexWhere(item.sameAs);
  if (index >= 0) {
    items.removeAt(index);
    await v2SaveFavorites(prefs, items);
    return false;
  }
  items.insert(0, item);
  await v2SaveFavorites(prefs, items);
  return true;
}

/// ورقة عرض نص كامل مع نسخ ومفضلة (تستعملها البحث والمفضلة).
Future<void> v2ShowTextSheet(
  BuildContext context, {
  required V2Favorite item,
  String? subtitle,
}) {
  final prefs = AppScope.of(context).prefs;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: v2IsDark(context) ? V2Colors.darkCard : V2Colors.ivory,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      var favorite = v2IsFavorite(prefs, item);
      return StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: V2Colors.emerald.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  item.title,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: v2IsDark(context)
                        ? V2Colors.nightText
                        : V2Colors.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: v2Soft(context)),
                ],
                const SizedBox(height: 12),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      item.text,
                      style: v2Body(context, size: 16.5).copyWith(height: 1.9),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: V2Colors.emerald,
                          foregroundColor: PColors.ivory,
                          minimumSize: const Size(0, 50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () =>
                            v2Copy(context, item.text, 'نُسخ النص'),
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        label: const Text(
                          'نسخ النص',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: V2Colors.emerald,
                          minimumSize: const Size(0, 50),
                          side: const BorderSide(color: V2Colors.emerald),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () async {
                          favorite = await v2ToggleFavorite(prefs, item);
                          setSheetState(() {});
                        },
                        icon: Icon(
                          favorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 20,
                        ),
                        label: Text(
                          favorite ? 'في المفضلة' : 'أضف للمفضلة',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// التقويم الهجري.
// ---------------------------------------------------------------------------

class IslamicCalendarScreen extends StatefulWidget {
  const IslamicCalendarScreen({super.key});

  @override
  State<IslamicCalendarScreen> createState() => _IslamicCalendarScreenState();
}

class _IslamicCalendarScreenState extends State<IslamicCalendarScreen> {
  int _year = 1448;
  int _month = 1;
  int? _selectedDay;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final today = v2HijriOf(DateTime.now(), AppScope.of(context).prefs);
    _year = today.year;
    _month = today.month;
    _selectedDay = today.day;
  }

  void _shiftMonth(int delta) {
    setState(() {
      var m = _month + delta;
      var y = _year;
      while (m < 1) {
        m += 12;
        y--;
      }
      while (m > 12) {
        m -= 12;
        y++;
      }
      _month = m;
      _year = y;
      _selectedDay = null;
    });
  }

  void _goToday() {
    final today = v2HijriOf(DateTime.now(), AppScope.of(context).prefs);
    setState(() {
      _year = today.year;
      _month = today.month;
      _selectedDay = today.day;
    });
  }

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    final adjust = v2HijriAdjust(prefs);
    final todayHijri = v2HijriOf(DateTime.now(), prefs);
    final length = v2HijriMonthLength(_year, _month);
    // أول الشهر ميلاديًا (مع عكس تعديل المستخدم كي يطابق العرض).
    final firstGregorian = v2GregorianOfHijri(
      _year,
      _month,
      1,
    ).subtract(Duration(days: adjust));
    final lastGregorian = firstGregorian.add(Duration(days: length - 1));
    // الأسبوع يبدأ الأحد (weekday: الاثنين=1 .. الأحد=7).
    final leadingBlanks = firstGregorian.weekday % 7;
    final dark = v2IsDark(context);

    DateTime gregorianOf(int hijriDay) =>
        firstGregorian.add(Duration(days: hijriDay - 1));

    return V2Scaffold(
      title: 'التقويم الهجري',
      children: [
        V2GradientHeader(
          icon: Icons.calendar_month_rounded,
          title:
              '${todayHijri.day} ${hijriMonths[todayHijri.month - 1]} '
              '${todayHijri.year} هـ',
          subtitle: v2GregorianText(DateTime.now()),
          trailing: TextButton(
            onPressed: _goToday,
            style: TextButton.styleFrom(
              backgroundColor: PColors.ivory.withValues(alpha: 0.18),
              foregroundColor: PColors.ivory,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'اليوم',
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    // في RTL: السابق يمينًا.
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_right_rounded),
                    color: V2Colors.emerald,
                    tooltip: 'الشهر السابق',
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${hijriMonths[_month - 1]} $_year هـ',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: dark ? V2Colors.nightText : V2Colors.ink,
                          ),
                        ),
                        Text(
                          '${firstGregorian.day} '
                          '${v2GregorianMonths[firstGregorian.month - 1]} '
                          '${firstGregorian.year} — ${lastGregorian.day} '
                          '${v2GregorianMonths[lastGregorian.month - 1]} '
                          '${lastGregorian.year}',
                          textAlign: TextAlign.center,
                          style: v2Soft(context, size: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_left_rounded),
                    color: V2Colors.emerald,
                    tooltip: 'الشهر التالي',
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final name in const [
                    'أحد',
                    'اثنين',
                    'ثلاثاء',
                    'أربعاء',
                    'خميس',
                    'جمعة',
                    'سبت',
                  ])
                    Expanded(
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          color: name == 'جمعة'
                              ? V2Colors.emerald
                              : (dark ? V2Colors.nightSoft : V2Colors.inkSoft),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 0.82,
                ),
                itemCount: leadingBlanks + length,
                itemBuilder: (context, index) {
                  if (index < leadingBlanks) return const SizedBox.shrink();
                  final day = index - leadingBlanks + 1;
                  final gregorian = gregorianOf(day);
                  final isToday =
                      _year == todayHijri.year &&
                      _month == todayHijri.month &&
                      day == todayHijri.day;
                  final isFriday = gregorian.weekday == DateTime.friday;
                  final occasion = v2Occasions[(_month, day)];
                  final white = v2IsWhiteDay(day);
                  final selected = _selectedDay == day;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _selectedDay = day),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isToday
                            ? V2Colors.emerald
                            : selected
                            ? V2Colors.emerald.withValues(alpha: 0.14)
                            : isFriday
                            ? V2Colors.emerald.withValues(alpha: 0.07)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: selected && !isToday
                            ? Border.all(color: V2Colors.emerald, width: 1.4)
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$day',
                            style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              height: 1.1,
                              color: isToday
                                  ? PColors.ivory
                                  : isFriday
                                  ? V2Colors.emeraldDeep
                                  : (dark ? V2Colors.nightText : V2Colors.ink),
                            ),
                          ),
                          Text(
                            '${gregorian.day}/${gregorian.month}',
                            style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 9.5,
                              height: 1.1,
                              color: isToday
                                  ? PColors.ivory.withValues(alpha: 0.85)
                                  : (dark
                                        ? V2Colors.nightSoft
                                        : V2Colors.inkSoft),
                            ),
                          ),
                          SizedBox(
                            height: 7,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (occasion != null)
                                  _dot(
                                    isToday
                                        ? PColors.ivory
                                        : V2Colors.emeraldDeep,
                                  ),
                                if (white)
                                  _dot(
                                    isToday
                                        ? PColors.ivory
                                        : V2Colors.emeraldBright,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _legend(V2Colors.emeraldDeep, 'مناسبة'),
                  _legend(V2Colors.emeraldBright, 'أيام بيض (13–15)'),
                  Text(
                    'الخلفية الخفيفة: يوم الجمعة',
                    style: v2Soft(context, size: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_selectedDay != null) ...[
          const SizedBox(height: 14),
          _dayDetail(context, gregorianOf(_selectedDay!)),
        ],
        const V2SectionTitle('تعديل التاريخ الهجري'),
        V2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'التقويم هنا حسابي (جدولي) وقد يختلف يومًا عن رؤية '
                'الهلال في بلدك. عدّله ليطابق الإعلان الرسمي:',
                style: v2Body(context),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final value in const [-1, 0, 1]) ...[
                    Expanded(
                      child: ChoiceChip(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 12,
                        ),
                        label: Text(
                          value == 0
                              ? 'دون تعديل'
                              : value > 0
                              ? 'يوم +1'
                              : 'يوم −1',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        selected: adjust == value,
                        selectedColor: V2Colors.emerald,
                        labelStyle: TextStyle(
                          color: adjust == value
                              ? PColors.ivory
                              : (dark ? V2Colors.nightText : V2Colors.ink),
                        ),
                        onSelected: (_) async {
                          await prefs.setInt(v2HijriAdjustKey, value);
                          if (mounted) setState(() {});
                        },
                      ),
                    ),
                    if (value != 1) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dot(Color color) => Container(
    width: 5,
    height: 5,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _dot(color),
      const SizedBox(width: 4),
      Text(label, style: v2Soft(context, size: 12)),
    ],
  );

  Widget _dayDetail(BuildContext context, DateTime gregorian) {
    final day = _selectedDay!;
    final occasion = v2Occasions[(_month, day)];
    final notes = <String>[
      ?occasion,
      if (v2IsWhiteDay(day)) 'من الأيام البيض — يُستحب صيامها',
      if (gregorian.weekday == DateTime.friday)
        'يوم الجمعة — سورة الكهف والصلاة على النبي ﷺ',
    ];
    return V2Card(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: V2Colors.emerald.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.event_rounded,
              color: V2Colors.emerald,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$day ${hijriMonths[_month - 1]} $_year هـ',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 16.5,
                    color: v2IsDark(context)
                        ? V2Colors.nightText
                        : V2Colors.ink,
                  ),
                ),
                Text(v2GregorianText(gregorian), style: v2Soft(context)),
                for (final note in notes) ...[
                  const SizedBox(height: 4),
                  Text(
                    '• $note',
                    style: v2Body(context, size: 13.5).copyWith(
                      color: V2Colors.emeraldDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// رمضان: إمساك وإفطار بعدّادات حية وتقدّم الشهر والختمة.
// ---------------------------------------------------------------------------

class RamadanScreen extends StatefulWidget {
  const RamadanScreen({super.key});

  @override
  State<RamadanScreen> createState() => _RamadanScreenState();
}

class _RamadanScreenState extends State<RamadanScreen> {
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
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:'
        '${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final prefs = app.prefs;
    final imsakMinutes = (prefs.getInt(v2ImsakMinutesKey) ?? 10).clamp(0, 30);
    final hijri = v2HijriOf(_now, prefs);
    final inRamadan = hijri.month == 9;
    final ramadanLength = v2HijriMonthLength(
      inRamadan || hijri.month < 9 ? hijri.year : hijri.year + 1,
      9,
    );

    PrayerEvent eventOf(DateTime date, String key) => prayerEventsForDay(
      date: date,
      wilaya: app.wilaya,
      method: app.method,
      asrFactor: app.asrFactor,
    ).firstWhere((e) => e.info.key == key);

    final today = DateTime(_now.year, _now.month, _now.day);
    final fajr = eventOf(today, 'fajr');
    final maghrib = eventOf(today, 'maghrib');
    final imsakAt = fajr.at.subtract(Duration(minutes: imsakMinutes));

    final String phaseLabel;
    final DateTime target;
    if (_now.isBefore(imsakAt)) {
      phaseLabel = 'المتبقي حتى الإمساك';
      target = imsakAt;
    } else if (_now.isBefore(maghrib.at)) {
      phaseLabel = 'المتبقي حتى الإفطار';
      target = maghrib.at;
    } else {
      phaseLabel = 'المتبقي حتى إمساك الغد';
      target = eventOf(
        today.add(const Duration(days: 1)),
        'fajr',
      ).at.subtract(Duration(minutes: imsakMinutes));
    }

    // أيام حتى رمضان القادم (إن لم نكن فيه).
    int? daysToRamadan;
    if (!inRamadan) {
      final year = hijri.month < 9 ? hijri.year : hijri.year + 1;
      final start = v2GregorianOfHijri(
        year,
        9,
        1,
      ).subtract(Duration(days: v2HijriAdjust(prefs)));
      daysToRamadan = DateTime(
        start.year,
        start.month,
        start.day,
      ).difference(today).inDays;
    }

    final bookmark = app.bookmark;
    final khatma = bookmark == null
        ? null
        : _khatmaProgress(bookmark.surah, bookmark.ayah);

    return V2Scaffold(
      title: 'رمضان',
      children: [
        V2GradientHeader(
          icon: Icons.calendar_month_rounded,
          title: inRamadan
              ? 'رمضان مبارك — اليوم ${hijri.day} من $ramadanLength'
              : 'الاستعداد لرمضان',
          subtitle: inRamadan
              ? 'تبقّى ${ramadanLength - hijri.day} يومًا على نهاية الشهر '
                    '(تقويم حسابي)'
              : 'اليوم ${hijri.day} ${hijriMonths[hijri.month - 1]} '
                    '${hijri.year} هـ — رمضان بعد $daysToRamadan يومًا '
                    '(تقدير حسابي)',
        ),
        if (inRamadan) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: hijri.day / ramadanLength,
              minHeight: 10,
              backgroundColor: V2Colors.emerald.withValues(alpha: 0.15),
              color: V2Colors.emerald,
            ),
          ),
        ],
        const SizedBox(height: 14),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              Text(phaseLabel, style: v2Soft(context, size: 14)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _countdown(target.difference(_now)),
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 44,
                    height: 1.1,
                    color: V2Colors.emeraldDeep,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                'في ${app.wilaya.name} — ${v2GregorianText(_now)}',
                textAlign: TextAlign.center,
                style: v2Soft(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _timeCard(
                context,
                icon: Icons.dark_mode_rounded,
                label: 'الإمساك',
                time: formatTime(fajr.hours - imsakMinutes / 60),
                note: 'قبل الفجر بـ$imsakMinutes دقيقة',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _timeCard(
                context,
                icon: Icons.wb_twilight_rounded,
                label: 'الإفطار (المغرب)',
                time: maghrib.timeText,
                note: 'الفجر ${fajr.timeText}',
              ),
            ),
          ],
        ),
        const V2SectionTitle('ضبط وقت الإمساك'),
        V2Card(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'دقائق قبل الفجر',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        color: v2IsDark(context)
                            ? V2Colors.nightText
                            : V2Colors.ink,
                      ),
                    ),
                    Text(
                      'احتياط للإمساك قبل أذان الفجر',
                      style: v2Soft(context),
                    ),
                  ],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: imsakMinutes <= 0
                    ? null
                    : () async {
                        await prefs.setInt(v2ImsakMinutesKey, imsakMinutes - 1);
                        if (mounted) setState(() {});
                      },
                icon: const Icon(Icons.remove_circle_outline_rounded),
                color: V2Colors.emerald,
              ),
              Text(
                '$imsakMinutes',
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: V2Colors.emeraldDeep,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: imsakMinutes >= 30
                    ? null
                    : () async {
                        await prefs.setInt(v2ImsakMinutesKey, imsakMinutes + 1);
                        if (mounted) setState(() {});
                      },
                icon: const Icon(Icons.add_circle_outline_rounded),
                color: V2Colors.emerald,
              ),
            ],
          ),
        ),
        const V2SectionTitle('ختمة القرآن'),
        V2Card(
          child: khatma == null
              ? Text(
                  'لا علامة قراءة محفوظة بعد. افتح المصحف وحدّد علامة '
                  '«أكمل من حيث توقفت» لتظهر نسبة ختمتك هنا.',
                  style: v2Body(context),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          color: V2Colors.emerald,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'وصلت إلى سورة '
                            '${surahs[bookmark!.surah - 1].name} — '
                            'الآية ${bookmark.ayah}',
                            style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: v2IsDark(context)
                                  ? V2Colors.nightText
                                  : V2Colors.ink,
                            ),
                          ),
                        ),
                        Text(
                          '${(khatma * 100).round()}٪',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: V2Colors.emeraldDeep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: khatma,
                        minHeight: 9,
                        backgroundColor: V2Colors.emerald.withValues(
                          alpha: 0.15,
                        ),
                        color: V2Colors.emerald,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'نحو ${(khatma * 30).toStringAsFixed(1)} جزء من 30 — '
                      'نسبة تقريبية محسوبة من علامة المصحف وعدد الآيات. '
                      '${inRamadan ? 'لإتمام الختمة في رمضان اقرأ نحو '
                                '${((1 - khatma) * 30 / math.max(1, ramadanLength - hijri.day + 1)).toStringAsFixed(1)} جزء يوميًا.' : ''}',
                      style: v2Soft(context),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _timeCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String time,
    required String note,
  }) {
    return V2Card(
      child: Column(
        children: [
          Icon(icon, color: V2Colors.emerald, size: 30),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: v2Soft(context, size: 13.5),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              time,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: 'Tajawal',
                fontWeight: FontWeight.w800,
                fontSize: 27,
                color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            note,
            textAlign: TextAlign.center,
            style: v2Soft(context, size: 12),
          ),
        ],
      ),
    );
  }
}

/// نسبة الختمة من موضع العلامة (آيات متراكمة / مجموع الآيات).
double _khatmaProgress(int surah, int ayah) {
  var done = 0;
  var total = 0;
  for (final s in surahs) {
    total += s.ayahCount;
    if (s.number < surah) done += s.ayahCount;
  }
  done += ayah.clamp(0, surahs[surah - 1].ayahCount);
  return total == 0 ? 0 : (done / total).clamp(0, 1);
}

// ---------------------------------------------------------------------------
// يوم الجمعة: الكهف، الصلاة على النبي ﷺ، سنن اليوم، بطاقة مشاركة.
// ---------------------------------------------------------------------------

class FridayScreen extends StatefulWidget {
  const FridayScreen({super.key, this.onOpenKahf});

  /// فتح سورة الكهف في المصحف (يمرّره المنسّق/«المزيد»).
  /// إن غاب يبقى الزر معطّلًا بصدق بدل ادّعاء فتح شيء.
  final VoidCallback? onOpenKahf;

  @override
  State<FridayScreen> createState() => _FridayScreenState();
}

class _FridayScreenState extends State<FridayScreen> {
  static const _sunnahs = [
    'قراءة سورة الكهف',
    'الإكثار من الصلاة على النبي ﷺ',
    'الغسل والتطيّب ولبس أحسن الثياب',
    'التبكير إلى صلاة الجمعة',
    'تحرّي ساعة الإجابة والدعاء فيها',
    'قراءة سورة الملك قبل النوم',
  ];

  static const _shareText =
      '﴿إِنَّ ٱللَّهَ وَمَلَٰٓئِكَتَهُۥ يُصَلُّونَ عَلَى ٱلنَّبِىِّ ۚ '
      'يَٰٓأَيُّهَا ٱلَّذِينَ ءَامَنُوا۟ صَلُّوا۟ عَلَيْهِ وَسَلِّمُوا۟ '
      'تَسْلِيمًا﴾\n'
      'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ ﷺ\n'
      'جمعة مباركة — لا تنسَ سورة الكهف والصلاة على النبي ﷺ';

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    final now = DateTime.now();
    final isFriday = now.weekday == DateTime.friday;
    final hijri = v2HijriOf(now, prefs);
    final count = prefs.getInt(v2SalawatKey(now)) ?? 0;
    final goal = prefs.getInt(v2SalawatGoalKey) ?? 100;
    final checks = _loadChecks(prefs, now);

    return V2Scaffold(
      title: 'يوم الجمعة',
      children: [
        V2GradientHeader(
          icon: Icons.mosque_rounded,
          title: isFriday ? 'جمعة مباركة' : 'سنن يوم الجمعة',
          subtitle: isFriday
              ? '${hijri.day} ${hijriMonths[hijri.month - 1]} '
                    '${hijri.year} هـ — خير يوم طلعت عليه الشمس'
              : 'اليوم ${arabicWeekdays[now.weekday - 1]} — '
                    'استعدّ للجمعة القادمة بهذه السنن',
        ),
        const SizedBox(height: 14),
        V2Card(
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: V2Colors.emerald.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.menu_book_rounded,
                  color: V2Colors.emerald,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سورة الكهف',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                        color: v2IsDark(context)
                            ? V2Colors.nightText
                            : V2Colors.ink,
                      ),
                    ),
                    Text(
                      '«من قرأ سورة الكهف في يوم الجمعة أضاء له من '
                      'النور ما بين الجمعتين»',
                      style: v2Soft(context),
                    ),
                  ],
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: V2Colors.emerald,
                  foregroundColor: PColors.ivory,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: widget.onOpenKahf,
                child: const Text(
                  'اقرأ الآن',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const V2SectionTitle('الصلاة على النبي ﷺ'),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              Text(
                'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  height: 1.7,
                  color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                button: true,
                label: 'عدّ الصلاة على النبي ﷺ',
                child: GestureDetector(
                  onTap: () async {
                    await HapticFeedback.lightImpact();
                    await prefs.setInt(v2SalawatKey(now), count + 1);
                    if (mounted) setState(() {});
                  },
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: PColors.navy,
                      border: Border.all(
                        color: PColors.gold.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 40,
                            height: 1.05,
                            color: PColors.ivory,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          'من $goal اليوم — انقر للعدّ',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12.5,
                            color: PColors.ivory.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: goal == 0 ? 0 : (count / goal).clamp(0, 1),
                  minHeight: 9,
                  backgroundColor: V2Colors.emerald.withValues(alpha: 0.15),
                  color: V2Colors.emerald,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text('الهدف اليومي: ', style: v2Soft(context)),
                  for (final g in const [100, 500, 1000]) ...[
                    ChoiceChip(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 12,
                      ),
                      label: Text(
                        '$g',
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      selected: goal == g,
                      selectedColor: V2Colors.emerald,
                      labelStyle: TextStyle(
                        color: goal == g
                            ? PColors.ivory
                            : (v2IsDark(context)
                                  ? V2Colors.nightText
                                  : V2Colors.ink),
                      ),
                      onSelected: (_) async {
                        await prefs.setInt(v2SalawatGoalKey, g);
                        if (mounted) setState(() {});
                      },
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton(
                    tooltip: 'تصفير عدّاد اليوم',
                    onPressed: count == 0
                        ? null
                        : () async {
                            await prefs.setInt(v2SalawatKey(now), 0);
                            if (mounted) setState(() {});
                          },
                    icon: const Icon(Icons.restart_alt_rounded),
                    color: V2Colors.emerald,
                  ),
                ],
              ),
            ],
          ),
        ),
        const V2SectionTitle('سنن الجمعة اليوم'),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < _sunnahs.length; i++)
                CheckboxListTile(
                  value: checks[i],
                  activeColor: V2Colors.emerald,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  title: Text(
                    _sunnahs[i],
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      decoration: checks[i] ? TextDecoration.lineThrough : null,
                      color: checks[i]
                          ? (v2IsDark(context)
                                ? V2Colors.nightSoft
                                : V2Colors.inkSoft)
                          : (v2IsDark(context)
                                ? V2Colors.nightText
                                : V2Colors.ink),
                    ),
                  ),
                  onChanged: (value) async {
                    final next = [...checks];
                    next[i] = value ?? false;
                    await prefs.setString(
                      v2FridayChecklistKey(now),
                      jsonEncode(next),
                    );
                    if (mounted) setState(() {});
                  },
                ),
            ],
          ),
        ),
        const V2SectionTitle('بطاقة مشاركة'),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PColors.navy,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: PColors.gold.withValues(alpha: 0.45)),
          ),
          child: Column(
            children: [
              const Icon(Icons.mosque_rounded, color: PColors.ivory, size: 36),
              const SizedBox(height: 10),
              Text(
                _shareText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 17.5,
                  height: 1.9,
                  color: PColors.ivory,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: PColors.ivory,
                  foregroundColor: PColors.navy,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => v2Copy(
                  context,
                  _shareText,
                  'نُسخت بطاقة الجمعة — الصقها أين تشاء',
                ),
                icon: const Icon(Icons.copy_rounded, size: 20),
                label: const Text(
                  'نسخ البطاقة للمشاركة',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<bool> _loadChecks(SharedPreferences prefs, DateTime day) {
    final raw = prefs.getString(v2FridayChecklistKey(day));
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        if (list.length == _sunnahs.length) {
          return [for (final e in list) e == true];
        }
      } catch (_) {}
    }
    return List.filled(_sunnahs.length, false);
  }
}

// ---------------------------------------------------------------------------
// البحث في الأذكار والسور والفوائد.
// ---------------------------------------------------------------------------

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = normalizeArabic(_query);
    final dark = v2IsDark(context);

    final dhikrHits = <(AdhkarSection, int, DhikrItem)>[
      if (q.isNotEmpty)
        for (final section in adhkarSections)
          for (var i = 0; i < section.items.length; i++)
            if (_matches(q, section.items[i])) (section, i, section.items[i]),
    ];
    final surahHits = q.isEmpty ? const <SurahMeta>[] : searchSurahs(_query);
    final faidaHits = <DailyDhikr>[
      if (q.isNotEmpty)
        for (final d in dailyAdhkar)
          if (normalizeArabic(d.text).contains(q) ||
              normalizeArabic(d.source).contains(q))
            d,
    ];
    final total = dhikrHits.length + surahHits.length + faidaHits.length;

    return V2Scaffold(
      title: 'البحث',
      children: [
        TextField(
          autofocus: true,
          textInputAction: TextInputAction.search,
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 16,
            color: dark ? V2Colors.nightText : V2Colors.ink,
          ),
          decoration: InputDecoration(
            hintText: 'ابحث في الأذكار والسور والفوائد…',
            hintStyle: TextStyle(
              fontFamily: 'Tajawal',
              color: dark ? V2Colors.nightSoft : V2Colors.inkSoft,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: V2Colors.emerald,
            ),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => setState(() => _query = ''),
                  ),
            filled: true,
            fillColor: dark ? V2Colors.darkCard : PColors.ivorySoft,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(
                color: dark ? V2Colors.nightLine : V2Colors.line,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide(
                color: dark ? V2Colors.nightLine : V2Colors.line,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: V2Colors.emerald, width: 1.6),
            ),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        if (q.isEmpty) ...[
          const SizedBox(height: 18),
          V2Card(
            child: Column(
              children: [
                const Icon(
                  Icons.search_rounded,
                  color: V2Colors.emerald,
                  size: 40,
                ),
                const SizedBox(height: 10),
                Text(
                  'ابحث بكلمة من الذكر أو اسم سورة أو رقمها.\n'
                  'البحث يتجاهل التشكيل والهمزات.',
                  textAlign: TextAlign.center,
                  style: v2Body(context),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final sample in const [
                      'آية الكرسي',
                      'الكهف',
                      'استغفر',
                      'لا حول',
                      'الملك',
                    ])
                      ActionChip(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        label: Text(
                          sample,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => setState(() => _query = sample),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ] else if (total == 0) ...[
          const SizedBox(height: 18),
          V2Card(
            child: Text(
              'لا نتائج عن «$_query» في الأذكار والسور والفوائد '
              'المحفوظة في التطبيق. جرّب كلمة أقصر.',
              textAlign: TextAlign.center,
              style: v2Body(context),
            ),
          ),
        ] else ...[
          if (dhikrHits.isNotEmpty) ...[
            V2SectionTitle('الأذكار (${dhikrHits.length})'),
            for (final (section, index, item) in dhikrHits.take(40)) ...[
              _resultCard(
                context,
                icon: Icons.auto_stories_rounded,
                title: item.title,
                subtitle: '${section.title} — يُقال ${item.count} مرة',
                preview: item.text,
                onTap: () => v2ShowTextSheet(
                  context,
                  item: V2Favorite(
                    type: 'dhikr',
                    id: '${section.key}:$index',
                    title: item.title,
                    text: item.text,
                  ),
                  subtitle:
                      '${section.title} — يُقال ${item.count} مرة'
                      '${item.note.isEmpty ? '' : '\n${item.note}'}',
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
          if (surahHits.isNotEmpty) ...[
            V2SectionTitle('السور (${surahHits.length})'),
            for (final surah in surahHits.take(30)) ...[
              _resultCard(
                context,
                icon: Icons.menu_book_rounded,
                title: 'سورة ${surah.name}',
                subtitle:
                    'رقمها ${surah.number} — ${surah.ayahCount} آية — '
                    '${surah.revelation}',
                preview: null,
                onTap: () => v2ShowTextSheet(
                  context,
                  item: V2Favorite(
                    type: 'surah',
                    id: '${surah.number}',
                    title: 'سورة ${surah.name}',
                    text:
                        'سورة ${surah.name} — رقمها ${surah.number} في '
                        'المصحف، آياتها ${surah.ayahCount}، '
                        'وهي سورة ${surah.revelation}. '
                        'افتحها من قسم المصحف لقراءتها كاملة.',
                  ),
                  subtitle: '${surah.ayahCount} آية — ${surah.revelation}',
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
          if (faidaHits.isNotEmpty) ...[
            V2SectionTitle('فوائد وآيات (${faidaHits.length})'),
            for (final d in faidaHits) ...[
              _resultCard(
                context,
                icon: Icons.lightbulb_outline_rounded,
                title: d.source,
                subtitle: 'فائدة قصيرة',
                preview: d.text,
                onTap: () => v2ShowTextSheet(
                  context,
                  item: V2Favorite(
                    type: 'faida',
                    id: d.source,
                    title: d.source,
                    text: d.text,
                  ),
                  subtitle: 'فائدة قصيرة',
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ],
    );
  }

  bool _matches(String normalizedQuery, DhikrItem item) =>
      normalizeArabic(item.title).contains(normalizedQuery) ||
      normalizeArabic(item.text).contains(normalizedQuery) ||
      normalizeArabic(item.note).contains(normalizedQuery);

  Widget _resultCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String? preview,
    required VoidCallback onTap,
  }) {
    return V2Card(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: V2Colors.emerald.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: V2Colors.emerald, size: 25),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: v2IsDark(context)
                        ? V2Colors.nightText
                        : V2Colors.ink,
                  ),
                ),
                Text(subtitle, style: v2Soft(context, size: 12.5)),
                if (preview != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: v2Body(context, size: 13.5),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: V2Colors.emerald),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// المفضلة.
// ---------------------------------------------------------------------------

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  static const _typeLabels = {
    'dhikr': 'ذكر',
    'surah': 'سورة',
    'faida': 'فائدة',
    'friday': 'جمعة',
  };

  static const _typeIcons = {
    'dhikr': Icons.auto_stories_rounded,
    'surah': Icons.menu_book_rounded,
    'faida': Icons.lightbulb_outline_rounded,
    'friday': Icons.mosque_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final prefs = AppScope.of(context).prefs;
    final items = v2LoadFavorites(prefs);

    return V2Scaffold(
      title: 'المفضلة',
      children: [
        V2GradientHeader(
          icon: Icons.favorite_rounded,
          title: 'مفضلتي',
          subtitle: items.isEmpty
              ? 'أذكارك وسورك المحفوظة في مكان واحد'
              : '${items.length} عنصرًا محفوظًا على هذا الجهاز',
        ),
        const SizedBox(height: 14),
        if (items.isEmpty)
          V2Card(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                const Icon(
                  Icons.favorite_border_rounded,
                  color: V2Colors.emerald,
                  size: 44,
                ),
                const SizedBox(height: 12),
                Text(
                  'لا مفضلة بعد',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: v2IsDark(context)
                        ? V2Colors.nightText
                        : V2Colors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'ابحث عن ذكر أو سورة من شاشة البحث ثم اضغط '
                  '«أضف للمفضلة» ليظهر هنا.',
                  textAlign: TextAlign.center,
                  style: v2Soft(context),
                ),
              ],
            ),
          )
        else
          for (final item in items) ...[
            V2Card(
              onTap: () async {
                await v2ShowTextSheet(
                  context,
                  item: item,
                  subtitle: _typeLabels[item.type] ?? item.type,
                );
                if (mounted) setState(() {});
              },
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: V2Colors.emerald.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _typeIcons[item.type] ?? Icons.favorite_rounded,
                      color: V2Colors.emerald,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 15.5,
                            color: v2IsDark(context)
                                ? V2Colors.nightText
                                : V2Colors.ink,
                          ),
                        ),
                        Text(
                          _typeLabels[item.type] ?? item.type,
                          style: v2Soft(context, size: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: v2Body(context, size: 13.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'إزالة من المفضلة',
                    icon: const Icon(
                      Icons.favorite_rounded,
                      color: V2Colors.emerald,
                    ),
                    onPressed: () async {
                      await v2ToggleFavorite(prefs, item);
                      if (!context.mounted) return;
                      setState(() {});
                      v2Snack(context, 'أُزيل «${item.title}» من المفضلة');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// الإحصائيات: سلسلة، أذكار، مسبحة، ختمة، أعمدة أسبوعية حقيقية.
// ---------------------------------------------------------------------------

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final prefs = app.prefs;
    final now = DateTime.now();
    final morning = adhkarSectionByKey('morning');
    final evening = adhkarSectionByKey('evening');
    final todayProgress =
        (app.sectionProgress(morning) + app.sectionProgress(evening)) / 2;
    final tasbih = app.tasbih;
    final bookmark = app.bookmark;
    final khatma = bookmark == null
        ? null
        : _khatmaProgress(bookmark.surah, bookmark.ayah);
    final salawatToday = prefs.getInt(v2SalawatKey(now)) ?? 0;
    final favoritesCount = v2LoadFavorites(prefs).length;

    // نشاط آخر 7 أيام من مفاتيح التقدّم المحفوظة فعليًا
    // (متوسط الصباح/المساء لكل يوم) — لا أرقام مختلقة.
    final week = <({DateTime day, double value})>[
      for (var i = 6; i >= 0; i--)
        (
          day: DateTime(now.year, now.month, now.day - i),
          value:
              (app.sectionProgressForDay(
                    morning,
                    DateTime(now.year, now.month, now.day - i),
                  ) +
                  app.sectionProgressForDay(
                    evening,
                    DateTime(now.year, now.month, now.day - i),
                  )) /
              2,
        ),
    ];

    return V2Scaffold(
      title: 'الإحصائيات',
      children: [
        V2GradientHeader(
          icon: Icons.insights_rounded,
          title: 'سلسلة ${app.streakCount} يوم',
          subtitle: app.todayComplete
              ? 'أكملت أذكار الصباح والمساء اليوم — تقبّل الله'
              : 'أنجزت ${(todayProgress * 100).round()}٪ من أذكار '
                    'الصباح والمساء اليوم',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final done in app.last7Days)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsetsDirectional.only(start: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? PColors.ivory
                        : PColors.ivory.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) => GridView.count(
            crossAxisCount: constraints.maxWidth >= 560 ? 3 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: constraints.maxWidth >= 560 ? 1.05 : 1.28,
            children: [
              _statCard(
                context,
                icon: Icons.local_fire_department_rounded,
                value: '${app.streakCount}',
                label: 'يوم سلسلة حالية',
              ),
              _statCard(
                context,
                icon: Icons.check_circle_rounded,
                value: '${app.completedDays.length}',
                label: 'يوم مكتمل (صباح ومساء)',
              ),
              _statCard(
                context,
                icon: Icons.auto_stories_rounded,
                value: '${(todayProgress * 100).round()}٪',
                label: 'أذكار اليوم (صباح ومساء)',
              ),
              _statCard(
                context,
                icon: Icons.circle_outlined,
                value: '${tasbih.total}',
                label: 'مجموع المسبحة (${tasbih.cycles} دورة كاملة)',
              ),
              _statCard(
                context,
                icon: Icons.menu_book_rounded,
                value: khatma == null ? '—' : '${(khatma * 100).round()}٪',
                label: khatma == null
                    ? 'الختمة: لا علامة مصحف بعد'
                    : 'تقدّم الختمة (سورة '
                          '${surahs[bookmark!.surah - 1].name})',
              ),
              _statCard(
                context,
                icon: Icons.favorite_rounded,
                value: '$favoritesCount',
                label: 'عنصر في المفضلة',
              ),
            ],
          ),
        ),
        const V2SectionTitle('نشاط آخر 7 أيام'),
        V2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 150,
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _WeekBarsPainter(
                    values: [for (final d in week) d.value],
                    labels: [
                      for (final d in week)
                        arabicWeekdays[d.day.weekday - 1].substring(0, 3),
                    ],
                    dark: v2IsDark(context),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'نسبة إنجاز أذكار الصباح والمساء كل يوم، من '
                'تقدّمك المحفوظ على الجهاز.',
                style: v2Soft(context, size: 12.5),
              ),
            ],
          ),
        ),
        const V2SectionTitle('اليوم بالتفصيل'),
        V2Card(
          child: Column(
            children: [
              for (final section in adhkarSections) ...[
                _progressRow(
                  context,
                  section.title,
                  app.sectionProgress(section),
                ),
                if (section != adhkarSections.last) const SizedBox(height: 12),
              ],
              const Divider(height: 26),
              _infoRow(
                context,
                Icons.mosque_rounded,
                'الصلاة على النبي ﷺ اليوم',
                '$salawatToday مرة',
              ),
              const SizedBox(height: 10),
              _infoRow(
                context,
                Icons.circle_outlined,
                'المسبحة الآن',
                '${tasbih.phrase} — ${tasbih.count} من '
                    '${TasbihState.target}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String value,
    required String label,
  }) {
    return V2Card(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: V2Colors.emerald, size: 26),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 24,
              height: 1.1,
              color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(label, style: v2Soft(context, size: 12.5), maxLines: 2),
        ],
      ),
    );
  }

  Widget _progressRow(BuildContext context, String title, double value) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              minHeight: 8,
              backgroundColor: V2Colors.emerald.withValues(alpha: 0.15),
              color: V2Colors.emerald,
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 44,
          child: Text(
            '${(value * 100).round()}٪',
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: V2Colors.emeraldDeep,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _infoRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, color: V2Colors.emerald, size: 22),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: v2Body(context, size: 14))),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: v2IsDark(context) ? V2Colors.nightText : V2Colors.ink,
          ),
        ),
      ],
    );
  }
}

/// أعمدة أسبوعية مرسومة يدويًا (قيم 0..1 مع أسماء الأيام).
class _WeekBarsPainter extends CustomPainter {
  _WeekBarsPainter({
    required this.values,
    required this.labels,
    required this.dark,
  });

  final List<double> values;
  final List<String> labels;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const labelHeight = 20.0;
    final chartHeight = size.height - labelHeight;
    final slot = size.width / values.length;
    final barWidth = math.min(30.0, slot * 0.55);
    final track = Paint()
      ..color = V2Colors.emerald.withValues(alpha: dark ? 0.18 : 0.12);

    // خط أساس.
    canvas.drawLine(
      Offset(0, chartHeight),
      Offset(size.width, chartHeight),
      Paint()
        ..color = dark ? V2Colors.nightLine : V2Colors.line
        ..strokeWidth = 1.2,
    );

    for (var i = 0; i < values.length; i++) {
      // الأقدم يسارًا في الرسم، فيظهر اليوم أقصى اليمين كما في RTL.
      final cx = slot * i + slot / 2;
      final value = values[i].clamp(0.0, 1.0);
      final barHeight = math.max(4.0, chartHeight * value);
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(cx - barWidth / 2, 0, barWidth, chartHeight),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      canvas.drawRRect(rect, track);
      final filled = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          cx - barWidth / 2,
          chartHeight - barHeight,
          barWidth,
          barHeight,
        ),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
      );
      canvas.drawRRect(filled, Paint()..color = V2Colors.emeraldBright);
      final label = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 11,
            fontWeight: i == values.length - 1
                ? FontWeight.w800
                : FontWeight.w500,
            color: i == values.length - 1
                ? (dark ? PColors.goldBright : V2Colors.emeraldDeep)
                : (dark ? V2Colors.nightSoft : V2Colors.inkSoft),
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();
      label.paint(canvas, Offset(cx - label.width / 2, chartHeight + 4));
    }
  }

  @override
  bool shouldRepaint(_WeekBarsPainter old) =>
      old.values != values || old.dark != dark;
}
