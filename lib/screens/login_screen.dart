/// شاشة الدخول v4.0 النظيفة: سطح مسطّح هادئ، شعار واسم في
/// المنتصف، وبطاقة نموذج بسيطة. بلا زخارف أو أيقونات عائمة
/// أو ميلان أو قلب. تحترم تعطيل الحركة.
library;

import 'dart:async';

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

  @override
  void initState() {
    super.initState();
    _success = AnimationController(vsync: this, duration: MotionTokens.enter);
  }

  @override
  void dispose() {
    _tgTicker?.cancel();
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
    if (mounted && MotionPrefs.enabled(context)) {
      await _success.forward(from: 0);
      await Future<void>.delayed(const Duration(milliseconds: 350));
    } else {
      _success.value = 1;
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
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

  void _toggleMode() => setState(() => _signUp = !_signUp);

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: context.palette.page,
      body: PremiumLoginMotion(
        scrollable: false,
        child: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final minHeight = constraints.maxHeight > 36
                      ? constraints.maxHeight - 36
                      : 0.0;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 18,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minHeight),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _header(),
                              const SizedBox(height: 18),
                              _waitingTelegram
                                  ? _telegramWaitingCard(dark)
                                  : _formCard(dark),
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

  Widget _header() {
    return Column(
      children: [
        const BrandLogo(size: 96),
        const SizedBox(height: 12),
        Text(
          AppBrand.name,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.w700,
            fontSize: 44,
            height: 1.15,
            color: context.palette.accentText,
          ),
        ),
        Text(
          '${AppBrand.tagline} • بوت @$botUsername',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _formCard(bool dark) {
    return PremiumCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(22),
      child: _form(dark),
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
                style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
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
                      color: PColors.ivory,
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
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _busy ? null : _telegram,
            icon: const FluentIcon('assets/icons/chat.png', size: 26),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'الدخول بتيليجرام (@$botUsername)',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _busy ? null : () => _run(_auth.signInWithGoogle),
            icon: Image.asset(
              'assets/branding/google_g.png',
              width: 26,
              height: 26,
            ),
            label: const Text('الدخول بغوغل'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: _busy
                ? null
                : () => _run(() async => _auth.guestSession()),
            icon: const FluentIcon('assets/icons/heart.png', size: 24),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'المتابعة كضيف — كل الميزات تعمل محليًا',
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// شاشة انتظار تأكيد تيليجرام: رمز تحقق قصير للمطابقة مع رسالة
  /// البوت، زر فتح البوت، حالة الانتظار، مهلة وإلغاء.
  Widget _telegramWaitingCard(bool dark) {
    return PremiumCard(
      radius: Radii.xl,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: PColors.navy,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const FluentIcon('assets/icons/chat.png', size: 52),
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
                  ? PColors.navy.withValues(alpha: 0.45)
                  : PColors.ivory,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PColors.gold.withValues(alpha: 0.5)),
            ),
            child: Column(
              children: [
                Text(
                  'رمز التحقق',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _tgShortCode ?? '------',
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 36,
                      letterSpacing: 6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _openBot,
            icon: const FluentIcon('assets/icons/chat.png', size: 26),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'افتح @$botUsername للتأكيد',
                maxLines: 1,
                softWrap: false,
              ),
            ),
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
            style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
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
        color: PColors.navyDarkest.withValues(alpha: 0.45),
        child: Center(
          child: AnimatedBuilder(
            animation: _success,
            builder: (context, _) {
              final t = Curves.easeOutCubic.transform(
                _success.value.clamp(0, 1),
              );
              return Opacity(
                opacity: t,
                child: PremiumCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 34,
                    vertical: 26,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FluentIcon('assets/icons/check.png', size: 64),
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
