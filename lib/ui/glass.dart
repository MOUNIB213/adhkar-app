/// مكوّنات «ذكر» الزجاجية v3.0 — خلفية ليلية مرسومة (نجوم/هلال/
/// أفق مسجد)، أسطح زجاجية بحدود ذهبية مضيئة، أزرار حبّة، حلقة
/// تقدّم، تنقّل عائم زجاجي، ورسّامو الزخارف (قوس محراب/فانوس/
/// نجمة ثمانية). blur باقتصاد: البطاقات الرئيسية والتنقّل
/// والمشغّل فقط؛ القوائم الطويلة أسطح شفافة رخيصة.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

// ---------------------------------------------------------------------------
// الخلفية: سماء ليل زمردية / فجر عاجي
// ---------------------------------------------------------------------------

/// خلفية التطبيق الكاملة: تدرّج + نجوم متلألئة ببطء + هلال +
/// أفق مسجد أسفل الشاشة + توهّج ذهبي. تتوقف مع TickerMode
/// وReduce Motion، ومعزولة بـRepaintBoundary.
class PremiumBackground extends StatefulWidget {
  const PremiumBackground({super.key, required this.child});
  final Widget child;

  @override
  State<PremiumBackground> createState() => _PremiumBackgroundState();
}

class _PremiumBackgroundState extends State<PremiumBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _twinkle;

  @override
  void initState() {
    super.initState();
    _twinkle = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPrefs.enabled(context)) {
      if (!_twinkle.isAnimating) _twinkle.repeat(reverse: true);
    } else {
      _twinkle.stop();
      _twinkle.value = 0.5;
    }
  }

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _twinkle,
            builder: (context, _) => CustomPaint(
              painter: NightSkyPainter(dark: dark, t: _twinkle.value),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// رسّام السماء: تدرّج، هالات ضوئية، نجوم، هلال، أفق مسجد.
class NightSkyPainter extends CustomPainter {
  NightSkyPainter({required this.dark, required this.t});
  final bool dark;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = (dark ? PColors.nightGradient : PColors.dawnGradient)
            .createShader(rect),
    );
    // هالات: ذهبية أعلى، زمردية أسفل.
    void orb(Offset c, double r, Color color, double a) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: a),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    orb(
      Offset(size.width * 0.85, size.height * 0.06),
      size.width * 0.75,
      PColors.gold,
      dark ? 0.16 + 0.05 * t : 0.2,
    );
    orb(
      Offset(size.width * 0.08, size.height * 0.42),
      size.width * 0.7,
      PColors.teal,
      dark ? 0.18 : 0.12,
    );
    orb(
      Offset(size.width * 0.5, size.height * 1.02),
      size.width * 0.9,
      PColors.goldBright,
      dark ? 0.1 + 0.04 * t : 0.14,
    );

    // نجوم حتمية المواضع (بذرة ثابتة — لا وميض عشوائي).
    final rnd = math.Random(42);
    final starPaint = Paint()..color = PColors.goldPale;
    for (var i = 0; i < (dark ? 90 : 26); i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height * 0.62;
      final r = 0.7 + rnd.nextDouble() * 1.5;
      final phase = rnd.nextDouble();
      final tw =
          0.35 + 0.65 * (0.5 + 0.5 * math.sin((t + phase) * math.pi * 2));
      starPaint.color = (dark ? PColors.goldPale : PColors.goldDeep).withValues(
        alpha: (dark ? 0.75 : 0.3) * tw,
      );
      canvas.drawCircle(Offset(x, y), r, starPaint);
      if (r > 1.7) {
        // بريق رباعي للنجوم الكبيرة.
        final p = Paint()
          ..color = starPaint.color
          ..strokeWidth = 0.8;
        canvas.drawLine(Offset(x - r * 3, y), Offset(x + r * 3, y), p);
        canvas.drawLine(Offset(x, y - r * 3), Offset(x, y + r * 3), p);
      }
    }

    // هلال أعلى الشاشة.
    drawCrescent(
      canvas,
      Offset(size.width * 0.5, size.height * 0.035),
      12,
      PColors.goldBright.withValues(alpha: dark ? 0.55 : 0.45),
    );

    // أفق مسجد أسفل الشاشة (خفيف حتى لا ينافس المحتوى).
    canvas.save();
    canvas.translate(0, size.height - 74);
    MosqueSkylinePainter(
      silhouette: (dark ? PColors.abyss : PColors.navy).withValues(
        alpha: dark ? 0.55 : 0.13,
      ),
      glow: dark ? 0.5 + 0.3 * t : 0.15,
    ).paint(canvas, Size(size.width, 74));
    canvas.restore();
  }

  @override
  bool shouldRepaint(NightSkyPainter old) => old.dark != dark || old.t != t;
}

