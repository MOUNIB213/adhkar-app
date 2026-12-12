/// نظام تصميم «ذكر» v3.0 — زجاج إسلامي ليلي من الصفر.
/// ليل كحلي عميق (Midnight Navy) تطفو فوقه أسطح زجاجية بحدود ذهبية مضيئة،
/// وفجر نعناعي عاجي بزجاج أبيض في الوضع الفاتح.
/// الأولويات: تباين 4.5:1، لمس 44px+، blur باقتصاد،
/// حركة ذات معنى تحترم Reduce Motion، تنقّل ≤5.
/// الطبقات: Primitive (PColors) ← Semantic (AppPalette) ←
/// Component (Space/Radii/MotionTokens/GlassTokens).
/// المكوّنات البصرية في ui/glass.dart.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

abstract final class PColors {
  static const abyss = Color(0xFF060D16);
  static const navyDarkest = Color(0xFF0B1A29);
  static const navyDeep = Color(0xFF12283C);
  static const navy = Color(0xFF172B3B);
  static const deepBlue = Color(0xFF203D55);
  static const skyTop = Color(0xFF2E5A7B);
  static const teal = Color(0xFF456F70);
  static const dawnWarm = Color(0xFF5A4A26);

  static const gold = Color(0xFFE3BC72);
  static const goldBright = Color(0xFFF6DE9C);
  static const goldPale = Color(0xFFFFF0C4);
  static const goldSand = Color(0xFFDCC08A);
  static const goldDeep = Color(0xFF7E5E1B);
  static const goldContainerLight = Color(0xFFF4E8C8);
  static const goldContainerDark = Color(0xFF3D341E);

  static const ivory = Color(0xFFF6EFDB);
  static const ivorySoft = Color(0xFFFBF7EA);
  static const cardLight = Color(0xFFFFFEF8);
  static const ink = Color(0xFF142636);
  static const inkSoft = Color(0xFF46586A);
  static const line = Color(0xFFD8DEE6);
  static const outlineLight = Color(0xFFB4C0CE);

  static const darkBg = Color(0xFF081420);
  static const darkCard = Color(0xFF12283C);
  static const darkCardSoft = Color(0xFF18344C);
  static const nightLine = Color(0xFF2E4E68);
  static const nightText = Color(0xFFF6EFDB);
  static const nightSoft = Color(0xFFC3D2DE);
  static const surfaceLowDark = Color(0xFF0D1E30);
  static const surfaceLowLight = Color(0xFFF3EFE5);
  static const surfaceHighLight = Color(0xFFEAE4D6);
  static const surfaceHighestDark = Color(0xFF23455F);
  static const surfaceHighestLight = Color(0xFFDFE3E8);
  static const sakuraSand = Color(0xFFF0E6C8);

  static const kaabaSide = Color(0xFF2B2B2B);
  static const kaabaRoof = Color(0xFF3A3A3A);
  static const kaabaFront = Color(0xFF141414);
  static const errorLight = Color(0xFFB3261E);
  static const errorDark = Color(0xFFF0B4A6);
  static const onErrorDark = Color(0xFF601410);

  static const heroGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [skyTop, deepBlue, navy, navyDarkest],
    stops: [0, 0.36, 0.72, 1],
  );
  static const nightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF16324A), Color(0xFF062A20), abyss],
    stops: [0, 0.45, 1],
  );
  static const dawnGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE2EAF2), Color(0xFFF5F1E8), ivorySoft],
    stops: [0, 0.5, 1],
  );
  static const dawnGlow = RadialGradient(
    center: Alignment(0, 1.15),
    radius: 1.1,
    colors: [Color(0x66F6DE9C), Color(0x00F6DE9C)],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [goldPale, goldBright, gold, goldDeep],
  );
  static const emeraldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF456F70), Color(0xFF274E6B), navy],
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
  static const page = 18.0;
  static const sectionGap = 22.0;
}

