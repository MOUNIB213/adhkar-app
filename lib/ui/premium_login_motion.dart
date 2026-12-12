/// غلاف بصري نظيف لصفحة الدخول — v4.0.0.
/// سطح مسطح واحد (كريمي فاتح / زمردي داكن) وحركة دخول هادئة
/// قصيرة، بلا نجوم أو توهجات أو حلقات أو تدرجات.
/// لا يحتوي على أي منطق مصادقة: لفّ به واجهة تسجيل الدخول
/// الحالية للمحافظة على Firebase وTelegram كما هي.
library;

import 'package:material_ui/material_ui.dart';

import '../theme.dart' show MotionPrefs, MotionTokens;

/// أسطح مسطحة نظيفة لخلفية الدخول.
abstract final class _LoginPalette {
  static const lightBg = Color(0xFFFFF6E3);
  static const darkBg = Color(0xFF0B3D33);
}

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
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: MotionTokens.enter,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _enter,
    curve: MotionTokens.enterCurve,
  );
  bool _started = false;

  bool get _reduced => widget.reduceMotion ?? !MotionPrefs.enabled(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _enter.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _enter.forward();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumLoginMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_reduced && _enter.value != 1) _enter.value = 1;
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final curved = _curved;
    final content = FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.03),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
    return ColoredBox(
      color: dark ? _LoginPalette.darkBg : _LoginPalette.lightBg,
      child: widget.scrollable
          ? SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontal = constraints.maxWidth < 360 ? 16.0 : 24.0;
                  const vertical = 24.0;
                  final minHeight = constraints.hasBoundedHeight
                      ? (constraints.maxHeight - vertical * 2).clamp(
                          0.0,
                          double.infinity,
                        )
                      : 0.0;
                  return SingleChildScrollView(
                    padding: EdgeInsets.symmetric(
                      horizontal: horizontal,
                      vertical: vertical,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minHeight),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: content,
                        ),
                      ),
                    ),
                  );
                },
              ),
            )
          : content,
    );
  }
}