/// هلال ذهبي: دائرة مقصوصة بدائرة مزاحة.
void drawCrescent(Canvas canvas, Offset center, double r, Color color) {
  final path = Path()
    ..addOval(Rect.fromCircle(center: center, radius: r))
    ..addOval(
      Rect.fromCircle(
        center: center + Offset(r * 0.42, -r * 0.3),
        radius: r * 0.86,
      ),
    )
    ..fillType = PathFillType.evenOdd;
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
  );
  canvas.drawPath(path, Paint()..color = color);
}

// ---------------------------------------------------------------------------
// الأسطح الزجاجية
// ---------------------------------------------------------------------------

/// سطح زجاجي: شفافية + حدّ ذهبي مضيء + لمعة علوية.
/// [blur] للبطاقات الرئيسية فقط (مكلف على أجهزة ضعيفة).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.radius = Radii.lg,
    this.blur = false,
    this.gradient,
    this.borderColor,
    this.glow = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double radius;
  final bool blur;
  final Gradient? gradient;
  final Color? borderColor;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final dark = context.isDark;
    final borderRadius = BorderRadius.circular(radius);
    final inner = Stack(
      children: [
        // لمعة زجاج علوية.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: borderRadius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: const Alignment(0, 0.55),
                  colors: [
                    Colors.white.withValues(alpha: dark ? 0.09 : 0.35),
                    Colors.white.withValues(alpha: 0),
                  ],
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
    );
    Widget card = Container(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null ? pal.glassStrong : null,
        borderRadius: borderRadius,
        border: Border.all(
          color: borderColor ?? pal.glassBorder,
          width: GlassTokens.borderWidth,
        ),
        boxShadow: glow ? GlassTokens.glow(dark) : null,
      ),
      child: inner,
    );
    if (blur) {
      card = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: GlassTokens.blurSigma,
            sigmaY: GlassTokens.blurSigma,
          ),
          child: card,
        ),
      );
    } else {
      card = ClipRRect(borderRadius: borderRadius, child: card);
    }
    return onTap == null ? card : PressableScale(child: card);
  }
}

/// بطاقة رئيسية زجاجية (blur حقيقي — عدد قليل في الشاشة).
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
  Widget build(BuildContext context) => GlassSurface(
    padding: padding,
    onTap: onTap,
    gradient: gradient,
    borderColor: borderColor,
    radius: radius,
    blur: gradient == null,
    child: child,
  );
}

/// بطاقة زجاجية صريحة فوق البطل/المشغّل.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.radius = Radii.md,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: padding ?? const EdgeInsets.all(14),
    onTap: onTap,
    radius: radius,
    blur: true,
    child: child,
  );
}

/// سطح قائمة رخيص دون blur (اسم قديم محفوظ).
class WashiCard extends StatelessWidget {
  const WashiCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) => GlassSurface(
    padding: padding,
    onTap: onTap,
    borderColor: borderColor,
    radius: Radii.md,
    glow: false,
    child: child,
  );
}

/// بطاقة عاجية بإطار ذهبي (ذكر اليوم/السلسلة) — نص كحلي/زمردي
/// دائمًا لتباين مضمون في الوضعين.
class IvoryCard extends StatelessWidget {
  const IvoryCard({super.key, required this.child, this.padding, this.onTap});
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      padding: padding ?? const EdgeInsets.all(Space.xl),
      onTap: onTap,
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [PColors.ivorySoft, PColors.ivory, PColors.goldContainerLight],
      ),
      borderColor: PColors.gold.withValues(alpha: 0.85),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: PColors.ink),
        child: IconTheme.merge(
          data: const IconThemeData(color: PColors.ink),
          child: child,
        ),
      ),
    );
  }
}

