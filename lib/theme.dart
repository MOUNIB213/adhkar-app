/// نظام تصميم «ذكر» v5.0 — Gamification هادئ يناسب تطبيقاً دينياً:
/// بطاقات ملوّنة نابضة وتدرجات حية وأسطح كريمية (لا أبيض نقي)،
/// حواف سفلية سميكة كقطع لعب، وتقدّم مرئي في كل مكان.
/// الأولويات: تباين واضح، لمس 48px+، تجاوب كل الشاشات،
/// حركة قصيرة سلسة تحترم Reduce Motion.
library;

import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

abstract final class PColors {
  static const abyss = Color(0xFF06100F);
  static const navyDarkest = Color(0xFF0A1514);
  static const navyDeep = Color(0xFF0D2B27);
  static const navy = Color(0xFF00433D);
  static const deepBlue = Color(0xFF0D5C54);
  static const skyTop = Color(0xFF216961);
  static const teal = Color(0xFF0D5C54);
  static const dawnWarm = Color(0xFF7B5900);

  static const gold = Color(0xFFD2A444);
  static const goldBright = Color(0xFFF0BF5C);
  static const goldPale = Color(0xFFFFEFD6);
  static const goldSand = Color(0xFFFFDEA4);
  static const goldDeep = Color(0xFF7B5900);
  static const goldContainerLight = Color(0xFFFFEFD6);
  static const goldContainerDark = Color(0xFF412D00);

  static const ivory = Color(0xFFFFEFD6);
  static const ivorySoft = Color(0xFFFFF6E3);
  static const cardLight = Color(0xFFFFF1D6);
  static const ink = Color(0xFF121E1C);
  static const inkSoft = Color(0xFF3F4947);
  static const line = Color(0xFFF0D9AE);
  static const outlineLight = Color(0xFF6F7977);

  static const darkBg = Color(0xFF0B2420);
  static const darkCard = Color(0xFF14342B);
  static const darkCardSoft = Color(0xFF1B4438);
  static const nightLine = Color(0xFF3F4947);
  static const nightText = Color(0xFFD8E5E2);
  static const nightSoft = Color(0xFFBEC9C6);
  static const surfaceLowDark = Color(0xFF0F2E27);
  static const surfaceLowLight = Color(0xFFFFF1D6);
  static const surfaceHighLight = Color(0xFFFFE9C2);
  static const surfaceHighestDark = Color(0xFF245244);
  static const surfaceHighestLight = Color(0xFFF0D9AE);
  static const sakuraSand = Color(0xFFFFEFD6);

  static const kaabaSide = Color(0xFF2B2B2B);
  static const kaabaRoof = Color(0xFF3A3A3A);
  static const kaabaFront = Color(0xFF141414);
  static const errorLight = Color(0xFFBA1A1A);
  static const errorDark = Color(0xFFFFB4AB);
  static const onErrorDark = Color(0xFF690005);

  static const heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0B7A5C), Color(0xFF0F766E), Color(0xFF0369A1)],
  );
  static const nightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF0F3D33), Color(0xFF0B2420)],
  );
  static const dawnGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFF6E3), Color(0xFFFFEDCB)],
  );
  static const dawnGlow = RadialGradient(
    colors: [Color(0x00000000), Color(0x00000000)],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFD66B), Color(0xFFF5A623)],
  );
  static const emeraldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF087F5B), Color(0xFF067A54)],
  );
}

abstract final class AppBrand {
  static const name = 'ذكر';
  static const subtitle = 'أذكار ومواقيت الصلاة';
  static const tagline = 'وقتك مع الله أجمل';
}

abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0;
  static const xl = 20.0, xxl = 24.0, xxxl = 32.0;
  static const page = 20.0;
  static const sectionGap = 24.0;
}

abstract final class Radii {
  static const sm = 14.0, md = 18.0, lg = 24.0, xl = 28.0, pill = 999.0;
}

abstract final class MotionTokens {
  static const press = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 180);
  static const enter = Duration(milliseconds: 300);
  static const page = Duration(milliseconds: 360);
  static const staggerStep = Duration(milliseconds: 50);
  static const enterCurve = Curves.easeOutQuart;
  static const pressCurve = Curves.easeOutCubic;
}

