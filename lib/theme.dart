/// هوية Adhkar & Mawaqit v2: أخضر مريمي/زمردي ناعم، أبيض عاجي،
/// رمادي هادئ، بطاقات مستديرة وظلال خفيفة، داكن أخضر عميق.
/// أسماء JColors محفوظة للتوافق مع الشاشات القائمة وقيمها جديدة.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class JColors {
  static const washi = Color(0xFFFAF9F4);
  static const washiCard = Color(0xFFFFFFFF);
  static const ai = Color(0xFF047857); // نيلي آي-إيرو
  static const aiSoft = Color(0xFF10B981);
  static const shu = Color(0xFF0E9F6E); // قرمزي شو-إيرو
  static const gold = Color(0xFF84A98C);
  static const sakura = Color(0xFFD9EAD3);
  static const sakuraDeep = Color(0xFFA7C4A0);
  static const sumi = Color(0xFF0B1F1A); // حبر سومي (ليلي)
  static const sumiCard = Color(0xFF12312A);
  static const ink = Color(0xFF1C2B26);
  static const inkSoft = Color(0xFF66756E);
  static const paperLine = Color(0xFFE3EAE2);
  static const nightLine = Color(0xFF1E4038);
  static const nightText = Color(0xFFEDF5EF);
  static const nightSoft = Color(0xFF9DB8AC);
}

