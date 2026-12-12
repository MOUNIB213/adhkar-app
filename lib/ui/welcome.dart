/// شاشة ترحيب «ذكر» عند بدء التطبيق — نظيفة v4.0.0.
/// سطح مسطح واحد (كريمي فاتح / زمردي داكن)، اللوغو الحالي،
/// «ذكر» و«وقتك مع الله أجمل»، بلا نجوم أو هلال أو فوانيس
/// أو أقواس أو توهجات أو تدرجات. حركة دخول هادئة قصيرة
/// تحترم تقليل الحركة، قابلة للتخطي بالنقر، وتختفي تلقائيًا.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme.dart' show AppBrand, MotionPrefs, MotionTokens;
import 'glass.dart' show BrandLogo;

/// أسطح مسطحة نظيفة لشاشة الترحيب.
abstract final class _WelcomePalette {
  static const lightBg = Color(0xFFF4F8F7);
  static const darkBg = Color(0xFF0B2A22);
  static const cream = Color(0xFFFFEFD6);
  static const creamSoft = Color(0xFFC9D8CF);
  static const ink = Color(0xFF1C2B25);
  static const inkSoft = Color(0xFF4C5F57);
  static const gold = Color(0xFFD9B36A);
  static const goldDeep = Color(0xFF8A6414);
}

class WelcomeSplash extends StatefulWidget {
  const WelcomeSplash({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<WelcomeSplash> createState() => _WelcomeSplashState();
}

class _WelcomeSplashState extends State<WelcomeSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter;
  late final Animation<double> _curved;
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(vsync: this, duration: MotionTokens.enter);
    _curved = CurvedAnimation(parent: _enter, curve: MotionTokens.enterCurve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_timer != null) return;
    if (MotionPrefs.enabled(context)) {
      _enter.forward();
      _timer = Timer(const Duration(milliseconds: 2300), _finish);
    } else {
      _enter.value = 1;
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? _WelcomePalette.cream : _WelcomePalette.ink;
    final soft = dark ? _WelcomePalette.creamSoft : _WelcomePalette.inkSoft;
    final accent = dark ? _WelcomePalette.gold : _WelcomePalette.goldDeep;
    final curved = _curved;

    return Semantics(
      label: 'ذكر — وقتك مع الله أجمل. انقر للتخطي',
      button: true,
      child: GestureDetector(
        onTap: _finish,
        behavior: HitTestBehavior.opaque,
        child: ColoredBox(
          color: dark ? _WelcomePalette.darkBg : _WelcomePalette.lightBg,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final logoSize = (constraints.maxWidth * 0.34).clamp(
                  104.0,
                  148.0,
                );
                final nameSize = (constraints.maxWidth * 0.16).clamp(
                  48.0,
                  64.0,
                );
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 32,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.hasBoundedHeight
                          ? (constraints.maxHeight - 64).clamp(
                              0.0,
                              double.infinity,
                            )
                          : 0.0,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: FadeTransition(
                          opacity: curved,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.03),
                              end: Offset.zero,
                            ).animate(curved),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                BrandLogo(size: logoSize),
                                const SizedBox(height: 28),
                                Text(
                                  AppBrand.name,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Amiri',
                                    fontWeight: FontWeight.w700,
                                    fontSize: nameSize,
                                    height: 1.15,
                                    color: ink,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  AppBrand.tagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 19,
                                    color: accent,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  AppBrand.subtitle,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: soft,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(height: 40),
                                Text(
                                  'انقر للتخطي',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: soft,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
