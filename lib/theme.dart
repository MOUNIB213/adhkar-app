/// نظام تصميم Adhkar & Mawaqit v2.1.0 — هوية Premium ليلية:
/// Midnight Navy ‎#172B3B‎ أساسي، Deep Blue ‎#203D55‎، Warm Ivory
/// ‎#F3EFE5‎ خلفيات وبطاقات قراءة، Champagne Gold ‎#C7A66A‎ إضاءة
/// وتفاصيل، Muted Teal ‎#456F70‎ باعتدال شديد (نجاح/تأكيد فقط)،
/// وأبيض. نهاري عاجي/كحلي/ذهبي، وليلي Midnight Navy بنجوم هادئة.
///
/// زخارف إسلامية مرسومة برمجيًا (أقواس محراب/نجوم ثمانية/هلال/
/// فوانيس/أفق مسجد) عبر CustomPainter — دون صور ضخمة. أسماء
/// JColors/MColors والمكونات القديمة محفوظة للتوافق مع الشاشات،
/// لكن قيمها أعيدت صياغتها بالهوية الجديدة (لا أخضر مفرط).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

// ---------------------------------------------------------------------------
// ألوان الهوية
// ---------------------------------------------------------------------------

/// ألوان v2.1 الصريحة.
abstract final class PColors {
  static const navy = Color(0xFF172B3B); // Midnight Navy
  static const deepBlue = Color(0xFF203D55); // Deep Blue
  static const navyDeep = Color(0xFF0F1F2D);
  static const navyDarkest = Color(0xFF0B1824);
  static const ivory = Color(0xFFF3EFE5); // Warm Ivory
  static const ivorySoft = Color(0xFFF9F6EE);
  static const cardLight = Color(0xFFFFFDF7);
  static const gold = Color(0xFFC7A66A); // Champagne Gold
  static const goldBright = Color(0xFFE3C88F);
  static const goldDeep = Color(0xFFA9884E);
  static const teal = Color(0xFF456F70); // Muted Teal — باعتدال شديد
  static const ink = Color(0xFF172B3B);
  static const inkSoft = Color(0xFF5E6E7A);
  static const line = Color(0xFFE4DCC8);
  static const darkBg = Color(0xFF101F2D);
  static const darkCard = Color(0xFF1B3247);
  static const darkCardSoft = Color(0xFF203D55);
  static const nightLine = Color(0xFF2E4B64);
  static const nightText = Color(0xFFF3EFE5);
  static const nightSoft = Color(0xFFA9BCC9);

  /// تدرّج البطل الليلي (بطاقة الصلاة القادمة/الرؤوس).
  static const heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [PColors.skyTop, deepBlue, navy, navyDeep],
    stops: [0, 0.38, 0.72, 1],
  );

  /// توهّج فجر دافئ خفيف فوق التدرّج الليلي.
  static const dawnGlow = RadialGradient(
    center: Alignment(0, 1.15),
    radius: 1.1,
    colors: [Color(0x66E3C88F), Color(0x00E3C88F)],
  );

  static const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [goldBright, gold, goldDeep],
  );

  // بدائيات إضافية (كانت حرفية متناثرة في الشاشات).
  static const skyTop = Color(0xFF2A4E6B);
  static const dawnWarm = Color(0xFF4A4230);
  static const goldPale = Color(0xFFF6DFA6);
  static const goldSand = Color(0xFFD8C58F);
  static const kaabaSide = Color(0xFF2B2B2B);
  static const kaabaRoof = Color(0xFF3A3A3A);
  static const kaabaFront = Color(0xFF141414);
  static const errorLight = Color(0xFFB3261E);
  static const errorDark = Color(0xFFF0B4A6);
  static const onErrorDark = Color(0xFF601410);
  static const goldContainerLight = Color(0xFFF1E6CC);
  static const goldContainerDark = Color(0xFF3A3423);
  static const surfaceLowDark = Color(0xFF16293C);
  static const surfaceLowLight = Color(0xFFF7F2E4);
  static const surfaceHighLight = Color(0xFFEEE6D2);
  static const surfaceHighestDark = Color(0xFF2A4A66);
  static const surfaceHighestLight = Color(0xFFE7DCC2);
  static const outlineLight = Color(0xFFC9BFA4);
  static const sakuraSand = Color(0xFFEEE3CB);
}

/// اسم التطبيق وعنوانه الفرعي — مصدر واحد لكل الشاشات.
abstract final class AppBrand {
  static const name = 'ذكر';
  static const subtitle = 'أذكار ومواقيت الصلاة';
  static const tagline = 'طمأنينة قلب .. وراحة نفس';
}

// ---------------------------------------------------------------------------
// Tokens ثلاثية الطبقات: Primitive (PColors) ← Semantic (AppPalette)
// ← Component (Space/Radii/MotionTokens/CardTokens). لا ألوان حرفية
// خارج هذه الطبقة في الشاشات.
// ---------------------------------------------------------------------------

abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0;
  static const xl = 20.0, xxl = 24.0, xxxl = 32.0;
  static const page = 18.0; // هامش الصفحة الأفقي الموحّد
  static const sectionGap = 20.0;
}

abstract final class Radii {
  static const sm = 14.0, md = 20.0, lg = 26.0, xl = 30.0, pill = 999.0;
}

abstract final class MotionTokens {
  static const press = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 220);
  static const enter = Duration(milliseconds: 480);
  static const page = Duration(milliseconds: 360);
  static const staggerStep = Duration(milliseconds: 55);
  static const enterCurve = Curves.easeOutCubic;
  static const pressCurve = Curves.easeOut;
}