abstract final class GlassTokens {
  // أسماء محفوظة للتوافق؛ v4 بلا blur ولا توهج.
  static const blurSigma = 0.0;
  static const borderWidth = 1.0;
  static List<BoxShadow> glow(bool dark) => [
    BoxShadow(
      color: PColors.abyss.withValues(alpha: dark ? 0.22 : 0.07),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}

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
    required this.glass,
    required this.glassStrong,
    required this.glassBorder,
    required this.accentText,
  });

  final Color page, card, cardRaised, ink, soft, line, goldLine;
  final Color onNavy, onNavySoft;
  final Color glass, glassStrong, glassBorder, accentText;

  static const light = AppPalette(
    page: PColors.ivorySoft,
    card: PColors.cardLight,
    cardRaised: PColors.ivory,
    ink: PColors.ink,
    soft: PColors.inkSoft,
    line: PColors.line,
    goldLine: PColors.line,
    onNavy: PColors.ivory,
    onNavySoft: PColors.goldSand,
    glass: PColors.cardLight,
    glassStrong: PColors.cardLight,
    glassBorder: PColors.line,
    accentText: PColors.goldDeep,
  );
  static const dark = AppPalette(
    page: PColors.darkBg,
    card: PColors.darkCard,
    cardRaised: PColors.darkCardSoft,
    ink: PColors.nightText,
    soft: PColors.nightSoft,
    line: PColors.nightLine,
    goldLine: PColors.nightLine,
    onNavy: PColors.ivory,
    onNavySoft: PColors.goldSand,
    glass: PColors.darkCard,
    glassStrong: PColors.darkCard,
    glassBorder: PColors.nightLine,
    accentText: PColors.goldBright,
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
    Color? glass,
    Color? glassStrong,
    Color? glassBorder,
    Color? accentText,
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
    glass: glass ?? this.glass,
    glassStrong: glassStrong ?? this.glassStrong,
    glassBorder: glassBorder ?? this.glassBorder,
    accentText: accentText ?? this.accentText,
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
      glass: c(glass, other.glass),
      glassStrong: c(glassStrong, other.glassStrong),
      glassBorder: c(glassBorder, other.glassBorder),
      accentText: c(accentText, other.accentText),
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

  /// لون تمييز نصي متكيف: ذهبي غامق على الفاتح، ذهبي ساطع على
  /// الداكن — تباين AA على بطاقات الوضعين (v5.0.2).
  Color get accentInk => palette.accentText;

  /// لون زمردي نصي متكيف بتباين AA على بطاقات الوضعين.
  Color get tealInk => isDark ? const Color(0xFF8FD3C9) : PColors.deepBlue;
}

abstract final class CardTokens {
  static const radius = Radii.lg;
  static const padding = EdgeInsets.all(Space.lg);
  static List<BoxShadow> shadow(bool dark) => GlassTokens.glow(dark);
}

/// أسماء قديمة للتوافق — قيمها بالهوية الجديدة.
class JColors {
  static const washi = PColors.ivorySoft;
  static const washiCard = PColors.cardLight;
  static const ai = PColors.navy;
  static const aiSoft = PColors.deepBlue;
  static const shu = PColors.gold;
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

class MColors {
  static const emerald = PColors.navy;
  static const emeraldBright = PColors.teal;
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

abstract final class MotionPrefs {
  static final ValueNotifier<bool> reduceMotion = ValueNotifier<bool>(false);

  static bool enabled(BuildContext context) =>
      !reduceMotion.value && !MediaQuery.disableAnimationsOf(context);

  static Duration duration(
    BuildContext context,
    Duration normal, [
    Duration reduced = const Duration(milliseconds: 120),
  ]) => enabled(context) ? normal : reduced;
}

PageRoute<T> premiumRoute<T>(WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    transitionDuration: MotionTokens.page,
    reverseTransitionDuration: const Duration(milliseconds: 240),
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
        curve: Curves.fastOutSlowIn,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(
              Directionality.of(context) == TextDirection.rtl ? -0.04 : 0.04,
              0,
            ),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _GlassPageTransitionsBuilder extends PageTransitionsBuilder {
  const _GlassPageTransitionsBuilder();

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
          begin: Offset(
            Directionality.of(context) == TextDirection.rtl ? -0.04 : 0.04,
            0,
          ),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = const Offset(0, 0.03),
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
      curve: MotionTokens.enterCurve,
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

class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.scale = 0.96});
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
        if (enabled) {
          HapticFeedback.lightImpact();
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration: MotionTokens.press,
        curve: MotionTokens.pressCurve,
        child: widget.child,
      ),
    );
  }
}