/// بلاطة زمردية ليلية بحدّ ذهبي (أقسام/اختصارات) — نص عاجي دائمًا.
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
    return GlassSurface(
      padding: padding,
      onTap: onTap,
      radius: radius,
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          PColors.deepBlue.withValues(alpha: 0.92),
          PColors.navy.withValues(alpha: 0.95),
          PColors.navyDarkest.withValues(alpha: 0.97),
        ],
      ),
      borderColor: PColors.gold.withValues(alpha: highlight ? 0.95 : 0.45),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: PColors.ivory),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// أزرار وعناوين
// ---------------------------------------------------------------------------

/// زر حبّة زجاجي/ذهبي بلمس 48px+ وانكماش فوري.
class GlassPillButton extends StatelessWidget {
  const GlassPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.filled = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    return PressableScale(
      child: filled
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                backgroundColor: dark ? PColors.gold : PColors.navy,
                foregroundColor: dark ? PColors.navyDarkest : PColors.ivory,
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 50),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: child,
            ),
    );
  }
}

/// زر أيقونة زجاجي دائري 48px مع تسمية وصول.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.size = 48,
  });
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        child: GlassSurface(
          radius: Radii.pill,
          padding: EdgeInsets.zero,
          glow: false,
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: 22, color: context.palette.ink),
          ),
        ),
      ),
    );
  }
}

/// عنوان قسم: نجمة ثمانية ذهبية + عنوان + خط متلاشٍ.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CustomPaint(
          size: const Size(19, 19),
          painter: EightPointStarPainter(color: context.palette.accentText),
        ),
        const SizedBox(width: 9),
        Flexible(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  PColors.gold.withValues(alpha: 0.55),
                  PColors.gold.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// ترويسة شاشة زجاجية: أيقونة Fluent في قرص زجاجي + عنوان/فرعي.
class GlassHeader extends StatelessWidget {
  const GlassHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.iconAsset,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final String? iconAsset;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (iconAsset != null) ...[
          GlassSurface(
            radius: 20,
            padding: const EdgeInsets.all(8),
            glow: false,
            child: FluentIcon(iconAsset!, size: 38),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // v3.1: العنوان يصغّر بدل أن يُقص، وشريط ذهبي
              // صغير يوحّد هوية الترويسات مع المصحف والدخول.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
              Container(
                width: 44,
                height: 3,
                margin: const EdgeInsets.only(top: 4, bottom: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [PColors.gold, PColors.goldBright],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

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
              PColors.gold.withValues(alpha: 0.75),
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
            painter: EightPointStarPainter(color: context.palette.accentText),
          ),
        ),
        line,
      ],
    );
  }
}

/// نص بتدرّج ذهبي مضيء (وقت الصلاة الكبير).
class GoldGradientText extends StatelessWidget {
  const GoldGradientText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ShaderMask(
    shaderCallback: (bounds) => PColors.goldGradient.createShader(bounds),
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      softWrap: false,
      style: style.copyWith(
        color: Colors.white,
        backgroundColor: Colors.transparent,
      ),
    ),
  );
}