/// طبقة دلالية: معاني الألوان حسب الوضع (عاجي نهارًا/كحلي ليلًا).
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.page,
    required this.card,
    required this.cardRaised,
    required this.ink,
    required this.soft,
    required this.line,
    required this.goldLine,
    required this.onNavy,
    required this.onNavySoft,
  });

  final Color page, card, cardRaised, ink, soft, line, goldLine;
  final Color onNavy, onNavySoft;

  static const light = AppPalette(
    page: PColors.ivorySoft,
    card: PColors.cardLight,
    cardRaised: PColors.ivory,
    ink: PColors.ink,
    soft: PColors.inkSoft,
    line: PColors.line,
    goldLine: Color(0x59C7A66A),
    onNavy: PColors.ivory,
    onNavySoft: Color(0xCCF3EFE5),
  );
  static const dark = AppPalette(
    page: PColors.darkBg,
    card: PColors.darkCard,
    cardRaised: PColors.darkCardSoft,
    ink: PColors.nightText,
    soft: PColors.nightSoft,
    line: PColors.nightLine,
    goldLine: Color(0x47C7A66A),
    onNavy: PColors.ivory,
    onNavySoft: Color(0xCCF3EFE5),
  );

  @override
  AppPalette copyWith({
    Color? page,
    Color? card,
    Color? cardRaised,
    Color? ink,
    Color? soft,
    Color? line,
    Color? goldLine,
    Color? onNavy,
    Color? onNavySoft,
  }) => AppPalette(
    page: page ?? this.page,
    card: card ?? this.card,
    cardRaised: cardRaised ?? this.cardRaised,
    ink: ink ?? this.ink,
    soft: soft ?? this.soft,
    line: line ?? this.line,
    goldLine: goldLine ?? this.goldLine,
    onNavy: onNavy ?? this.onNavy,
    onNavySoft: onNavySoft ?? this.onNavySoft,
  );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      page: c(page, other.page),
      card: c(card, other.card),
      cardRaised: c(cardRaised, other.cardRaised),
      ink: c(ink, other.ink),
      soft: c(soft, other.soft),
      line: c(line, other.line),
      goldLine: c(goldLine, other.goldLine),
      onNavy: c(onNavy, other.onNavy),
      onNavySoft: c(onNavySoft, other.onNavySoft),
    );
  }
}

extension PaletteX on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark
          : AppPalette.light);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

/// طبقة المكونات: مواصفات البطاقة/الزر/التنقّل.
abstract final class CardTokens {
  static const radius = Radii.lg;
  static const padding = EdgeInsets.all(Space.lg);
  static List<BoxShadow> shadow(bool dark) => [
    BoxShadow(
      color: PColors.navyDarkest.withValues(alpha: dark ? 0.42 : 0.09),
      blurRadius: 26,
      offset: const Offset(0, 12),
    ),
    BoxShadow(
      color: PColors.gold.withValues(alpha: dark ? 0.10 : 0.06),
      blurRadius: 34,
      offset: const Offset(0, 4),
    ),
  ];
}

/// أسماء قديمة محفوظة للتوافق — قيمها بالهوية الجديدة.
class JColors {
  static const washi = PColors.ivorySoft;
  static const washiCard = PColors.cardLight;
  static const ai = PColors.navy;
  static const aiSoft = PColors.deepBlue;
  static const shu = PColors.gold; // لون التفعيل/التقدم الآن ذهبي
  static const gold = PColors.gold;
  static const sakura = PColors.sakuraSand;
  static const sakuraDeep = PColors.goldBright;
  static const sumi = PColors.darkBg;
  static const sumiCard = PColors.darkCard;
  static const ink = PColors.ink;
  static const inkSoft = PColors.inkSoft;
  static const paperLine = PColors.line;
  static const nightLine = PColors.nightLine;
  static const nightText = PColors.nightText;
  static const nightSoft = PColors.nightSoft;
}

/// أسماء v2 القديمة محفوظة للتوافق — لا زمردي بعد اليوم.
class MColors {
  static const emerald = PColors.navy;
  static const emeraldBright = PColors.deepBlue;
  static const emeraldDeep = PColors.navyDeep;
  static const emeraldDarkest = PColors.navyDarkest;
  static const sage = PColors.teal;
  static const warm = PColors.gold;
  static const warmSoft = PColors.goldContainerLight;
  static const mint = PColors.ivory;
  static const ivory = PColors.ivorySoft;
  static const darkBg = PColors.darkBg;
  static const darkCard = PColors.darkCard;
  static const heroGradient = PColors.heroGradient;
}

// ---------------------------------------------------------------------------
// الحركة: احترام إعداد تعطيل الحركة داخل التطبيق وReduce Motion بالنظام
// ---------------------------------------------------------------------------

abstract final class MotionPrefs {
  /// يُضبط من AppController (مفتاح adhkar:v21:reduceMotion).
  static final ValueNotifier<bool> reduceMotion = ValueNotifier<bool>(false);

  static bool enabled(BuildContext context) =>
      !reduceMotion.value && !MediaQuery.disableAnimationsOf(context);

  static Duration duration(
    BuildContext context,
    Duration normal, [
    Duration reduced = const Duration(milliseconds: 120),
  ]) => enabled(context) ? normal : reduced;
}

