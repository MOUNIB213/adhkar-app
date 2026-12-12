/// مكوّنات Gamification «ذكر» v5.0 — بطاقات ملوّنة نابضة بتدرجات
/// حية، أزرار ثلاثية الأبعاد بحافة سفلية سميكة تنضغط فعلياً،
/// حلقات وأشرطة تقدّم متحركة، شارات ونجوم، مسار محطات، واحتفال
/// كونفيتي خفيف يحترم Reduce Motion. أسطح كريمية لا أبيض نقي،
/// أيقونات Fluent 3D كما هي، وأهداف لمس ≥48.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import '../gamification.dart';
import '../theme.dart';
import 'glass.dart' show BrandLogo, FluentIcon;

/// لوحة لعب نابضة هادئة تناسب تطبيقاً دينياً.
abstract final class GameColors {
  static const emerald = Color(0xFF0E9F6E);
  static const emeraldDeep = Color(0xFF067A54);
  static const teal = Color(0xFF0EA5A4);
  static const sky = Color(0xFF2E9BFF);
  static const violet = Color(0xFF7C5CFC);
  static const coral = Color(0xFFFF7A59);
  static const rose = Color(0xFFF0567A);
  static const amber = Color(0xFFF5A623);
  static const gold = Color(0xFFFFC93C);
  static const cream = Color(0xFFFFF6E3);
  static const creamDeep = Color(0xFFFFE9C2);
  static const ink = Color(0xFF14342B);

  static const heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0B7A5C), Color(0xFF0F766E), Color(0xFF0369A1)],
  );
  static const goldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFFD66B), Color(0xFFF5A623)],
  );
  static const coralGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFC2410C), Color(0xFFBE123C)],
  );
  static const violetGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF7C3AED), Color(0xFF5B3EDB)],
  );
  static const skyGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF0369A1), Color(0xFF1D63C9)],
  );
  static const emeraldGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF087F5B), Color(0xFF067A54)],
  );

  /// تدرجات متناوبة للبطاقات والمحطات.
  static const cycle = [
    emeraldGradient,
    goldGradient,
    skyGradient,
    coralGradient,
    violetGradient,
  ];
  static const cycleSolid = [emerald, amber, sky, coral, violet];

  /// نسخ أغمق للوضع الفاتح: الألوان الساطعة على الكريمي تباينها
  /// ضعيف، فتُستخدم هذه للأيقونات والأعمدة على الأسطح الفاتحة.
  static const cycleSolidLight = [
    Color(0xFF087F5B),
    Color(0xFFB45309),
    Color(0xFF0369A1),
    Color(0xFFC2410C),
    Color(0xFF7C3AED),
  ];

  static List<Color> cycleSolidFor(bool dark) =>
      dark ? cycleSolid : cycleSolidLight;

  /// لون النص/الأيقونة المقروء فوق تدرج: حبر داكن فوق الذهبي
  /// الفاتح، وكريمي فوق بقية التدرجات (المغمّقة لتباين AA).
  static Color foregroundOn(Gradient? gradient) =>
      gradient == goldGradient ? ink : cream;

  static Color cycleForeground(int index) =>
      foregroundOn(cycle[index % cycle.length]);
  static const cycleEdge = [
    emeraldDeep,
    Color(0xFFC77F0A),
    Color(0xFF1D63C9),
    Color(0xFFC23A5E),
    Color(0xFF5B3EDB),
  ];
}