/// ألوان v2 الصريحة للبطاقات البارزة والتدرجات.
class MColors {
  static const emerald = Color(0xFF0E9F6E);
  static const emeraldBright = Color(0xFF10B981);
  static const emeraldDeep = Color(0xFF065F46);
  static const emeraldDarkest = Color(0xFF04382A);
  static const sage = Color(0xFF84A98C);
  static const mint = Color(0xFFDFF2E4);
  static const ivory = Color(0xFFFAF9F4);
  static const darkBg = Color(0xFF0B1F1A);
  static const darkCard = Color(0xFF12312A);
  static const heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF10B981), Color(0xFF065F46)],
  );
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: JColors.ai,
    brightness: brightness,
    primary: dark ? const Color(0xFF34D399) : JColors.ai,
    secondary: JColors.shu,
    surface: dark ? JColors.sumiCard : JColors.washiCard,
  );
  final textColor = dark ? JColors.nightText : JColors.ink;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? JColors.sumi : JColors.washi,
    fontFamily: 'Tajawal',
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w800,
        color: textColor,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w800,
        color: textColor,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
      bodyLarge: TextStyle(fontFamily: 'Tajawal', color: textColor),
      bodyMedium: TextStyle(fontFamily: 'Tajawal', color: textColor),
      bodySmall: TextStyle(
        fontFamily: 'Tajawal',
        color: dark ? JColors.nightSoft : JColors.inkSoft,
      ),
    ),
    cardTheme: CardThemeData(
      color: dark ? JColors.sumiCard : JColors.washiCard,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: dark ? JColors.nightLine : JColors.paperLine),
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      foregroundColor: textColor,
      titleTextStyle: TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.w800,
        fontSize: 20,
        color: textColor,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF0E9F6E),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: textColor,
        minimumSize: const Size(0, 52),
        side: BorderSide(color: dark ? JColors.nightLine : JColors.paperLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(
          fontFamily: 'Tajawal',
          fontWeight: FontWeight.w700,
          fontSize: 16,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF16382F) : const Color(0xFFF1F5EE),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: dark ? JColors.nightLine : JColors.paperLine,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: dark ? JColors.nightLine : JColors.paperLine,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: JColors.ai, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? JColors.sumiCard : JColors.washiCard,
      indicatorColor: JColors.shu.withValues(alpha: 0.16),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontFamily: 'Tajawal', fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// ختم هانكو أحمر فيه «ذكر» — شعار التطبيق.
class HankoSeal extends StatelessWidget {
  const HankoSeal({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: JColors.shu,
        borderRadius: BorderRadius.circular(size * 0.16),
        boxShadow: [
          BoxShadow(
            color: JColors.shu.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'ذكر',
        style: TextStyle(
          fontFamily: 'Amiri',
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
          color: JColors.washi,
          height: 1,
        ),
      ),
    );
  }
}

/// دائرة إنسو بضربة فرشاة (قوس سميك متدرّج مع فجوة).
class EnsoPainter extends CustomPainter {
  EnsoPainter({required this.color, this.progress = 1, this.rotation = 0});
  final Color color;

  /// 0..1 نسبة اكتمال الضربة.
  final double progress;
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 14;
    const segments = 90;
    const startAngle = -0.9; // فجوة أعلى اليمين تقريبًا
    const sweep = math.pi * 1.82;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < segments; i++) {
      final t = i / segments;
      if (t > progress) break;
      final a0 = startAngle + rotation + sweep * t;
      final a1 = startAngle + rotation + sweep * (i + 1) / segments + 0.02;
      // سماكة فرشاة: رفيعة في البداية، سميكة في الوسط، تذوب في النهاية.
      paint.strokeWidth =
          3 +
          13 *
              math
                  .pow(math.sin(math.pi * math.min(1, t * 1.12)), 1.4)
                  .toDouble();
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        a0,
        a1 - a0,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(EnsoPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.rotation != rotation;
}

/// نمط أمواج سيغايها خفيف للخلفيات.
class SeigaihaPainter extends CustomPainter {
  SeigaihaPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const r = 34.0;
    var row = 0;
    for (var y = size.height; y > -r; y -= r * 0.62, row++) {
      final offset = row.isOdd ? r : 0.0;
      for (var x = -r + offset; x < size.width + r; x += r * 2) {
        for (final rr in [r, r * 0.68, r * 0.38]) {
          canvas.drawArc(
            Rect.fromCircle(center: Offset(x, y), radius: rr),
            math.pi,
            math.pi,
            false,
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(SeigaihaPainter old) => old.color != color;
}

class SeigaihaBackground extends StatelessWidget {
  const SeigaihaBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: SeigaihaPainter(
              color: (dark ? JColors.nightText : JColors.ai).withValues(
                alpha: dark ? 0.05 : 0.06,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// بتلات ساكورا متساقطة متحركة.
class SakuraPetals extends StatefulWidget {
  const SakuraPetals({super.key, this.count = 18});
  final int count;

  @override
  State<SakuraPetals> createState() => _SakuraPetalsState();
}

class _SakuraPetalsState extends State<SakuraPetals>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Petal> _petals;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    _petals = List.generate(
      widget.count,
      (_) => _Petal(
        x: rnd.nextDouble(),
        phase: rnd.nextDouble(),
        speed: 0.55 + rnd.nextDouble() * 0.7,
        size: 7 + rnd.nextDouble() * 9,
        sway: 14 + rnd.nextDouble() * 26,
        spin: rnd.nextDouble() * math.pi * 2,
      ),
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _PetalPainter(_petals, _controller.value),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Petal {
  const _Petal({
    required this.x,
    required this.phase,
    required this.speed,
    required this.size,
    required this.sway,
    required this.spin,
  });
  final double x;
  final double phase;
  final double speed;
  final double size;
  final double sway;
  final double spin;
}

class _PetalPainter extends CustomPainter {
  _PetalPainter(this.petals, this.t);
  final List<_Petal> petals;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in petals) {
      final fall = (p.phase + t * p.speed) % 1.15;
      final y = fall * (size.height + 60) - 30;
      final x = p.x * size.width + math.sin((fall * 6 + p.spin)) * p.sway;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin + fall * 5);
      final paint = Paint()..color = JColors.sakura.withValues(alpha: 0.75);
      final path = Path()
        ..moveTo(0, -p.size)
        ..quadraticBezierTo(p.size * 0.9, -p.size * 0.2, 0, p.size)
        ..quadraticBezierTo(-p.size * 0.9, -p.size * 0.2, 0, -p.size);
      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PetalPainter old) => old.t != t;
}

/// نص عمودي ياباني زخرفي صغير (祈り = صلاة/دعاء).
class VerticalJapanese extends StatelessWidget {
  const VerticalJapanese({super.key, this.text = '祈り'});
  final String text;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final ch in text.split(''))
          Text(
            ch,
            style: TextStyle(
              fontSize: 15,
              height: 1.35,
              color: (dark ? JColors.nightSoft : JColors.inkSoft).withValues(
                alpha: 0.8,
              ),
            ),
          ),
      ],
    );
  }
}

/// بطاقة واشي بحد رفيع وظل ناعم.
class WashiCard extends StatelessWidget {
  const WashiCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? JColors.sumiCard : JColors.washiCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: dark ? JColors.nightLine : JColors.paperLine),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.25 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// أيقونة Fluent 3D من الأصول.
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