/// انتقال صفحة Shared-Axis خفيف: Fade + Slide (اتجاه RTL) + Scale طفيف.
PageRoute<T> premiumRoute<T>(WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (context, animation, secondary) => builder(context),
    transitionsBuilder: (context, animation, secondary, child) {
      if (!MotionPrefs.enabled(context)) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          // RTL: الصفحة الجديدة تدخل من جهة اليسار.
          position: Tween<Offset>(
            begin: const Offset(-0.07, 0.015),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.985, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _PremiumPageTransitionsBuilder extends PageTransitionsBuilder {
  const _PremiumPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!MotionPrefs.enabled(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-0.07, 0.015),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// ظهور تدريجي Fade/Slide عند بناء العنصر (مع تأخير متدرّج اختياري).
/// يحترم تعطيل الحركة، ويتوقف خارج الشاشة عبر TickerMode تلقائيًا.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 0.045),
  });

  final Widget child;
  final Duration delay;
  final Offset offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: MotionTokens.enter,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MotionPrefs.enabled(context)) {
      _controller.value = 1;
    } else if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: widget.offset,
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// دخول متدرّج (stagger) بترتيب العنصر — خطوة قصيرة ومقاطعة آمنة.
class StaggerIn extends StatelessWidget {
  const StaggerIn({super.key, required this.index, required this.child});
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) => FadeSlideIn(
    delay: MotionTokens.staggerStep * index.clamp(0, 7),
    child: child,
  );
}

/// Micro-interaction: انكماش طفيف عند اللمس دون سرقة نقرة الابن
/// (Listener لا يدخل حلبة الإيماءات).
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.scale = 0.97});
  final Widget child;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = MotionPrefs.enabled(context);
    return Listener(
      onPointerDown: (_) {
        if (enabled) setState(() => _pressed = true);
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: MotionTokens.press,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// الثيم
// ---------------------------------------------------------------------------

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? PColors.gold : PColors.navy,
    onPrimary: dark ? PColors.navy : PColors.ivory,
    primaryContainer: dark ? PColors.deepBlue : PColors.ivory,
    onPrimaryContainer: dark ? PColors.nightText : PColors.navy,
    secondary: PColors.gold,
    onSecondary: PColors.navy,
    secondaryContainer: dark
        ? PColors.goldContainerDark
        : PColors.goldContainerLight,
    onSecondaryContainer: dark ? PColors.goldBright : PColors.goldDeep,
    tertiary: PColors.teal,
    onTertiary: Colors.white,
    error: dark ? PColors.errorDark : PColors.errorLight,
    onError: dark ? PColors.onErrorDark : Colors.white,
    surface: dark ? PColors.darkCard : PColors.cardLight,
    onSurface: dark ? PColors.nightText : PColors.ink,
    surfaceContainerLowest: dark ? PColors.darkBg : PColors.ivorySoft,
    surfaceContainerLow: dark
        ? PColors.surfaceLowDark
        : PColors.surfaceLowLight,
    surfaceContainer: dark ? PColors.darkCard : PColors.ivory,
    surfaceContainerHigh: dark
        ? PColors.darkCardSoft
        : PColors.surfaceHighLight,
    surfaceContainerHighest: dark
        ? PColors.surfaceHighestDark
        : PColors.surfaceHighestLight,
    onSurfaceVariant: dark ? PColors.nightSoft : PColors.inkSoft,
    outline: dark ? PColors.nightLine : PColors.outlineLight,
    outlineVariant: dark ? PColors.nightLine : PColors.line,
    shadow: PColors.navyDarkest,
    scrim: PColors.navyDarkest,
    inverseSurface: dark ? PColors.ivory : PColors.navy,
    onInverseSurface: dark ? PColors.navy : PColors.ivory,
    inversePrimary: dark ? PColors.navy : PColors.goldBright,
  );
  final textColor = scheme.onSurface;
  final softColor = scheme.onSurfaceVariant;
  TextStyle ts(double size, FontWeight weight, [Color? color]) => TextStyle(
    fontFamily: 'Tajawal',
    fontSize: size,
    fontWeight: weight,
    color: color ?? textColor,
    height: 1.35,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? PColors.darkBg : PColors.ivorySoft,
    fontFamily: 'Tajawal',
    extensions: [dark ? AppPalette.dark : AppPalette.light],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _PremiumPageTransitionsBuilder(),
        TargetPlatform.iOS: _PremiumPageTransitionsBuilder(),
        TargetPlatform.linux: _PremiumPageTransitionsBuilder(),
        TargetPlatform.macOS: _PremiumPageTransitionsBuilder(),
        TargetPlatform.windows: _PremiumPageTransitionsBuilder(),
      },
    ),
    textTheme: TextTheme(
      displaySmall: ts(36, FontWeight.w800),
      headlineMedium: ts(26, FontWeight.w800),
      headlineSmall: ts(22, FontWeight.w800),
      titleLarge: ts(22, FontWeight.w800),
      titleMedium: ts(16.5, FontWeight.w700),
      titleSmall: ts(14.5, FontWeight.w700),
      bodyLarge: ts(16, FontWeight.w500),
      bodyMedium: ts(14.5, FontWeight.w500),
      bodySmall: ts(13, FontWeight.w500, softColor),
      labelLarge: ts(14.5, FontWeight.w700),
      labelMedium: ts(12.5, FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: textColor,
      titleTextStyle: ts(20, FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: dark ? PColors.gold : PColors.navy,
        foregroundColor: dark ? PColors.navy : PColors.ivory,
        disabledBackgroundColor: scheme.surfaceContainerHighest,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w800,
          fontSize: 15.5,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? PColors.goldBright : PColors.navy,
        minimumSize: const Size(0, 52),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.75)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
          fontSize: 15.5,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: dark ? PColors.goldBright : PColors.deepBlue,
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: textColor),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? PColors.surfaceLowDark : PColors.ivory,
      hintStyle: TextStyle(fontFamily: 'Tajawal', color: softColor),
      labelStyle: TextStyle(fontFamily: 'Tajawal', color: softColor),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: PColors.gold, width: 1.7),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? PColors.navyDeep : PColors.cardLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 78,
      indicatorColor: PColors.gold.withValues(alpha: dark ? 0.28 : 0.22),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.55)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          fontSize: 12.5,
          color: states.contains(WidgetState.selected)
              ? (dark ? PColors.goldBright : PColors.navy)
              : softColor,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: PColors.gold,
      linearTrackColor: dark
          ? PColors.nightLine
          : PColors.gold.withValues(alpha: 0.22),
      circularTrackColor: dark
          ? PColors.nightLine
          : PColors.gold.withValues(alpha: 0.22),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: PColors.gold,
      thumbColor: PColors.gold,
      inactiveTrackColor: dark
          ? PColors.nightLine
          : PColors.gold.withValues(alpha: 0.3),
      overlayColor: PColors.gold.withValues(alpha: 0.16),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (dark ? PColors.navy : Colors.white)
            : softColor,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? PColors.gold
            : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainer,
      selectedColor: dark ? PColors.gold : PColors.navy,
      checkmarkColor: dark ? PColors.navy : PColors.ivory,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: scheme.surfaceContainer,
        foregroundColor: textColor,
        selectedBackgroundColor: dark ? PColors.gold : PColors.navy,
        selectedForegroundColor: dark ? PColors.navy : PColors.ivory,
        side: BorderSide(color: scheme.outlineVariant),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: ts(15.5, FontWeight.w700),
      subtitleTextStyle: ts(12.5, FontWeight.w500, softColor),
      iconColor: dark ? PColors.goldBright : PColors.deepBlue,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.8),
      thickness: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? PColors.darkCard : PColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: ts(19, FontWeight.w800),
      contentTextStyle: ts(14.5, FontWeight.w500),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? PColors.darkCard : PColors.cardLight,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? PColors.deepBlue : PColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
        color: PColors.ivory,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.5)),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// مكونات البطاقات