/// ختم قوس محراب ذهبي فيه «ذكر» (اسم قديم محفوظ).
class HankoSeal extends StatelessWidget {
  const HankoSeal({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.only(
      topLeft: Radius.circular(size * 0.5),
      topRight: Radius.circular(size * 0.5),
      bottomLeft: Radius.circular(size * 0.24),
      bottomRight: Radius.circular(size * 0.24),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: PColors.heroGradient,
        borderRadius: radius,
        border: Border.all(color: PColors.gold, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: PColors.gold.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Container(
        margin: EdgeInsets.all(size * 0.08),
        decoration: BoxDecoration(
          borderRadius: radius,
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

/// أيقونة Fluent 3D المحفوظة كما هي.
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

/// شعار «ذكر» ثلاثي الأبعاد داخل قوس زجاجي مضيء.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: PColors.gold.withValues(alpha: 0.4),
            blurRadius: 34,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.28),
        child: Image.asset(
          'assets/branding/logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// التنقّل العائم الزجاجي
// ---------------------------------------------------------------------------

/// شريط تنقّل عائم: blur حقيقي + حدّ ذهبي + مؤشر منزلق
/// (مؤشر NavigationBar نفسه) فوق خلفية السماء.
class FloatingGlassNav extends StatelessWidget {
  const FloatingGlassNav({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final radius = BorderRadius.circular(32);
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 6, 14, 12),
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: GlassTokens.glow(context.isDark),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: GlassTokens.blurSigma,
            sigmaY: GlassTokens.blurSigma,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: pal.glassStrong,
              borderRadius: radius,
              border: Border.all(color: pal.glassBorder, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// حلقة التقدّم الذهبية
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
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: progress.clamp(0, 1)),
          duration: enabled ? const Duration(milliseconds: 700) : Duration.zero,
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
    final rect = (Offset.zero & size).deflate(strokeWidth / 2 + 2);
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
    final sweep = math.pi * 2 * progress.clamp(0, 1);
    final shader = const SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: math.pi * 1.5,
      colors: [
        PColors.goldDeep,
        PColors.gold,
        PColors.goldBright,
        PColors.goldPale,
      ],
    ).createShader(rect);
    // توهّج تحت القوس.
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = PColors.gold.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth + 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth,
    );
    final angle = -math.pi / 2 + sweep;
    final head = Offset(
      rect.center.dx + rect.width / 2 * math.cos(angle),
      rect.center.dy + rect.height / 2 * math.sin(angle),
    );
    canvas.drawCircle(
      head,
      strokeWidth * 0.44,
      Paint()..color = PColors.goldPale,
    );
  }

  @override
  bool shouldRepaint(_GoldRingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.track != track;
}

// ---------------------------------------------------------------------------
// رسّامون زخرفيون
// ---------------------------------------------------------------------------

class EightPointStarPainter extends CustomPainter {
  EightPointStarPainter({required this.color, this.strokeWidth = 1.6});
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2 - math.pi / 2;
        final p = c + Offset(r * math.cos(a), r * math.sin(a));
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(c, r * 0.16, Paint()..color = color);
  }

  @override
  bool shouldRepaint(EightPointStarPainter old) => old.color != color;
}

/// نمط إسلامي خفيف (أسماء قديمة محفوظة للتوافق).
class IslamicPatternPainter extends CustomPainter {
  IslamicPatternPainter({this.color = PColors.gold, this.alpha = 0.08});
  final Color color;
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 44.0;
    final painter = EightPointStarPainter(
      color: color.withValues(alpha: alpha),
      strokeWidth: 1,
    );
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        canvas.save();
        canvas.translate(x, y);
        painter.paint(canvas, const Size(step * 0.7, step * 0.7));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(IslamicPatternPainter old) =>
      old.color != color || old.alpha != alpha;
}

class SeigaihaPainter extends IslamicPatternPainter {
  SeigaihaPainter() : super(alpha: 0.06);
}

class SeigaihaBackground extends StatelessWidget {
  const SeigaihaBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => PremiumBackground(child: child);
}

/// نجوم وهلال داخل بطاقة البطل، [t] لتلألؤ بطيء.
class CrescentStarsPainter extends CustomPainter {
  CrescentStarsPainter({
    required this.t,
    this.starCount = 44,
    this.showCrescent = true,
  });
  final double t;
  final int starCount;
  final bool showCrescent;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7);
    for (var i = 0; i < starCount; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height * 0.7;
      final r = 0.6 + rnd.nextDouble() * 1.6;
      final phase = rnd.nextDouble();
      final tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin((t + phase) * math.pi * 2));
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = PColors.goldPale.withValues(alpha: 0.85 * tw),
      );
    }
    if (showCrescent) {
      drawCrescent(
        canvas,
        Offset(size.width * 0.8, size.height * 0.16),
        15,
        PColors.goldBright,
      );
    }
  }

  @override
  bool shouldRepaint(CrescentStarsPainter old) =>
      old.t != t ||
      old.starCount != starCount ||
      old.showCrescent != showCrescent;
}

/// أفق مسجد: قباب ومآذن ونوافذ مضيئة.
class MosqueSkylinePainter extends CustomPainter {
  MosqueSkylinePainter({required this.silhouette, this.glow = 0.6});
  final Color silhouette;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..color = silhouette;
    final path = Path()..moveTo(0, h);
    // مبانٍ جانبية.
    path.lineTo(0, h * 0.62);
    path.lineTo(w * 0.14, h * 0.62);
    path.lineTo(w * 0.14, h * 0.78);
    path.lineTo(w * 0.26, h * 0.78);
    // مئذنة يسار.
    path.lineTo(w * 0.285, h * 0.78);
    path.lineTo(w * 0.285, h * 0.3);
    path.lineTo(w * 0.272, h * 0.3);
    path.lineTo(w * 0.3, h * 0.06);
    path.lineTo(w * 0.328, h * 0.3);
    path.lineTo(w * 0.315, h * 0.3);
    path.lineTo(w * 0.315, h * 0.78);
    // قبة وسطى.
    path.lineTo(w * 0.36, h * 0.78);
    path.quadraticBezierTo(w * 0.38, h * 0.34, w * 0.5, h * 0.3);
    path.quadraticBezierTo(w * 0.62, h * 0.34, w * 0.64, h * 0.78);
    // مئذنة يمين.
    path.lineTo(w * 0.685, h * 0.78);
    path.lineTo(w * 0.685, h * 0.3);
    path.lineTo(w * 0.672, h * 0.3);
    path.lineTo(w * 0.7, h * 0.06);
    path.lineTo(w * 0.728, h * 0.3);
    path.lineTo(w * 0.715, h * 0.3);
    path.lineTo(w * 0.715, h * 0.78);
    path.lineTo(w * 0.74, h * 0.78);
    path.lineTo(w * 0.74, h * 0.62);
    path.lineTo(w * 0.88, h * 0.62);
    path.lineTo(w * 0.88, h * 0.74);
    path.lineTo(w, h * 0.74);
    path.lineTo(w, h);
    path.close();
    canvas.drawPath(path, paint);
    // قاعدة أرضية تصل الأفق بحافة الشاشة دون فراغ.
    canvas.drawRect(Rect.fromLTWH(0, h * 0.78, w, h * 0.22), paint);
    // هلال فوق القبة.
    drawCrescent(
      canvas,
      Offset(w * 0.5, h * 0.2),
      h * 0.09,
      PColors.goldBright.withValues(alpha: 0.5 + 0.5 * glow),
    );
    // نوافذ مضيئة.
    final win = Paint()
      ..color = PColors.goldBright.withValues(alpha: 0.15 + 0.5 * glow);
    for (final fx in [0.07, 0.2, 0.42, 0.5, 0.58, 0.8, 0.93]) {
      final cx = w * fx;
      final top = h * 0.82;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 2, top, 4, h * 0.09),
          const Radius.circular(2.5),
        ),
        win,
      );
    }
  }

  @override
  bool shouldRepaint(MosqueSkylinePainter old) =>
      old.silhouette != silhouette || old.glow != glow;
}