/// عرض محتوى متجاوب: هوامش 20 على الهاتف، وسقف مريح على
/// الشاشات الواسعة حتى لا تتمدد الأسطر بلا حد.
abstract final class Responsive {
  static double pagePadding(double width) => width < 360 ? 16 : 20;
  static double contentMaxWidth(double width) =>
      width >= 1024 ? 880 : (width >= 800 ? 760 : double.infinity);
  static bool isWide(double width) => width >= 800;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final pal = dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? Color(0xFF8FD3C9) : PColors.navy,
    onPrimary: dark ? Color(0xFF003732) : PColors.ivory,
    primaryContainer: PColors.deepBlue,
    onPrimaryContainer: Color(0xFF8ED2C7),
    secondary: dark ? PColors.goldBright : PColors.goldDeep,
    onSecondary: dark ? Color(0xFF412D00) : PColors.ivory,
    secondaryContainer: dark ? Color(0xFF8A6400) : Color(0xFFFCCA66),
    onSecondaryContainer: dark ? Color(0xFFFFE9C6) : Color(0xFF755400),
    tertiary: dark ? Color(0xFFFFB4A1) : Color(0xFF6B220E),
    onTertiary: dark ? Color(0xFF5D1805) : PColors.ivory,
    error: dark ? PColors.errorDark : PColors.errorLight,
    onError: dark ? PColors.onErrorDark : PColors.ivory,
    surface: pal.page,
    onSurface: pal.ink,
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
    onSurfaceVariant: pal.soft,
    outline: dark ? PColors.nightLine : PColors.outlineLight,
    outlineVariant: pal.line,
    shadow: PColors.abyss,
    scrim: PColors.abyss,
    inverseSurface: dark ? PColors.ivory : PColors.navy,
    onInverseSurface: dark ? PColors.navy : PColors.ivory,
    inversePrimary: dark ? Color(0xFF216961) : Color(0xFF8FD3C9),
  );
  TextStyle ts(double size, FontWeight weight, [Color? color]) => TextStyle(
    fontFamily: 'Tajawal',
    fontSize: size,
    fontWeight: weight,
    color: color ?? pal.ink,
    height: 1.4,
  );
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  const transitions = _GlassPageTransitionsBuilder();

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: pal.page,
    fontFamily: 'Tajawal',
    extensions: [pal],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: transitions,
        TargetPlatform.iOS: transitions,
        TargetPlatform.linux: transitions,
        TargetPlatform.macOS: transitions,
        TargetPlatform.windows: transitions,
      },
    ),
    textTheme: TextTheme(
      displaySmall: ts(32, FontWeight.w800),
      headlineMedium: ts(28, FontWeight.w800),
      headlineSmall: ts(22, FontWeight.w800),
      titleLarge: ts(18, FontWeight.w800),
      titleMedium: ts(16, FontWeight.w700),
      titleSmall: ts(14, FontWeight.w700),
      bodyLarge: ts(16, FontWeight.w500),
      bodyMedium: ts(14, FontWeight.w500),
      bodySmall: ts(12, FontWeight.w500, pal.soft),
      labelLarge: ts(14, FontWeight.w800),
      labelMedium: ts(12, FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: pal.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: pal.line),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: pal.ink,
      titleTextStyle: ts(20, FontWeight.w800),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF067A54),
        foregroundColor: PColors.ivory,
        disabledBackgroundColor: scheme.surfaceContainerHighest,
        minimumSize: const Size(48, 54),
        shape: pill,
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w800,
          fontSize: 15.5,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: dark ? Color(0xFF8FD3C9) : PColors.navy,
        backgroundColor: pal.card,
        minimumSize: const Size(48, 54),
        side: BorderSide(color: pal.line),
        shape: pill,
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
          fontSize: 15.5,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: pal.accentText,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: pal.ink,
        minimumSize: const Size(48, 48),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: pal.card,
      hintStyle: TextStyle(fontFamily: 'Tajawal', color: pal.soft),
      labelStyle: TextStyle(fontFamily: 'Tajawal', color: pal.soft),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: pal.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: pal.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: dark ? Color(0xFF8FD3C9) : PColors.deepBlue,
          width: 1.6,
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: pal.card,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 80,
      indicatorColor: dark ? const Color(0xFF067A54) : const Color(0xFFFFD66B),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? (dark ? PColors.ivory : PColors.ink)
              : pal.soft,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          fontSize: 12.5,
          height: 1.15,
          color: states.contains(WidgetState.selected)
              ? (dark ? Color(0xFF8FD3C9) : PColors.navy)
              : pal.soft,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: dark ? const Color(0xFFFFC93C) : const Color(0xFF087F5B),
      linearTrackColor: pal.line,
      circularTrackColor: pal.line,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: dark ? Color(0xFF8FD3C9) : PColors.deepBlue,
      thumbColor: pal.accentText,
      inactiveTrackColor: pal.line,
      overlayColor: PColors.gold.withValues(alpha: 0.12),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (dark ? Color(0xFF003732) : PColors.ivory)
            : pal.soft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (dark ? Color(0xFF8FD3C9) : PColors.deepBlue)
            : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: pal.card,
      selectedColor: const Color(0xFF067A54),
      checkmarkColor: dark ? Color(0xFF003732) : PColors.ivory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(color: pal.line),
      ),
      side: BorderSide(color: pal.line),
      labelStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        minimumSize: const Size(48, 54),
        backgroundColor: pal.card,
        foregroundColor: pal.ink,
        selectedBackgroundColor: const Color(0xFF067A54),
        selectedForegroundColor: PColors.ivory,
        side: BorderSide(color: pal.line),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: ts(15.5, FontWeight.w700),
      subtitleTextStyle: ts(12.5, FontWeight.w500, pal.soft),
      iconColor: dark ? Color(0xFF8FD3C9) : PColors.deepBlue,
      minTileHeight: 56,
    ),
    dividerTheme: DividerThemeData(color: pal.line, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: pal.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: pal.line),
      ),
      titleTextStyle: ts(19, FontWeight.w800),
      contentTextStyle: ts(14.5, FontWeight.w500),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: pal.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        side: BorderSide(color: pal.line),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? PColors.darkCardSoft : PColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
        color: PColors.ivory,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: dark ? Color(0xFF8FD3C9) : PColors.deepBlue,
      collapsedIconColor: pal.soft,
      shape: const Border(),
      collapsedShape: const Border(),
    ),
  );
}