// ---------------------------------------------------------------------------

/// بطاقة Premium: سطح عاجي/كحلي، حدّ ذهبي خفيف، ظل ناعم،
/// وانكماش لمسي اختياري عند وجود onTap.
class PremiumCard extends StatelessWidget {
  const PremiumCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.gradient,
    this.borderColor,
    this.radius = CardTokens.radius,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(radius);
    final card = Container(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? scheme.surface : null,
        borderRadius: borderRadius,
        border: Border.all(
          color:
              borderColor ??
              (dark
                  ? PColors.gold.withValues(alpha: 0.22)
                  : scheme.outlineVariant),
        ),
        boxShadow: CardTokens.shadow(dark),
      ),
      child: Stack(
        children: [
          // إطار داخلي ذهبي شعري — توقيع المرجع البصري.
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                margin: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    (radius - 5).clamp(0, 999),
                  ),
                  border: Border.all(
                    color: PColors.gold.withValues(alpha: dark ? 0.16 : 0.20),
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: borderRadius,
              onTap: onTap,
              child: Padding(
                padding: padding ?? CardTokens.padding,
                child: child,
              ),
            ),
          ),
        ],
      ),
    );
    return onTap == null ? card : PressableScale(child: card);
  }
}

/// بطاقة زجاجية (Glassmorphism مدروس — للعناصر فوق البطل فقط).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = 22,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final borderRadius = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            color: (dark ? PColors.deepBlue : Colors.white).withValues(
              alpha: dark ? 0.42 : 0.55,
            ),
            borderRadius: borderRadius,
            border: Border.all(
              color: PColors.gold.withValues(alpha: dark ? 0.45 : 0.55),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: borderRadius,
              onTap: onTap,
              child: Padding(
                padding: padding ?? const EdgeInsets.all(14),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// بطاقة القراءة العاجية (اسم قديم محفوظ).
class WashiCard extends StatelessWidget {
  const WashiCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) =>
      PremiumCard(padding: padding, child: child);
}

/// بطاقة عاجية بإطار ذهبي (ذكر اليوم/السلسلة) — ثابتة في الوضعين
/// كمرجع التصميم، ونصّها كحلي دائمًا لتباين مضمون.
class IvoryCard extends StatelessWidget {
  const IvoryCard({super.key, required this.child, this.padding, this.onTap});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: padding ?? const EdgeInsets.all(Space.xl),
      onTap: onTap,
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [PColors.ivorySoft, PColors.ivory, PColors.goldContainerLight],
      ),
      borderColor: PColors.gold.withValues(alpha: 0.75),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: PColors.ink),
        child: child,
      ),
    );
  }
}

/// بطاقة كحلية بحدّ ذهبي خفيف (أقسام الأذكار/بلاطات المواقيت).
class NavyCard extends StatelessWidget {
  const NavyCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.radius = CardTokens.radius,
    this.highlight = false,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double radius;
  final bool highlight;
  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: padding,
      onTap: onTap,
      radius: radius,
      gradient: PColors.heroGradient,
      borderColor: PColors.gold.withValues(alpha: highlight ? 0.95 : 0.38),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: PColors.ivory),
        child: child,
      ),
    );
  }
}

/// نص بتدرّج ذهبي (وقت الصلاة الكبير).
class GoldGradientText extends StatelessWidget {
  const GoldGradientText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;
  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (bounds) => const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [PColors.goldPale, PColors.goldBright, PColors.gold],
    ).createShader(bounds),
    child: Text(text, style: style.copyWith(color: Colors.white)),
  );
}

/// عنوان قسم مع خط ذهبي قصير ونجمة ثمانية صغيرة.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CustomPaint(
          size: const Size(18, 18),
          painter: EightPointStarPainter(color: PColors.gold),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?trailing,
      ],
    );
  }
}