/// بطاقة لعب: تدرج حي أو سطح كريمي، زوايا كبيرة، وحافة سفلية
/// سميكة تعطي إحساس القطعة القابلة للضغط.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.gradient,
    this.color,
    this.edgeColor,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.radius = 26,
  });

  final Widget child;
  final Gradient? gradient;
  final Color? color;
  final Color? edgeColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final borderRadius = BorderRadius.circular(radius);
    final edge =
        edgeColor ??
        (gradient != null
            ? GameColors.emeraldDeep
            : (dark ? const Color(0xFF0A2E27) : GameColors.creamDeep));
    final card = Container(
      decoration: BoxDecoration(
        gradient: gradient,
        color: gradient == null
            ? (color ?? (dark ? context.palette.card : GameColors.cream))
            : null,
        borderRadius: borderRadius,
        border: Border.all(color: edge, width: 1.4),
        boxShadow: [
          // حافة سفلية سميكة كقطعة لعب (ظل صلب مزاح).
          BoxShadow(color: edge, offset: const Offset(0, 5)),
          BoxShadow(
            color: PColors.abyss.withValues(alpha: dark ? 0.35 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: padding,
              child: gradient == null
                  ? child
                  : DefaultTextStyle.merge(
                      style: TextStyle(
                        color: GameColors.foregroundOn(gradient),
                      ),
                      child: IconTheme.merge(
                        data: IconThemeData(
                          color: GameColors.foregroundOn(gradient),
                        ),
                        child: child,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    return onTap == null ? card : PressableScale(scale: 0.98, child: card);
  }
}

/// زر لعب ثلاثي الأبعاد: حافة سفلية سميكة تنهار عند الضغط
/// فينزل الزر فعلياً، مع اهتزاز لمسي خفيف.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = GameColors.emeraldGradient,
    this.edgeColor = GameColors.emeraldDeep,
    this.foreground = GameColors.cream,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient gradient;
  final Color edgeColor;
  final Color foreground;
  final bool expand;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final motion = MotionPrefs.enabled(context);
    final depth = _pressed && motion ? 1.0 : 5.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled
            ? (_) {
                HapticFeedback.lightImpact();
                setState(() => _pressed = true);
              }
            : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onPressed!();
              }
            : null,
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: motion ? MotionTokens.press : Duration.zero,
          curve: MotionTokens.pressCurve,
          transform: Matrix4.translationValues(
            0,
            _pressed && motion ? 4 : 0,
            0,
          ),
          constraints: const BoxConstraints(minHeight: 54, minWidth: 48),
          width: widget.expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            gradient: enabled ? widget.gradient : null,
            color: enabled ? null : context.palette.line,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: enabled ? widget.edgeColor : context.palette.soft,
                offset: Offset(0, depth),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: widget.foreground),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: enabled ? widget.foreground : context.palette.soft,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// شريط تقدّم لعب سميك متحرك بلمعة، قيمة 0..1.
class GameProgressBar extends StatelessWidget {
  const GameProgressBar({
    super.key,
    required this.value,
    this.height = 16,
    this.gradient = GameColors.goldGradient,
    this.trackColor,
  });

  final double value;
  final double height;
  final Gradient gradient;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final motion = MotionPrefs.enabled(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.clamp(0, 1)),
      duration: motion ? const Duration(milliseconds: 450) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Container(
        height: height,
        decoration: BoxDecoration(
          color:
              trackColor ??
              (context.isDark ? const Color(0xFF123A32) : GameColors.creamDeep),
          borderRadius: BorderRadius.circular(height),
          border: Border.all(color: GameColors.ink.withValues(alpha: 0.08)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: v.clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(height),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    height: height * 0.38,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: GameColors.cream.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(height),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// حلقة تقدّم لعب ملوّنة متحركة.
class GameRing extends StatelessWidget {
  const GameRing({
    super.key,
    required this.progress,
    required this.child,
    this.size = 92,
    this.strokeWidth = 11,
    this.color = GameColors.gold,
    this.trackColor,
  });

  final double progress;
  final Widget child;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final motion = MotionPrefs.enabled(context);
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: progress.clamp(0, 1)),
          duration: motion ? const Duration(milliseconds: 450) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _GameRingPainter(
                  progress: value,
                  strokeWidth: strokeWidth,
                  color: color,
                  track:
                      trackColor ??
                      (context.isDark
                          ? const Color(0xFF123A32)
                          : GameColors.creamDeep),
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

class _GameRingPainter extends CustomPainter {
  _GameRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.track,
  });
  final double progress;
  final double strokeWidth;
  final Color color;
  final Color track;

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
    // نقطة نهاية مضيئة كجوهرة على الحلقة.
    final angle = -math.pi / 2 + math.pi * 2 * progress.clamp(0, 1);
    final center = rect.center;
    final radius = rect.width / 2;
    canvas.drawCircle(
      center + Offset(math.cos(angle) * radius, math.sin(angle) * radius),
      strokeWidth * 0.42,
      Paint()..color = GameColors.cream,
    );
  }

  @override
  bool shouldRepaint(_GameRingPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.track != track ||
      old.strokeWidth != strokeWidth;
}

/// نجوم اليوم 0..3 بنبض خفيف عند الامتلاء.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 26});
  final int stars;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: i < stars ? 1 : 0.82),
              duration: MotionPrefs.enabled(context)
                  ? const Duration(milliseconds: 320)
                  : Duration.zero,
              curve: Curves.elasticOut,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: Icon(
                i < stars ? Icons.star_rounded : Icons.star_border_rounded,
                size: size,
                color: i < stars
                    ? GameColors.gold
                    : GameColors.cream.withValues(alpha: 0.65),
                shadows: i < stars
                    ? [
                        Shadow(
                          color: GameColors.amber.withValues(alpha: 0.7),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// شريحة إحصاء صغيرة (سلسلة/نقاط) بأيقونة Fluent.
class GameStatChip extends StatelessWidget {
  const GameStatChip({
    super.key,
    required this.iconAsset,
    required this.value,
    required this.label,
  });
  final String iconAsset;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: GameColors.ink.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GameColors.cream.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FluentIcon(iconAsset, size: 24),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value $label',
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                  color: GameColors.cream,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// بطاقة اللاعب (HUD): اللوغو تميمة، المستوى، شريط XP،
/// السلسلة والنقاط ونجوم اليوم — كلها من بيانات فعلية.
class PlayerHud extends StatelessWidget {
  const PlayerHud({super.key, required this.input, this.onTap});
  final GameInput input;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final points = gamePoints(input);
    final level = gameLevelFor(points);
    return GameCard(
      gradient: GameColors.heroGradient,
      edgeColor: const Color(0xFF075E4A),
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: GameColors.goldGradient,
                  border: Border.all(color: GameColors.cream, width: 2.4),
                ),
                child: const BrandLogo(size: 58),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'المستوى ${level.level} • ${level.title}',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.w800,
                          fontSize: 19,
                          color: GameColors.cream,
                        ),
                      ),
                    ),
                    Text(
                      level.nextAt == null
                          ? 'بلغت أعلى مستوى — بارك الله فيك'
                          : 'بقي ${level.pointsToNext} نقطة للمستوى '
                                '${level.level + 1}',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: GameColors.cream.withValues(alpha: 0.92),
                      ),
                    ),
                  ],
                ),
              ),
              StarRow(stars: input.starsToday),
            ],
          ),
          const SizedBox(height: 14),
          GameProgressBar(
            value: level.progress,
            height: 18,
            trackColor: GameColors.ink.withValues(alpha: 0.28),
          ),
          const SizedBox(height: 6),
          Text(
            '$points نقطة مواظبة',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: GameColors.cream,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GameStatChip(
                iconAsset: 'assets/icons/heart.png',
                value: '${input.streak}',
                label: input.streak == 1 ? 'يوم سلسلة' : 'أيام سلسلة',
              ),
              GameStatChip(
                iconAsset: 'assets/icons/check.png',
                value: '${input.completedDays}',
                label: 'يوم مكتمل',
              ),
              GameStatChip(
                iconAsset: 'assets/icons/tasbih.png',
                value: '${input.tasbihCycles}',
                label: 'دورة مسبحة',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ميدالية شارة: ملوّنة إن فُتحت، باهتة مع شريط تقدّم إن قُفلت.
class BadgeMedal extends StatelessWidget {
  const BadgeMedal({super.key, required this.badge, required this.index});
  final GameBadge badge;
  final int index;

  @override
  Widget build(BuildContext context) {
    final gradient = GameColors.cycle[index % GameColors.cycle.length];
    final edge = GameColors.cycleEdge[index % GameColors.cycleEdge.length];
    return GameCard(
      gradient: badge.earned ? gradient : null,
      edgeColor: badge.earned ? edge : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: badge.earned
                  ? GameColors.cream.withValues(alpha: 0.28)
                  : GameColors.creamDeep,
              border: Border.all(
                color: badge.earned
                    ? GameColors.foregroundOn(gradient)
                    : GameColors.amber.withValues(alpha: 0.5),
                width: 2.4,
              ),
            ),
            alignment: Alignment.center,
            child: Opacity(
              opacity: badge.earned ? 1 : 0.45,
              child: FluentIcon(badge.iconAsset, size: 42),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              height: 1.25,
              color: badge.earned
                  ? GameColors.foregroundOn(gradient)
                  : (context.isDark ? context.palette.ink : GameColors.ink),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            badge.earned ? 'مفتوحة ✓' : '${(badge.progress * 100).round()}٪',
            style: TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 12,
              color: badge.earned
                  ? GameColors.foregroundOn(gradient)
                  : context.palette.soft,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (!badge.earned) ...[
            const SizedBox(height: 6),
            GameProgressBar(value: badge.progress, height: 9),
          ],
        ],
      ),
    );
  }
}

/// شبكة شارات متجاوبة.
class BadgesGrid extends StatelessWidget {
  const BadgesGrid({super.key, required this.badges});
  final List<GameBadge> badges;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 720
            ? 5
            : constraints.maxWidth >= 520
            ? 4
            : 3;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: badges.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, i) => StaggerIn(
            index: i,
            child: BadgeMedal(badge: badges[i], index: i),
          ),
        );
      },
    );
  }
}