/// فانوس رمضاني متوهّج.
class LanternPainter extends CustomPainter {
  LanternPainter({required this.glow});
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    // هالة.
    canvas.drawCircle(
      Offset(cx, h * 0.55),
      w * 0.62,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                PColors.goldBright.withValues(alpha: 0.32 + 0.3 * glow),
                PColors.goldBright.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(cx, h * 0.55), radius: w * 0.62),
            ),
    );
    final frame = Paint()
      ..color = PColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    // سلسلة وغطاء.
    canvas.drawLine(Offset(cx, 0), Offset(cx, h * 0.14), frame);
    canvas.drawCircle(Offset(cx, h * 0.17), 3, frame);
    final cap = Path()
      ..moveTo(cx - w * 0.3, h * 0.34)
      ..quadraticBezierTo(cx, h * 0.14, cx + w * 0.3, h * 0.34)
      ..close();
    canvas.drawPath(cap, Paint()..color = PColors.goldDeep);
    // جسم زجاجي مضيء.
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - w * 0.3, h * 0.34, w * 0.6, h * 0.44),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = RadialGradient(
          colors: [
            PColors.goldPale.withValues(alpha: 0.95),
            PColors.goldBright.withValues(alpha: 0.55 + 0.35 * glow),
            PColors.gold.withValues(alpha: 0.35),
          ],
        ).createShader(body.outerRect),
    );
    canvas.drawRRect(body, frame);
    canvas.drawLine(
      Offset(cx - w * 0.3, h * 0.56),
      Offset(cx + w * 0.3, h * 0.56),
      frame,
    );
    // قاعدة وشرّابة.
    canvas.drawLine(
      Offset(cx - w * 0.22, h * 0.82),
      Offset(cx + w * 0.22, h * 0.82),
      frame,
    );
    canvas.drawLine(Offset(cx, h * 0.82), Offset(cx, h * 0.96), frame);
    canvas.drawCircle(Offset(cx, h * 0.97), 2.6, Paint()..color = PColors.gold);
  }

  @override
  bool shouldRepaint(LanternPainter old) => old.glow != glow;
}