/// فاصل ذهبي بنجمة وسطى.
class GoldDivider extends StatelessWidget {
  const GoldDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              PColors.gold.withValues(alpha: 0),
              PColors.gold.withValues(alpha: 0.7),
              PColors.gold.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: CustomPaint(
            size: const Size(16, 16),
            painter: EightPointStarPainter(color: PColors.gold),
          ),
        ),
        line,
      ],
    );
  }
}

/// ختم قوسي ذهبي فيه «ذكر» — شعار التطبيق (اسم قديم محفوظ).
class HankoSeal extends StatelessWidget {
  const HankoSeal({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: PColors.heroGradient,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * 0.5),
          topRight: Radius.circular(size * 0.5),
          bottomLeft: Radius.circular(size * 0.22),
          bottomRight: Radius.circular(size * 0.22),
        ),
        border: Border.all(color: PColors.gold, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: PColors.navy.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        margin: EdgeInsets.all(size * 0.07),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(size * 0.44),
            topRight: Radius.circular(size * 0.44),
            bottomLeft: Radius.circular(size * 0.17),
            bottomRight: Radius.circular(size * 0.17),
          ),
          border: Border.all(color: PColors.gold.withValues(alpha: 0.45)),
        ),
        alignment: Alignment.center,
        child: Text(
          AppBrand.name,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            fontSize: size * 0.4,
            color: PColors.goldBright,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// أيقونة Fluent 3D من الأصول (محفوظة كما هي).
class FluentIcon extends StatelessWidget {
  const FluentIcon(this.asset, {super.key, this.size = 40});
  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => Icon(Icons.image_not_supported, size: size),
    );
  }
}

// ---------------------------------------------------------------------------
// حلقة تقدّم ذهبية متحركة
// ---------------------------------------------------------------------------

class AnimatedRing extends StatelessWidget {
  const AnimatedRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 96,
    this.strokeWidth = 9,
    this.trackColor,
  });

  final double progress;
  final Widget child;
  final double size;
  final double strokeWidth;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final enabled = MotionPrefs.enabled(context);
    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress.clamp(0, 1)),
        duration: enabled ? const Duration(milliseconds: 650) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: _GoldRingPainter(
                progress: value,
                strokeWidth: strokeWidth,
                track: trackColor ?? PColors.gold.withValues(alpha: 0.22),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _GoldRingPainter extends CustomPainter {
  _GoldRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.track,
  });
  final double progress;
  final double strokeWidth;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2 + 1);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );
    if (progress <= 0) return;
    final shader = const SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: math.pi * 1.5,
      colors: [PColors.goldDeep, PColors.gold, PColors.goldBright],
    ).createShader(rect);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth,
    );
    // نقطة إضاءة عند رأس القوس.
    final angle = -math.pi / 2 + math.pi * 2 * progress.clamp(0, 1);
    final head = Offset(
      rect.center.dx + rect.width / 2 * math.cos(angle),
      rect.center.dy + rect.height / 2 * math.sin(angle),
    );
    canvas.drawCircle(
      head,
      strokeWidth * 0.42,
      Paint()..color = PColors.goldBright,
    );
  }

  @override
  bool shouldRepaint(_GoldRingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.track != track;
}

// ---------------------------------------------------------------------------
// رسّامون زخرفيون (CustomPainter)
// ---------------------------------------------------------------------------

/// نجمة ثمانية إسلامية (خاتم سليمان) مفرّغة.
class EightPointStarPainter extends CustomPainter {
  EightPointStarPainter({required this.color, this.strokeWidth = 1.6});
  final Color color;
  final double strokeWidth;

  static Path starPath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? radius : radius * 0.62;
      final a = -math.pi / 2 + i * math.pi / 8;
      final p = Offset(
        center.dx + r * math.cos(a),
        center.dy + r * math.sin(a),
      );
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 1;
    canvas.drawPath(
      starPath(center, radius),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(center, radius * 0.16, Paint()..color = color);
  }

