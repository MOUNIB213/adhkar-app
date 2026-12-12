/// مكوّنات «ذكر» v4.0 النظيفة — أسطح مسطحة هادئة بلا زخارف:
/// لا سماء ولا نجوم ولا فوانيس ولا أقواس ولا زجاج ولا توهج.
/// زمردي داكن وذهبي دافئ وأسطح رملية/كريمية، حدود رقيقة،
/// مساحات سخية وتسلسل واضح. أسماء المكوّنات محفوظة للتوافق.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// خلفية التطبيق: لون ثابت نظيف، ومحتوى بسقف عرض مريح على
/// الشاشات الواسعة حتى يبقى متجاوباً دون تمدد مفرط.
class PremiumBackground extends StatelessWidget {
  const PremiumBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.page,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = Responsive.contentMaxWidth(constraints.maxWidth);
          if (!maxWidth.isFinite) return child;
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// سطح بطاقة مسطح: لون ثابت وحدّ رقيق وظل خفيف جداً عند الحاجة.
/// [blur]/[gradient]/[glow] أسماء توافق فقط؛ v4 لا يستخدمها بصرياً
/// إلا ظلاً خفيفاً، والتدرجات الممررة تُستبدل بلون ثابت نظيف.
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
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double radius;
  final bool blur;
  final Gradient? gradient;
  final Color? borderColor;
  final bool glow;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final borderRadius = BorderRadius.circular(radius);
    final card = Container(
      decoration: BoxDecoration(
        color: color ?? (gradient == null ? pal.card : PColors.deepBlue),
        borderRadius: borderRadius,
        border: Border.all(color: borderColor ?? pal.line),
        boxShadow: glow ? GlassTokens.glow(context.isDark) : null,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: padding ?? CardTokens.padding,
              child: gradient == null
                  ? child
                  : DefaultTextStyle.merge(
                      style: const TextStyle(color: PColors.ivory),
                      child: IconTheme.merge(
                        data: const IconThemeData(color: PColors.ivory),
                        child: child,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    return onTap == null ? card : PressableScale(child: card);
  }
}

/// بطاقة رئيسية نظيفة.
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
    child: child,
  );
}

/// بطاقة ثانوية نظيفة.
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
    padding: padding ?? const EdgeInsets.all(16),
    onTap: onTap,
    radius: radius,
    glow: false,
    child: child,
  );
}

/// سطح قائمة نظيف (اسم قديم محفوظ).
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

/// بطاقة رملية دافئة بنص داكن دائماً لتباين مضمون في الوضعين.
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
      color: PColors.ivory,
      borderColor: PColors.goldSand,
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

/// بطاقة زمردية ثابتة بنص كريمي دائماً (اسم قديم محفوظ).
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
      color: PColors.deepBlue,
      borderColor: highlight ? PColors.gold : PColors.deepBlue,
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: PColors.ivory),
        child: IconTheme.merge(
          data: const IconThemeData(color: PColors.ivory),
          child: child,
        ),
      ),
    );
  }
}

/// زر أساسي/ثانوي نظيف بلمس 52px وانكماش فوري هادئ.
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
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
    return PressableScale(
      child: filled
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              child: child,
            ),
    );
  }
}

/// زر أيقونة دائري 48px مع تسمية وصول.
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
    final effective = size < 48 ? 48.0 : size;
    return Tooltip(
      message: tooltip,
      child: PressableScale(
        child: GlassSurface(
          radius: Radii.pill,
          padding: EdgeInsets.zero,
          glow: false,
          onTap: onPressed,
          child: SizedBox(
            width: effective,
            height: effective,
            child: Icon(icon, size: 22, color: context.palette.ink),
          ),
        ),
      ),
    );
  }
}

/// عنوان قسم بسيط دون زخرفة.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 2,
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// ترويسة شاشة نظيفة: أيقونة Fluent وعنوان/فرعي واضحان.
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
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (iconAsset != null) ...[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: context.palette.line),
            ),
            child: FluentIcon(iconAsset!, size: 36),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// فاصل بسيط (اسم قديم محفوظ).
class GoldDivider extends StatelessWidget {
  const GoldDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Divider(color: context.palette.line, height: 1, thickness: 1);
}

/// نص بارز بلون ثابت نظيف (اسم قديم محفوظ، بلا تدرج).
class GoldGradientText extends StatelessWidget {
  const GoldGradientText(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      textAlign: TextAlign.center,
      maxLines: 1,
      softWrap: false,
      style: style.copyWith(
        color: context.isDark ? PColors.goldBright : PColors.goldDeep,
        backgroundColor: Colors.transparent,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

/// علامة اسم بسيطة (اسم قديم محفوظ).
class HankoSeal extends StatelessWidget {
  const HankoSeal({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: PColors.deepBlue,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Text(
        AppBrand.name,
        style: TextStyle(
          fontFamily: 'Amiri',
          fontWeight: FontWeight.w700,
          fontSize: size * 0.4,
          color: PColors.ivory,
          height: 1,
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

/// شعار «ذكر» ثلاثي الأبعاد كما هو، بلا إطار أو توهج.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 96});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        'assets/branding/logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

/// شريط تنقّل سفلي نظيف مسطح (اسم قديم محفوظ).
class FloatingGlassNav extends StatelessWidget {
  const FloatingGlassNav({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = width >= 800 ? (width - 760) / 2 : 12.0;
    return Container(
      margin: EdgeInsets.fromLTRB(horizontal, 6, horizontal, 12),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pal.line),
        boxShadow: GlassTokens.glow(context.isDark),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(24), child: child),
    );
  }
}

/// حلقة تقدّم بسيطة بلون ثابت وحركة قصيرة.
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
          duration: enabled ? const Duration(milliseconds: 300) : Duration.zero,
          curve: Curves.easeOutQuart,
          builder: (context, value, _) => Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _RingPainter(
                  progress: value,
                  strokeWidth: strokeWidth,
                  track: trackColor ?? context.palette.line,
                  color: context.isDark
                      ? const Color(0xFF8FD3C9)
                      : PColors.deepBlue,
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

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.track,
    required this.color,
  });
  final double progress;
  final double strokeWidth;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2 + 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, base..color = track);
    if (progress <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0, 1),
      false,
      base..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.strokeWidth != strokeWidth ||
      old.track != track ||
      old.color != color;
}
