import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// غلاف بصري متحرك لصفحة الدخول. لا يحتوي على أي منطق مصادقة.
/// لفّ به واجهة تسجيل الدخول الحالية للمحافظة على Firebase وTelegram.
class PremiumLoginMotion extends StatefulWidget {
  const PremiumLoginMotion({
    super.key,
    required this.child,
    this.reduceMotion,
    this.scrollable = true,
  });

  final Widget child;

  /// null = اتبع إعداد تقليل الحركة في التطبيق والنظام.
  final bool? reduceMotion;

  /// عطّلها عندما تملك الشاشة تمريرها الخاص (LoginScreen الحالية)
  /// حتى لا تتداخل قائمتا تمرير.
  final bool scrollable;

  @override
  State<PremiumLoginMotion> createState() => _PremiumLoginMotionState();
}

class _PremiumLoginMotionState extends State<PremiumLoginMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  );

  bool get _reduced => widget.reduceMotion ?? !MotionPrefs.enabled(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumLoginMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_reduced) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomRight,
                colors: dark
                    ? const [
                        Color(0xFF203D55),
                        Color(0xFF172B3B),
                        Color(0xFF081521),
                      ]
                    : const [
                        Color(0xFFF3EFE5),
                        Color(0xFFE9E0CB),
                        Color(0xFFDCE7EA),
                      ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              painter: _LoginAtmospherePainter(
                progress: _reduced ? 0 : _controller.value,
              ),
            ),
          ),
        ),
        if (widget.scrollable)
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: widget.child,
              ),
            ),
          )
        else
          widget.child,
      ],
    );
  }
}

class _LoginAtmospherePainter extends CustomPainter {
  const _LoginAtmospherePainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .22);
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0x44C7A66A)
              .withValues(alpha: .35 + .15 * math.sin(progress * math.pi * 2)),
          const Color(0x00C7A66A),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * .65));
    canvas.drawCircle(center, size.width * .65, glow);

    final starPaint = Paint()..color = const Color(0x99F3EFE5);
    for (var i = 0; i < 42; i++) {
      final x = ((i * 73.0) % 997) / 997 * size.width;
      final y = ((i * 137.0) % 991) / 991 * size.height;
      final pulse = .45 + .35 * math.sin(progress * math.pi * 2 + i);
      canvas.drawCircle(
        Offset(x, y),
        i % 5 == 0 ? 1.5 : 0.8,
        starPaint..color = const Color(0x99F3EFE5).withValues(alpha: pulse),
      );
    }

    final ringRect = Rect.fromCenter(center: center, width: 150, height: 150);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const SweepGradient(
        colors: [Color(0x00C7A66A), Color(0xFFC7A66A), Color(0x00C7A66A)],
      ).createShader(ringRect);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * math.pi * 2);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawOval(ringRect, ring);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LoginAtmospherePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