  @override
  bool shouldRepaint(EightPointStarPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

/// نمط زخرفي خفيف: نجوم ثمانية وأقواس متناوبة.
class IslamicPatternPainter extends CustomPainter {
  IslamicPatternPainter({required this.color, this.spacing = 64});
  final Color color;
  final double spacing;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    var row = 0;
    for (var y = spacing / 2; y < size.height + spacing; y += spacing, row++) {
      final offset = row.isOdd ? spacing / 2 : 0.0;
      for (var x = offset; x < size.width + spacing; x += spacing) {
        canvas.drawPath(
          EightPointStarPainter.starPath(Offset(x, y), spacing * 0.3),
          stroke,
        );
        canvas.drawCircle(
          Offset(x + spacing / 2, y + spacing / 2),
          1.6,
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(IslamicPatternPainter old) =>
      old.color != color || old.spacing != spacing;
}

/// هلال ونجوم متلألئة بهدوء (t: 0..1 لدورة التلألؤ).
class CrescentStarsPainter extends CustomPainter {
  CrescentStarsPainter({
    this.crescentColor = PColors.goldBright,
    this.starColor = Colors.white,
    this.t = 0.5,
    this.starCount = 42,
    this.seed = 11,
    this.showCrescent = true,
  });

  final Color crescentColor;
  final Color starColor;
  final double t;
  final int starCount;
  final int seed;
  final bool showCrescent;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(seed);
    for (var i = 0; i < starCount; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final phase = rnd.nextDouble();
      final r = 0.8 + rnd.nextDouble() * 1.7;
      final twinkle =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin((t + phase) * math.pi * 2));
      final paint = Paint()
        ..color = starColor.withValues(alpha: 0.75 * twinkle);
      if (i % 7 == 0) {
        // نجمة رباعية متوهجة.
        final path = Path()
          ..moveTo(x, y - r * 3)
          ..quadraticBezierTo(x, y, x + r * 3, y)
          ..quadraticBezierTo(x, y, x, y + r * 3)
          ..quadraticBezierTo(x, y, x - r * 3, y)
          ..quadraticBezierTo(x, y, x, y - r * 3)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        canvas.drawCircle(Offset(x, y), r, paint);
      }
    }
    if (!showCrescent) return;
    // هلال ذهبي أعلى جهة البداية (يمين في RTL بصريًا عبر الموضع النسبي).
    final center = Offset(size.width * 0.82, size.height * 0.2);
    final radius = math.min(size.width, size.height) * 0.085;
    final crescent = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    final bite = Path()
      ..addOval(
        Rect.fromCircle(
          center: center.translate(radius * 0.42, -radius * 0.22),
          radius: radius * 0.86,
        ),
      );
    canvas.drawCircle(
      center,
      radius * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            crescentColor.withValues(alpha: 0.28),
            crescentColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 2.1)),
    );
    canvas.drawPath(
      Path.combine(PathOperation.difference, crescent, bite),
      Paint()..color = crescentColor.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(CrescentStarsPainter old) =>
      old.t != t ||
      old.crescentColor != crescentColor ||
      old.starColor != starColor ||
      old.starCount != starCount ||
      old.showCrescent != showCrescent;
}

/// أفق مسجد مرسوم: قبة مركزية ومئذنتان وقباب جانبية ونوافذ مضيئة.
class MosqueSkylinePainter extends CustomPainter {
  MosqueSkylinePainter({
    required this.silhouette,
    this.windowColor = PColors.goldBright,
    this.glow = 0.5,
  });

  final Color silhouette;
  final Color windowColor;

  /// 0..1 شدة إضاءة النوافذ (تتنفس ببطء مع حركة البطل).
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final base = h;
    final fill = Paint()..color = silhouette;

    void dome(double cx, double baseY, double radius, double drumH) {
      // قاعدة/طبل القبة.
      canvas.drawRect(
        Rect.fromLTRB(cx - radius, baseY - drumH, cx + radius, baseY),
        fill,
      );
      final path = Path()
        ..moveTo(cx - radius, baseY - drumH)
        ..cubicTo(
          cx - radius,
          baseY - drumH - radius * 0.95,
          cx - radius * 0.34,
          baseY - drumH - radius * 1.28,
          cx,
          baseY - drumH - radius * 1.42,
        )
        ..cubicTo(
          cx + radius * 0.34,
          baseY - drumH - radius * 1.28,
          cx + radius,
          baseY - drumH - radius * 0.95,
          cx + radius,
          baseY - drumH,
        )
        ..close();
      canvas.drawPath(path, fill);
      // سارية وهلال صغير.
      final topY = baseY - drumH - radius * 1.42;
      canvas.drawRect(
        Rect.fromLTRB(cx - 1, topY - radius * 0.34, cx + 1, topY),
        fill,
      );
      final crescent = Path()
        ..addOval(
          Rect.fromCircle(
            center: Offset(cx, topY - radius * 0.44),
            radius: radius * 0.13,
          ),
        );
      final bite = Path()
        ..addOval(
          Rect.fromCircle(
            center: Offset(cx + radius * 0.055, topY - radius * 0.48),
            radius: radius * 0.11,
          ),
        );
      canvas.drawPath(
        Path.combine(PathOperation.difference, crescent, bite),
        Paint()..color = windowColor.withValues(alpha: 0.55 + 0.45 * glow),
      );
    }

    void minaret(double cx, double height, double width) {
      final top = base - height;
      canvas.drawRect(
        Rect.fromLTRB(
          cx - width / 2,
          top + height * 0.16,
          cx + width / 2,
          base,
        ),
        fill,
      );
      // شرفة.
      canvas.drawRect(
        Rect.fromLTRB(
          cx - width * 0.85,
          top + height * 0.3,
          cx + width * 0.85,
          top + height * 0.3 + 4,
        ),
        fill,
      );
      // مخروط القمة.
      final cone = Path()
        ..moveTo(cx - width * 0.72, top + height * 0.17)
        ..lineTo(cx, top)
        ..lineTo(cx + width * 0.72, top + height * 0.17)
        ..close();
      canvas.drawPath(cone, fill);
    }

    void window(double cx, double cy, double ww, double hh) {
      final path = Path()
        ..moveTo(cx - ww / 2, cy + hh / 2)
        ..lineTo(cx - ww / 2, cy - hh * 0.18)
        ..quadraticBezierTo(cx, cy - hh * 0.72, cx + ww / 2, cy - hh * 0.18)
        ..lineTo(cx + ww / 2, cy + hh / 2)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = windowColor.withValues(alpha: 0.35 + 0.6 * glow),
      );
    }

    // جسم المسجد.
    canvas.drawRect(
      Rect.fromLTRB(w * 0.14, base - h * 0.34, w * 0.86, base),
      fill,
    );
    minaret(w * 0.1, h * 0.92, w * 0.035);
    minaret(w * 0.9, h * 0.92, w * 0.035);
    dome(w * 0.5, base - h * 0.3, w * 0.17, h * 0.1);
    dome(w * 0.27, base - h * 0.32, w * 0.095, h * 0.07);
    dome(w * 0.73, base - h * 0.32, w * 0.095, h * 0.07);

    // نوافذ مقوسة مضيئة.
    for (final fx in [0.24, 0.34, 0.44, 0.56, 0.66, 0.76]) {
      window(w * fx, base - h * 0.16, w * 0.035, h * 0.2);
    }
    window(w * 0.5, base - h * 0.42, w * 0.04, h * 0.16);
    window(w * 0.1, base - h * 0.55, w * 0.02, h * 0.1);
    window(w * 0.9, base - h * 0.55, w * 0.02, h * 0.1);
    // انعكاس ذهبي متموّج على الماء أسفل الأفق.
    final refl = Paint()
      ..color = windowColor.withValues(alpha: 0.10 + 0.22 * glow)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final y = base - 3 - i * 4.5;
      final inset = w * (0.16 + i * 0.045);
      canvas.drawLine(Offset(inset, y), Offset(w - inset, y), refl);
    }
  }