/// بطاقة تحديات اليوم: مهام حقيقية بنجوم وتقدّم.
class DailyChallengesCard extends StatelessWidget {
  const DailyChallengesCard({
    super.key,
    required this.challenges,
    required this.onOpenTab,
  });
  final List<GameChallenge> challenges;
  final void Function(int tab) onOpenTab;

  @override
  Widget build(BuildContext context) {
    final done = challenges.where((c) => c.done).length;
    return GameCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FluentIcon('assets/icons/sparkles.png', size: 38),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'تحديات اليوم',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: GameColors.goldGradient,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFC77F0A), offset: Offset(0, 3)),
                  ],
                ),
                child: Text(
                  '$done/${challenges.length}',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    color: GameColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < challenges.length; i++) ...[
            _ChallengeRow(
              challenge: challenges[i],
              index: i,
              onTap: () => onOpenTab(challenges[i].tab),
            ),
            if (i < challenges.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({
    required this.challenge,
    required this.index,
    required this.onTap,
  });
  final GameChallenge challenge;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final solid = GameColors.cycleSolidFor(
      context.isDark,
    )[index % GameColors.cycleSolid.length];
    return Semantics(
      button: true,
      label:
          '${challenge.title}: ${(challenge.progress * 100).round()} بالمئة'
          '${challenge.done ? '، مكتمل' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: solid.withValues(alpha: context.isDark ? 0.18 : 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: solid.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              FluentIcon(challenge.iconAsset, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      challenge.title,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    GameProgressBar(
                      value: challenge.progress,
                      height: 10,
                      gradient: LinearGradient(
                        colors: [solid, solid.withValues(alpha: 0.75)],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                challenge.done ? Icons.star_rounded : Icons.star_border_rounded,
                color: challenge.done ? GameColors.amber : context.palette.soft,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مسار محطات الأذكار: عقد ملوّنة متصلة بخط، المكتملة بنجمة.
class AdhkarPath extends StatelessWidget {
  const AdhkarPath({super.key, required this.stops, required this.onOpen});
  final List<GamePathStop> stops;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GameCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const FluentIcon('assets/icons/pin.png', size: 34),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'مسار أذكار اليوم',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final node = constraints.maxWidth < 340 ? 52.0 : 62.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < stops.length; i++) ...[
                      _PathNode(
                        stop: stops[i],
                        index: i,
                        size: node,
                        onTap: onOpen,
                      ),
                      if (i < stops.length - 1)
                        Padding(
                          padding: EdgeInsets.only(top: node / 2 - 3),
                          child: Container(
                            width: 26,
                            height: 6,
                            decoration: BoxDecoration(
                              color: stops[i].done
                                  ? GameColors.emerald
                                  : GameColors.creamDeep,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PathNode extends StatelessWidget {
  const _PathNode({
    required this.stop,
    required this.index,
    required this.size,
    required this.onTap,
  });
  final GamePathStop stop;
  final int index;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final gradient = GameColors.cycle[index % GameColors.cycle.length];
    final edge = GameColors.cycleEdge[index % GameColors.cycleEdge.length];
    return Semantics(
      button: true,
      label: '${stop.section.title}: ${(stop.progress * 100).round()} بالمئة',
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: SizedBox(
          width: size + 18,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: stop.started ? gradient : null,
                      color: stop.started ? null : GameColors.creamDeep,
                      border: Border.all(
                        color: stop.started ? edge : GameColors.amber,
                        width: stop.done ? 3.4 : 2.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: edge.withValues(
                            alpha: stop.started ? 0.45 : 0.12,
                          ),
                          blurRadius: 0,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: stop.started ? 1 : 0.55,
                      child: FluentIcon(stop.section.icon, size: size * 0.62),
                    ),
                  ),
                  if (stop.done)
                    const PositionedDirectional(
                      top: -8,
                      end: -4,
                      child: Icon(
                        Icons.star_rounded,
                        color: GameColors.gold,
                        size: 28,
                        shadows: [
                          Shadow(color: GameColors.amber, blurRadius: 6),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                stop.section.title.replaceFirst('أذكار ', ''),
                textAlign: TextAlign.center,
                maxLines: 2,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                  height: 1.2,
                ),
              ),
              Text(
                '${(stop.progress * 100).round()}٪',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w700,
                  fontSize: 11,
                  color: context.palette.soft,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// احتفال كونفيتي خفيف فوق المحتوى؛ يختفي وحده ويحترم
/// Reduce Motion (لا يُرسم إطلاقاً عند تفعيله).
class ConfettiCelebration extends StatefulWidget {
  const ConfettiCelebration({super.key, required this.trigger});
  final int trigger;

  @override
  State<ConfettiCelebration> createState() => _ConfettiCelebrationState();
}

class _ConfettiCelebrationState extends State<ConfettiCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didUpdateWidget(ConfettiCelebration old) {
    super.didUpdateWidget(old);
    if (widget.trigger != old.trigger && widget.trigger > 0) {
      if (MotionPrefs.enabled(context)) {
        HapticFeedback.mediumImpact();
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!MotionPrefs.enabled(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value == 0 || _controller.value >= 1) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(progress: _controller.value),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});
  final double progress;

  static const _colors = [
    GameColors.emerald,
    GameColors.gold,
    GameColors.sky,
    GameColors.coral,
    GameColors.violet,
    GameColors.teal,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42);
    for (var i = 0; i < 70; i++) {
      final seedX = random.nextDouble();
      final speed = 0.55 + random.nextDouble() * 0.7;
      final sway = random.nextDouble() * math.pi * 2;
      final pieceSize = 5 + random.nextDouble() * 7;
      final color = _colors[i % _colors.length];
      final t = (progress * speed).clamp(0.0, 1.0);
      final x = seedX * size.width + math.sin(sway + t * 6) * 18;
      final y = -20 + t * (size.height * 0.75);
      final alpha = (1 - progress).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(sway + t * 7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: pieceSize,
            height: pieceSize * 0.55,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = color.withValues(alpha: alpha),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.progress != progress;
}

/// عرض احتفال قصير عند إنجاز: كونفيتي + رسالة، دون حجب اللمس
/// إلا على زر الإغلاق، ويُغلق تلقائياً.
Future<void> showGameCelebration(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  if (!context.mounted) return;
  HapticFeedback.mediumImpact();
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) {
      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            GameCard(
              gradient: GameColors.goldGradient,
              edgeColor: const Color(0xFFC77F0A),
              padding: const EdgeInsets.fromLTRB(24, 30, 24, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FluentIcon('assets/icons/sparkles.png', size: 74),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 23,
                      color: GameColors.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                      height: 1.5,
                      color: GameColors.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const StarRow(stars: 3, size: 34),
                  const SizedBox(height: 18),
                  GameButton(
                    label: 'الحمد لله',
                    gradient: GameColors.emeraldGradient,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ],
              ),
            ),
            const Positioned.fill(child: _DialogConfetti()),
          ],
        ),
      );
    },
  );
}

class _DialogConfetti extends StatefulWidget {
  const _DialogConfetti();
  @override
  State<_DialogConfetti> createState() => _DialogConfettiState();
}

class _DialogConfettiState extends State<_DialogConfetti> {
  int _trigger = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _trigger = 1);
    });
  }

  @override
  Widget build(BuildContext context) => ConfettiCelebration(trigger: _trigger);
}
