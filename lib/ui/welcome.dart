/// شاشة ترحيب «ذكر» عند بدء التطبيق: لوغو ثلاثي الأبعاد يدخل
/// بحركة ناعمة داخل قوس محراب ذهبي، هلال ونجوم متلألئة، أفق
/// مسجد وفانوسان، و«ذكر — وقتك مع الله أجمل». قابلة للتخطي
/// بالنقر، وتختفي تلقائيًا؛ مع تعطيل الحركة تظهر ثابتة قصيرًا.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'glass.dart';

class WelcomeSplash extends StatefulWidget {
  const WelcomeSplash({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<WelcomeSplash> createState() => _WelcomeSplashState();
}

class _WelcomeSplashState extends State<WelcomeSplash>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _ambient;
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    if (MotionPrefs.enabled(context)) {
      _enter.forward();
      _ambient.repeat(reverse: true);
      _timer = Timer(const Duration(milliseconds: 2600), _finish);
    } else {
      _enter.value = 1;
      _ambient.value = 0.5;
      _timer = Timer(const Duration(milliseconds: 1100), _finish);
    }
  }

  void _finish() {
    if (_leaving || !mounted) return;
    _leaving = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _enter.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Animation<double> _seg(double begin, double end) => CurvedAnimation(
    parent: _enter,
    curve: Interval(begin, end, curve: Curves.easeOutCubic),
  );

  @override
  Widget build(BuildContext context) {
    final logoIn = _seg(0, 0.55);
    final nameIn = _seg(0.3, 0.8);
    final tagIn = _seg(0.5, 1);
    return Semantics(
      label: 'ذكر — وقتك مع الله أجمل. انقر للتخطي',
      button: true,
      child: GestureDetector(
        onTap: _finish,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // سماء الليل دائمًا في الترحيب (هوية اللوغو).
            const DecoratedBox(
              decoration: BoxDecoration(gradient: PColors.nightGradient),
            ),
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) => CustomPaint(
                  painter: CrescentStarsPainter(
                    t: _ambient.value,
                    starCount: 80,
                    showCrescent: false,
                  ),
                ),
              ),
            ),
            // أفق مسجد وفانوسان.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 104,
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) => CustomPaint(
                  painter: MosqueSkylinePainter(
                    silhouette: PColors.abyss.withValues(alpha: 0.96),
                    glow: 0.55 + 0.45 * _ambient.value,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 90,
              right: 22,
              width: 44,
              height: 104,
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) =>
                    CustomPaint(painter: LanternPainter(glow: _ambient.value)),
              ),
            ),
            Positioned(
              top: 90,
              left: 22,
              width: 44,
              height: 104,
              child: AnimatedBuilder(
                animation: _ambient,
                builder: (context, _) => CustomPaint(
                  painter: LanternPainter(glow: 1 - _ambient.value),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 2),
                  // اللوغو داخل قوس محراب زجاجي متوهّج.
                  FadeTransition(
                    opacity: logoIn,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.82, end: 1).animate(
                        CurvedAnimation(
                          parent: logoIn,
                          curve: Curves.easeOutBack,
                        ),
                      ),
                      child: AnimatedBuilder(
                        animation: _ambient,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(0, -5 * _ambient.value),
                          child: child,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(196, 226),
                              painter: _ArchFramePainter(),
                            ),
                            const BrandLogo(size: 128),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeTransition(
                    opacity: nameIn,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      ).animate(nameIn),
                      child: const GoldGradientText(
                        AppBrand.name,
                        style: TextStyle(
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.w700,
                          fontSize: 64,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                  FadeTransition(
                    opacity: tagIn,
                    child: Column(
                      children: [
                        const Text(
                          'وقتك مع الله أجمل',
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w800,
                            fontSize: 19,
                            color: PColors.ivory,
                            backgroundColor: Colors.transparent,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppBrand.subtitle,
                          style: TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: PColors.ivory.withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SizedBox(width: 150, child: GoldDivider()),
                      ],
                    ),
                  ),
                  const Spacer(flex: 3),
                  FadeTransition(
                    opacity: tagIn,
                    child: Text(
                      'انقر للتخطي',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: PColors.ivory.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  const SizedBox(height: 132),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawPath(
      mihrabArchPath(rect.deflate(2)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = PColors.gold.withValues(alpha: 0.9),
    );
    canvas.drawPath(
      mihrabArchPath(rect.deflate(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = PColors.goldBright.withValues(alpha: 0.45),
    );
    drawCrescent(canvas, Offset(size.width / 2, 6), 9, PColors.goldBright);
  }

  @override
  bool shouldRepaint(_ArchFramePainter old) => false;
}