  @override
  bool shouldRepaint(MosqueSkylinePainter old) =>
      old.silhouette != silhouette ||
      old.windowColor != windowColor ||
      old.glow != glow;
}

/// فانوس رمضاني بسيط مضيء.
class LanternPainter extends CustomPainter {
  LanternPainter({this.glow = 0.7});
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    // توهج.
    canvas.drawCircle(
      Offset(cx, h * 0.55),
      w * 0.52,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                PColors.goldBright.withValues(alpha: 0.4 * glow),
                PColors.goldBright.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(cx, h * 0.55), radius: w * 0.52),
            ),
    );
    final metal = Paint()..color = PColors.goldDeep;
    // سلسلة وحلقة.
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, h * 0.12),
      Paint()
        ..color = PColors.gold
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      Offset(cx, h * 0.16),
      w * 0.09,
      Paint()
        ..color = PColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // غطاء.
    final cap = Path()
      ..moveTo(cx - w * 0.3, h * 0.34)
      ..quadraticBezierTo(cx, h * 0.16, cx + w * 0.3, h * 0.34)
      ..close();
    canvas.drawPath(cap, metal);
    // جسم زجاجي مضيء.
    final body = Path()
      ..moveTo(cx - w * 0.3, h * 0.34)
      ..lineTo(cx - w * 0.22, h * 0.78)
      ..lineTo(cx + w * 0.22, h * 0.78)
      ..lineTo(cx + w * 0.3, h * 0.34)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PColors.goldBright.withValues(alpha: 0.55 + 0.4 * glow),
            PColors.goldPale.withValues(alpha: 0.75 + 0.25 * glow),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.34, w, h * 0.44)),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = PColors.goldDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // قضبان عمودية.
    for (final fx in [-0.14, 0.0, 0.14]) {
      canvas.drawLine(
        Offset(cx + w * fx * 1.25, h * 0.34),
        Offset(cx + w * fx, h * 0.78),
        Paint()
          ..color = PColors.goldDeep.withValues(alpha: 0.8)
          ..strokeWidth = 1.6,
      );
    }
    // قاعدة ودلاية.
    canvas.drawRect(
      Rect.fromLTRB(cx - w * 0.26, h * 0.78, cx + w * 0.26, h * 0.84),
      metal,
    );
    canvas.drawCircle(Offset(cx, h * 0.92), w * 0.07, metal);
  }

  @override
  bool shouldRepaint(LanternPainter old) => old.glow != glow;
}

/// مسار قوس محراب (قمة مدببة ناعمة) داخل مستطيل.
Path mihrabArchPath(Rect rect) {
  final r = rect.width / 2;
  final top = rect.top;
  final shoulderY = rect.top + r * 0.92;
  return Path()
    ..moveTo(rect.left, rect.bottom)
    ..lineTo(rect.left, shoulderY)
    ..cubicTo(
      rect.left,
      top + r * 0.34,
      rect.center.dx - r * 0.42,
      top + r * 0.1,
      rect.center.dx,
      top,
    )
    ..cubicTo(
      rect.center.dx + r * 0.42,
      top + r * 0.1,
      rect.right,
      top + r * 0.34,
      rect.right,
      shoulderY,
    )
    ..lineTo(rect.right, rect.bottom)
    ..close();
}

class MihrabArchClipper extends CustomClipper<Path> {
  const MihrabArchClipper();
  @override
  Path getClip(Size size) => mihrabArchPath(Offset.zero & size);
  @override
  bool shouldReclip(MihrabArchClipper old) => false;
}

/// قوس محراب مموج كالمرجع: قمة مركزية مدببة وفصّان جانبيان
/// (سحابة إسلامية)، قاع مستدير الزوايا.
Path scallopArchPath(Rect rect) {
  final w = rect.width, h = rect.height;
  final cx = rect.center.dx;
  final shoulder = rect.top + h * 0.30;
  return Path()
    ..moveTo(rect.left, rect.bottom - 26)
    ..lineTo(rect.left, shoulder)
    // فصّ أيمن (بداية RTL بصريًا).
    ..cubicTo(
      rect.left,
      rect.top + h * 0.16,
      rect.left + w * 0.10,
      rect.top + h * 0.13,
      rect.left + w * 0.20,
      rect.top + h * 0.145,
    )
    // صعود نحو القمة المركزية.
    ..cubicTo(
      rect.left + w * 0.30,
      rect.top + h * 0.16,
      cx - w * 0.13,
      rect.top + h * 0.055,
      cx,
      rect.top,
    )
    ..cubicTo(
      cx + w * 0.13,
      rect.top + h * 0.055,
      rect.right - w * 0.30,
      rect.top + h * 0.16,
      rect.right - w * 0.20,
      rect.top + h * 0.145,
    )
    ..cubicTo(
      rect.right - w * 0.10,
      rect.top + h * 0.13,
      rect.right,
      rect.top + h * 0.16,
      rect.right,
      shoulder,
    )
    ..lineTo(rect.right, rect.bottom - 26)
    ..quadraticBezierTo(rect.right, rect.bottom, rect.right - 26, rect.bottom)
    ..lineTo(rect.left + 26, rect.bottom)
    ..quadraticBezierTo(rect.left, rect.bottom, rect.left, rect.bottom - 26)
    ..close();
}