abstract final class Radii {
  static const sm = 16.0, md = 22.0, lg = 28.0, xl = 34.0, pill = 999.0;
}

abstract final class MotionTokens {
  static const press = Duration(milliseconds: 130);
  static const fast = Duration(milliseconds: 240);
  static const enter = Duration(milliseconds: 560);
  static const page = Duration(milliseconds: 400);
  static const staggerStep = Duration(milliseconds: 65);
  static const enterCurve = Curves.easeOutCubic;
  static const pressCurve = Curves.easeOut;
}

abstract final class GlassTokens {
  static const blurSigma = 16.0;
  static const borderWidth = 1.1;
  static List<BoxShadow> glow(bool dark) => [
    BoxShadow(
      color: PColors.abyss.withValues(alpha: dark ? 0.5 : 0.14),
      blurRadius: 30,
      offset: const Offset(0, 14),
    ),
    BoxShadow(
      color: PColors.gold.withValues(alpha: dark ? 0.16 : 0.1),
      blurRadius: 36,
      offset: const Offset(0, 4),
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
    page: Color(0xFFF5F1E8),
    card: Color(0xE6FFFEF8),
    cardRaised: Color(0xFFF6EFDB),
    ink: PColors.ink,
    soft: PColors.inkSoft,
    line: PColors.line,
    goldLine: Color(0x66C79A45),
    onNavy: PColors.ivory,
    onNavySoft: Color(0xD9F6EFDB),
    glass: Color(0x99FFFFFF),
    glassStrong: Color(0xD9FFFEF8),
    glassBorder: Color(0x8CC79A45),
    accentText: PColors.goldDeep,
  );
  static const dark = AppPalette(
    page: PColors.darkBg,
    card: Color(0xB30B2E25),
    cardRaised: Color(0xCC0F3D30),
    ink: PColors.nightText,
    soft: PColors.nightSoft,
    line: PColors.nightLine,
    goldLine: Color(0x59E3BC72),
    onNavy: PColors.ivory,
    onNavySoft: Color(0xD9F6EFDB),
    glass: Color(0x4D17705A),
    glassStrong: Color(0xA60C3D30),
    glassBorder: Color(0x73E3BC72),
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
    reverseTransitionDuration: const Duration(milliseconds: 320),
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
          position: Tween<Offset>(
            begin: const Offset(-0.06, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.98, end: 1).animate(curved),
            child: child,
          ),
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
          begin: const Offset(-0.06, 0.02),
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
    this.offset = const Offset(0, 0.05),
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
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1).animate(curved),
          child: widget.child,
        ),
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
  const PressableScale({super.key, required this.child, this.scale = 0.965});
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

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final pal = dark ? AppPalette.dark : AppPalette.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: dark ? PColors.gold : PColors.navy,
    onPrimary: dark ? PColors.navyDarkest : PColors.ivory,
    primaryContainer: dark ? PColors.deepBlue : PColors.ivory,
    onPrimaryContainer: dark ? PColors.nightText : PColors.navy,
    secondary: PColors.gold,
    onSecondary: PColors.navyDarkest,
    secondaryContainer: dark
        ? PColors.goldContainerDark
        : PColors.goldContainerLight,
    onSecondaryContainer: dark ? PColors.goldBright : PColors.goldDeep,
    tertiary: PColors.teal,
    onTertiary: Colors.white,
    error: dark ? PColors.errorDark : PColors.errorLight,
    onError: dark ? PColors.onErrorDark : Colors.white,
    surface: dark ? PColors.darkCard : PColors.cardLight,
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
    inversePrimary: dark ? PColors.navy : PColors.goldBright,
  );
  TextStyle ts(double size, FontWeight weight, [Color? color]) => TextStyle(
    fontFamily: 'Tajawal',
    fontSize: size,
    fontWeight: weight,
    color: color ?? pal.ink,
    height: 1.4,
  );
  final pill = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Radii.pill),
  );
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
      displaySmall: ts(38, FontWeight.w800),
      headlineMedium: ts(27, FontWeight.w800),
      headlineSmall: ts(23, FontWeight.w800),
      titleLarge: ts(22, FontWeight.w800),
      titleMedium: ts(16.5, FontWeight.w700),
      titleSmall: ts(14.5, FontWeight.w700),
      bodyLarge: ts(16, FontWeight.w500),
      bodyMedium: ts(14.5, FontWeight.w500),
      bodySmall: ts(13, FontWeight.w500, pal.soft),
      labelLarge: ts(14.5, FontWeight.w800),
      labelMedium: ts(12.5, FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: pal.glassStrong,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: pal.glassBorder),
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
        backgroundColor: dark ? PColors.gold : PColors.navy,
        foregroundColor: dark ? PColors.navyDarkest : PColors.ivory,
        disabledBackgroundColor: scheme.surfaceContainerHighest,
        minimumSize: const Size(0, 54),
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
        foregroundColor: pal.accentText,
        backgroundColor: pal.glass,
        minimumSize: const Size(0, 54),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.8)),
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
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: pal.ink,
        minimumSize: const Size(44, 44),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: pal.glass,
      hintStyle: TextStyle(fontFamily: 'Tajawal', color: pal.soft),
      labelStyle: TextStyle(fontFamily: 'Tajawal', color: pal.soft),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: pal.glassBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: pal.glassBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: PColors.gold, width: 1.8),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 74,
      indicatorColor: PColors.gold.withValues(alpha: dark ? 0.34 : 0.3),
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.75)),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
          fontSize: 12.5,
          color: states.contains(WidgetState.selected)
              ? pal.accentText
              : pal.soft,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: PColors.gold,
      linearTrackColor: PColors.gold.withValues(alpha: 0.22),
      circularTrackColor: PColors.gold.withValues(alpha: 0.22),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: PColors.gold,
      thumbColor: PColors.goldBright,
      inactiveTrackColor: PColors.gold.withValues(alpha: 0.3),
      overlayColor: PColors.gold.withValues(alpha: 0.16),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (dark ? PColors.navyDarkest : Colors.white)
            : pal.soft,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? (dark ? PColors.gold : PColors.teal)
            : scheme.surfaceContainerHighest,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: pal.glass,
      selectedColor: dark ? PColors.gold : PColors.navy,
      checkmarkColor: dark ? PColors.navyDarkest : PColors.ivory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(color: pal.glassBorder),
      ),
      side: BorderSide(color: pal.glassBorder),
      labelStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: pal.glass,
        foregroundColor: pal.ink,
        selectedBackgroundColor: dark ? PColors.gold : PColors.navy,
        selectedForegroundColor: dark ? PColors.navyDarkest : PColors.ivory,
        side: BorderSide(color: pal.glassBorder),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      titleTextStyle: ts(15.5, FontWeight.w700),
      subtitleTextStyle: ts(12.5, FontWeight.w500, pal.soft),
      iconColor: pal.accentText,
      minTileHeight: 52,
    ),
    dividerTheme: DividerThemeData(
      color: pal.glassBorder.withValues(alpha: 0.6),
      thickness: 1,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? const Color(0xF20B2E25) : const Color(0xF7FFFEF8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: pal.glassBorder),
      ),
      titleTextStyle: ts(19, FontWeight.w800),
      contentTextStyle: ts(14.5, FontWeight.w500),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? const Color(0xF20B2E25) : const Color(0xF7FFFEF8),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        side: BorderSide(color: pal.glassBorder),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: PColors.navy,
      contentTextStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
        color: PColors.ivory,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: PColors.gold.withValues(alpha: 0.6)),
      ),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      iconColor: pal.accentText,
      collapsedIconColor: pal.soft,
      shape: const Border(),
      collapsedShape: const Border(),
    ),
  );
}