// ---------------------------------------------------------------------------
// أقواس المحراب
// ---------------------------------------------------------------------------

Path mihrabArchPath(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  final archH = math.min(h * 0.42, w * 0.62);
  return Path()
    ..moveTo(rect.left, rect.bottom)
    ..lineTo(rect.left, rect.top + archH)
    ..quadraticBezierTo(
      rect.left,
      rect.top + archH * 0.28,
      rect.center.dx - w * 0.16,
      rect.top + archH * 0.16,
    )
    ..quadraticBezierTo(
      rect.center.dx - w * 0.05,
      rect.top + archH * 0.05,
      rect.center.dx,
      rect.top,
    )
    ..quadraticBezierTo(
      rect.center.dx + w * 0.05,
      rect.top + archH * 0.05,
      rect.center.dx + w * 0.16,
      rect.top + archH * 0.16,
    )
    ..quadraticBezierTo(
      rect.right,
      rect.top + archH * 0.28,
      rect.right,
      rect.top + archH,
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

/// قوس مموّج (scallop) لبطاقة البطل — توقيع المراجع.
Path scallopArchPath(Rect rect) {
  final w = rect.width;
  final h = rect.height;
  final top = rect.top;
  final shoulderY = top + math.min(h * 0.3, 74);
  final path = Path()
    ..moveTo(rect.left, rect.bottom)
    ..lineTo(rect.left, shoulderY + 26)
    ..quadraticBezierTo(
      rect.left,
      shoulderY,
      rect.left + w * 0.14,
      shoulderY - 6,
    )
    ..quadraticBezierTo(
      rect.left + w * 0.26,
      shoulderY - 34,
      rect.left + w * 0.38,
      shoulderY - 30,
    )
    ..quadraticBezierTo(
      rect.center.dx - w * 0.06,
      top + 16,
      rect.center.dx,
      top,
    )
    ..quadraticBezierTo(
      rect.center.dx + w * 0.06,
      top + 16,
      rect.right - w * 0.38,
      shoulderY - 30,
    )
    ..quadraticBezierTo(
      rect.right - w * 0.26,
      shoulderY - 34,
      rect.right - w * 0.14,
      shoulderY - 6,
    )
    ..quadraticBezierTo(rect.right, shoulderY, rect.right, shoulderY + 26)
    ..lineTo(rect.right, rect.bottom)
    ..close();
  return path;
}

class ScallopArchClipper extends CustomClipper<Path> {
  const ScallopArchClipper();
  @override
  Path getClip(Size size) => scallopArchPath(Offset.zero & size);
  @override
  bool shouldReclip(ScallopArchClipper old) => false;
}

/// حدّ ذهبي مزدوج متوهّج على قوس البطل.
class ScallopArchBorderPainter extends CustomPainter {
  ScallopArchBorderPainter({required this.glow});
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      scallopArchPath(rect.deflate(1.2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = PColors.gold.withValues(alpha: 0.65 + 0.35 * glow),
    );
    canvas.drawPath(
      scallopArchPath(rect.deflate(7)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = PColors.goldBright.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(ScallopArchBorderPainter old) => old.glow != glow;
}

// أسماء قديمة محفوظة للتوافق (بهوية جديدة).
class SakuraPetals extends StatelessWidget {
  const SakuraPetals({super.key, this.child, this.count = 0});
  final Widget? child;
  final int count;
  @override
  Widget build(BuildContext context) => child ?? const SizedBox.shrink();
}

class EnsoPainter extends CustomPainter {
  EnsoPainter({
    this.color = PColors.gold,
    this.progress = 1,
    this.rotation = 0,
  });
  final Color color;
  final double progress;
  final double rotation;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      (Offset.zero & size).deflate(4),
      -math.pi / 2 + rotation,
      math.pi * 1.7 * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(EnsoPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.rotation != rotation;
}

/// زخرفة عمودية: نجوم ذهبية وخط (بديل التوقيع القديم).
class VerticalJapanese extends StatelessWidget {
  const VerticalJapanese({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          CustomPaint(
            size: const Size(15, 15),
            painter: EightPointStarPainter(
              color: PColors.gold.withValues(alpha: 0.9 - i * 0.25),
            ),
          ),
          if (i < 2)
            Container(
              width: 1,
              height: 16,
              color: PColors.gold.withValues(alpha: 0.5),
            ),
        ],
      ],
    );
  }
}