class ScallopArchClipper extends CustomClipper<Path> {
  const ScallopArchClipper({this.inset = 0});
  final double inset;
  @override
  Path getClip(Size size) =>
      scallopArchPath((Offset.zero & size).deflate(inset));
  @override
  bool shouldReclip(ScallopArchClipper old) => old.inset != inset;
}

/// حدّ ذهبي مزدوج حول قوس المحراب المموج + نجمة عند القمة.
class ScallopArchBorderPainter extends CustomPainter {
  ScallopArchBorderPainter({this.glow = 0.5});
  final double glow;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      scallopArchPath(rect.deflate(1.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [PColors.goldBright, PColors.gold, PColors.goldDeep],
        ).createShader(rect),
    );
    canvas.drawPath(
      scallopArchPath(rect.deflate(7)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = PColors.gold.withValues(alpha: 0.35 + 0.3 * glow),
    );
    canvas.drawPath(
      EightPointStarPainter.starPath(Offset(size.width / 2, 13), 8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = PColors.goldBright,
    );
  }

  @override
  bool shouldRepaint(ScallopArchBorderPainter old) => old.glow != glow;
}

// ---------------------------------------------------------------------------
// خلفيات محيطة (Ambient) — هادئة، تتوقف خارج الشاشة/عند تعطيل الحركة
// ---------------------------------------------------------------------------

/// خلفية التطبيق: نهارًا عاجي بنمط إسلامي خفيف، وليلًا Midnight
/// Navy بنجوم متلألئة ببطء وهلال.
class PremiumBackground extends StatefulWidget {
  const PremiumBackground({super.key, required this.child, this.stars = true});
  final Widget child;
  final bool stars;

  @override
  State<PremiumBackground> createState() => _PremiumBackgroundState();
}

class _PremiumBackgroundState extends State<PremiumBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark && widget.stars && MotionPrefs.enabled(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 0.5;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: dark
                    ? const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          PColors.navy,
                          PColors.darkBg,
                          PColors.navyDarkest,
                        ],
                      )
                    : const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [PColors.ivorySoft, PColors.ivory],
                      ),
              ),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: dark
                      ? CrescentStarsPainter(
                          t: _controller.value,
                          starCount: widget.stars ? 46 : 0,
                        )
                      : IslamicPatternPainter(
                          color: PColors.gold.withValues(alpha: 0.09),
                        ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// اسم قديم محفوظ — أصبح الخلفية Premium.
class SeigaihaBackground extends StatelessWidget {
  const SeigaihaBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => PremiumBackground(child: child);
}

/// نمط قديم محفوظ الاسم — يرسم الآن النمط الإسلامي.
class SeigaihaPainter extends IslamicPatternPainter {
  SeigaihaPainter({required super.color});
}

/// غبار ذهبي/نجوم صغيرة تنساب ببطء (اسم قديم محفوظ، كان بتلات).
class SakuraPetals extends StatefulWidget {
  const SakuraPetals({super.key, this.count = 18});
  final int count;

  @override
  State<SakuraPetals> createState() => _SakuraPetalsState();
}

class _SakuraPetalsState extends State<SakuraPetals>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<({double x, double phase, double speed, double size})> _motes;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    _motes = List.generate(
      widget.count,
      (_) => (
        x: rnd.nextDouble(),
        phase: rnd.nextDouble(),
        speed: 0.4 + rnd.nextDouble() * 0.5,
        size: 1.4 + rnd.nextDouble() * 2.4,
      ),
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPrefs.enabled(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _GoldDustPainter(_motes, _controller.value),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _GoldDustPainter extends CustomPainter {
  _GoldDustPainter(this.motes, this.t);
  final List<({double x, double phase, double speed, double size})> motes;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final m in motes) {
      final fall = (m.phase + t * m.speed) % 1.1;
      final y = fall * (size.height + 40) - 20;
      final x = m.x * size.width + math.sin(fall * 5 + m.phase * 9) * 16;
      final alpha =
          0.18 + 0.4 * (0.5 + 0.5 * math.sin((t + m.phase) * math.pi * 4));
      canvas.drawCircle(
        Offset(x, y),
        m.size,
        Paint()..color = PColors.goldBright.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_GoldDustPainter old) => old.t != t;
}

/// حلقة ذهبية بقوس متدرج ونجمة ثمانية (اسم قديم محفوظ، كان إنسو).
class EnsoPainter extends CustomPainter {
  EnsoPainter({required this.color, this.progress = 1, this.rotation = 0});
  final Color color;
  final double progress;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 12;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi / 2 + rotation,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5,
    );
    canvas.drawPath(
      EightPointStarPainter.starPath(center, radius * 0.34),
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(EnsoPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.rotation != rotation;
}

/// كلمة «ذكر» عمودية زخرفية (اسم قديم محفوظ).
class VerticalJapanese extends StatelessWidget {
  const VerticalJapanese({super.key, this.text = 'ذكر'});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in text.split(''))
          Text(
            ch,
            style: const TextStyle(
              fontFamily: 'Amiri',
              fontWeight: FontWeight.w700,
              fontSize: 17,
              height: 1.3,
              color: PColors.gold,
            ),
          ),
      ],
    );
  }
}
