/// شاشة الدخول v3.0 زجاجية: بطاقة زجاجية تميل بمنظور Matrix4
/// يتبع السحب، أيقونات Fluent 3D عائمة في أقراص زجاجية
/// (parallax)، حلقة ذهبية دوّارة خلف اللوغو، قلب flip بين
/// الدخول وإنشاء الحساب، وعلامة نجاح. تحترم تعطيل الحركة.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../auth.dart';
import '../config.dart';
import '../theme.dart';
import '../ui/glass.dart';
import '../ui/premium_login_motion.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSignedIn});
  final void Function(Session session) onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _auth = AuthService();
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  late final AnimationController _ensoSpin;
  late final AnimationController _flip;
  late final AnimationController _success;

  bool _signUp = false;
  bool _busy = false;
  bool _waitingTelegram = false;
  String? _tgShortCode;
  String? _tgUrl;
  DateTime? _tgDeadline;
  bool _tgCancelled = false;
  Timer? _tgTicker;
  bool _showSuccess = false;
  String? _error;

  double _tiltX = 0; // دوران حول X (ميلان عمودي)
  double _tiltY = 0; // دوران حول Y (ميلان أفقي)

  @override
  void initState() {
    super.initState();
    _ensoSpin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40),
    );
    _flip = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _success = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MotionPrefs.enabled(context)) {
      if (!_ensoSpin.isAnimating) _ensoSpin.repeat();
    } else {
      _ensoSpin.stop();
    }
  }

  @override
  void dispose() {
    _tgTicker?.cancel();
    _ensoSpin.dispose();
    _flip.dispose();
    _success.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _complete(Session session) async {
    setState(() {
      _busy = false;
      _waitingTelegram = false;
      _tgShortCode = null;
      _showSuccess = true;
      _error = null;
    });
    await _success.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) widget.onSignedIn(session);
  }

  Future<void> _run(Future<Session> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await action();
      await _complete(session);
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _waitingTelegram = false;
          _error = e.message.contains('أُلغي') ? null : e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _waitingTelegram = false;
          _error = 'حدث خطأ غير متوقع، حاول مجددًا';
        });
      }
    }
  }

  void _submitEmail() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _run(
      () => _signUp
          ? _auth.signUpWithEmail(_name.text, _email.text, _password.text)
          : _auth.signInWithEmail(_email.text, _password.text),
    );
  }

  void _telegram() {
    _tgCancelled = false;
    _run(() async {
      final token = generateLoginToken();
      final url = await _auth.beginTelegramLogin(token);
      if (mounted) {
        setState(() {
          _waitingTelegram = true;
          _tgShortCode = shortLoginCode(token);
          _tgUrl = url;
          _tgDeadline = DateTime.now().add(const Duration(minutes: 5));
        });
        _tgTicker?.cancel();
        _tgTicker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _waitingTelegram) setState(() {});
        });
      }
      try {
        return await _auth.waitForTelegramLogin(
          token,
          isCancelled: () => _tgCancelled,
        );
      } finally {
        _tgTicker?.cancel();
      }
    });
  }

  void _cancelTelegram() {
    setState(() {
      _tgCancelled = true;
      _waitingTelegram = false;
      _tgShortCode = null;
      _busy = false;
    });
  }

  Future<void> _openBot() async {
    final url = _tgUrl;
    if (url == null) return;
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      setState(() => _error = 'تعذّر فتح تيليجرام، تأكد من تثبيته');
    }
  }

  String get _tgRemainingText {
    final deadline = _tgDeadline;
    if (deadline == null) return '5:00';
    var left = deadline.difference(DateTime.now());
    if (left.isNegative) left = Duration.zero;
    final m = left.inMinutes;
    final sec = (left.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$sec';
  }

  void _toggleMode() {
    setState(() => _signUp = !_signUp);
    _flip.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      // خلفية الدخول الجديدة v3.1 (نجوم/توهّج/حلقة ذهبية) تغلّف
      // المحتوى الحالي كما هو؛ التمرير يبقى للشاشة نفسها.
      body: PremiumLoginMotion(
        scrollable: false,
        child: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 18,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 36,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _header(dark),
                              const SizedBox(height: 18),
                              _waitingTelegram
                                  ? _telegramWaitingCard(dark)
                                  : _tiltCard(dark),
                              const SizedBox(height: 14),
                              const VerticalJapanese(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_showSuccess) _successOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _header(bool dark) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // أيقونات عائمة بأعماق مختلفة (parallax مع الميلان)
        _floatingIcon('assets/icons/crescent.png', -120, -34, 44, 26),
        _floatingIcon('assets/icons/tasbih.png', 118, -26, 48, 18),
        _floatingIcon('assets/icons/book.png', -128, 44, 40, 12),
        _floatingIcon('assets/icons/bell.png', 126, 52, 38, 30),
        Column(
          children: [
            SizedBox(
              width: 168,
              height: 168,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _ensoSpin,
                    builder: (context, _) => CustomPaint(
                      size: const Size(168, 168),
                      painter: EnsoPainter(
                        color: dark ? JColors.nightText : JColors.ai,
                        rotation: _ensoSpin.value * math.pi * 2,
                      ),
                    ),
                  ),
                  const BrandLogo(size: 100),
                  const Positioned(
                    bottom: 6,
                    left: 10,
                    child: HankoSeal(size: 44),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const GoldGradientText(
              AppBrand.name,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontWeight: FontWeight.w700,
                fontSize: 48,
                height: 1.15,
              ),
            ),
            Text(
              '${AppBrand.tagline} • بوت @$botUsername',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }

  Widget _floatingIcon(
    String asset,
    double dx,
    double dy,
    double size,
    double depth,
  ) {
    return Transform.translate(
      offset: Offset(dx + _tiltY * depth, dy - _tiltX * depth),
      child: GlassSurface(
        radius: Radii.pill,
        padding: const EdgeInsets.all(7),
        glow: false,
        child: FluentIcon(asset, size: size),
      ),
    );
  }

  Widget _tiltCard(bool dark) {
    return GestureDetector(
      onPanUpdate: (details) {
        setState(() {
          _tiltY = (_tiltY + details.delta.dx * 0.004).clamp(-0.32, 0.32);
          _tiltX = (_tiltX - details.delta.dy * 0.004).clamp(-0.24, 0.24);
        });
      },
      onPanEnd: (_) {
        // عودة ناعمة للاستواء
        final startX = _tiltX;
        final startY = _tiltY;
        final anim = AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 500),
        );
        anim.addListener(() {
          if (!mounted) return;
          final t = Curves.easeOutCubic.transform(anim.value);
          setState(() {
            _tiltX = startX * (1 - t);
            _tiltY = startY * (1 - t);
          });
        });
        anim.forward().whenComplete(anim.dispose);
      },
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.0012) // منظور حقيقي
          ..rotateX(_tiltX)
          ..rotateY(_tiltY),
        child: PremiumCard(
          radius: Radii.xl,
          padding: const EdgeInsets.all(22),
          child: AnimatedBuilder(
            animation: _flip,
            builder: (context, child) {
              final t = Curves.easeInOutCubic.transform(_flip.value);
              final angle = math.sin(t * math.pi) * math.pi / 2;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.0012)
                  ..rotateY(angle),
                child: Opacity(
                  opacity: 1 - math.sin(t * math.pi) * 0.35,
                  child: child,
                ),
              );
            },
            child: _form(dark),
          ),
        ),
      ),
    );
  }

  Widget _form(bool dark) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _signUp ? 'إنشاء حساب' : 'تسجيل الدخول',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _toggleMode,
                child: Text(_signUp ? 'لديّ حساب' : 'حساب جديد'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (_signUp) ...[
            TextFormField(
              controller: _name,
              validator: validateDisplayName,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'الاسم',
                prefixIcon: Padding(
                  padding: EdgeInsets.all(10),
                  child: FluentIcon('assets/icons/username.png', size: 24),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextFormField(
            controller: _email,
            validator: validateEmail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'الإيميل',
              prefixIcon: Padding(
                padding: EdgeInsets.all(10),
                child: FluentIcon('assets/icons/email.png', size: 24),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            validator: validatePassword,
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitEmail(),
            decoration: const InputDecoration(
              labelText: 'كلمة المرور',
              prefixIcon: Padding(
                padding: EdgeInsets.all(10),
                child: FluentIcon('assets/icons/password.png', size: 24),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.error
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.error
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Text(
                _error!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _busy ? null : _submitEmail,
            child: _busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : Text(_signUp ? 'إنشاء الحساب' : 'دخول بالإيميل'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text('أو', style: Theme.of(context).textTheme.bodySmall),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _busy ? null : _telegram,
            icon: const FluentIcon('assets/icons/chat.png', size: 26),
            label: const Text('الدخول بتيليجرام (@$botUsername)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _run(_auth.signInWithGoogle),
            icon: const FluentIcon('assets/icons/sparkles.png', size: 26),
            label: const Text('الدخول بغوغل'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _busy
                ? null
                : () => _run(() async => _auth.guestSession()),
            icon: const FluentIcon('assets/icons/heart.png', size: 24),
            label: const Text('المتابعة كضيف — كل الميزات تعمل محليًا'),
          ),
        ],
      ),
    );
  }

  /// شاشة انتظار تأكيد تيليجرام: إنسو دوّار، رمز تحقق قصير للمطابقة
  /// مع رسالة البوت، زر فتح البوت، حالة الانتظار، مهلة وإلغاء.
  Widget _telegramWaitingCard(bool dark) {
    return PremiumCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SizedBox(
              width: 132,
              height: 132,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AnimatedBuilder(
                    animation: _ensoSpin,
                    builder: (context, _) => CustomPaint(
                      size: const Size(132, 132),
                      painter: EnsoPainter(
                        color: dark ? JColors.nightText : JColors.ai,
                        rotation: _ensoSpin.value * math.pi * 2,
                      ),
                    ),
                  ),
                  const FluentIcon('assets/icons/chat.png', size: 58),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'تأكيد الدخول بتيليجرام',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'سيصلك في بوت @$botUsername طلب دخول فيه رمز التحقق نفسه. '
            'طابِق الرمز ثم اضغط «✅ تأكيد الدخول» في البوت.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: dark
                  ? JColors.ai.withValues(alpha: 0.35)
                  : JColors.ai.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: dark ? JColors.nightLine : JColors.paperLine,
              ),
            ),
            child: Column(
              children: [
                Text(
                  'رمز التحقق',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  _tgShortCode ?? '------',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 36,
                    letterSpacing: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _openBot,
            icon: const FluentIcon('assets/icons/chat.png', size: 26),
            label: const Text('افتح @$botUsername للتأكيد'),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  'بانتظار تأكيدك في تيليجرام… (تنتهي المهلة بعد $_tgRemainingText)',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _cancelTelegram,
            child: const Text('إلغاء طلب الدخول'),
          ),
        ],
      ),
    );
  }

  Widget _successOverlay() {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.35),
        child: Center(
          child: AnimatedBuilder(
            animation: _success,
            builder: (context, _) {
              final t = Curves.easeOutBack.transform(
                _success.value.clamp(0, 1),
              );
              return Transform.scale(
                scale: 0.6 + 0.4 * t,
                child: PremiumCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 34,
                    vertical: 26,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              size: const Size(96, 96),
                              painter: EnsoPainter(
                                color: JColors.ai,
                                progress: _success.value,
                              ),
                            ),
                            Opacity(
                              opacity: _success.value,
                              child: const FluentIcon(
                                'assets/icons/check.png',
                                size: 52,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'أهلًا بك',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
