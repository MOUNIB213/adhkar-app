/// «ذكر» v4.0 — تصميم نظيف وهادئ بلا زخارف أو مشتتات:
/// زمردي داكن وذهبي دافئ وأسطح كريمية، أيقونات Fluent 3D،
/// عربي RTL كامل ومتجاوب مع كل أحجام الشاشات.
library;

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'auth.dart';
import 'notifications.dart';
import 'prayer.dart' show wilayas;
import 'screens/adhkar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/more_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/recitation_ui.dart';
import 'screens/settings_support.dart';
import 'sync.dart';
import 'theme.dart';
import 'ui/glass.dart';
import 'ui/welcome.dart';
import 'update_check.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await tryInitFirebase(); // بهدوء: false إن لم يُربط Firebase بعد
  final controller = AppController(prefs);
  // كتالوج البلديات (أصل محلي صغير) قبل أول إطار لمنتقي الموقع.
  await controller.loadCommuneCatalog();
  runApp(AdhkarApp(controller: controller));
}

class AdhkarApp extends StatefulWidget {
  const AdhkarApp({super.key, required this.controller});
  final AppController controller;

  @override
  State<AdhkarApp> createState() => _AdhkarAppState();
}

class _AdhkarAppState extends State<AdhkarApp> {
  bool _welcomeDone = false;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return MaterialApp(
            title: '${AppBrand.name} — ${AppBrand.subtitle}',
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: controller.themeMode,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Stack(
              children: [
                !controller.onboarded && !controller.hasExistingSettings
                    ? OnboardingScreen(controller: controller)
                    : controller.isLoggedIn
                    ? const MainShell()
                    : LoginScreen(
                        onSignedIn: (session) async {
                          await controller.setSession(session);
                          unawaited(
                            AccountSyncService.instance.onSignedIn(controller),
                          );
                        },
                      ),
                if (!_welcomeDone)
                  Positioned.fill(
                    child: WelcomeSplash(
                      onDone: () {
                        if (mounted) setState(() => _welcomeDone = true);
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// الهيكل الرئيسي: 5 تبويبات فقط — الرئيسية، الأذكار، المصحف،
/// المسبحة، المزيد. صفحات «المزيد» (المواقيت 5، القبلة 6، الدعم 7،
/// الإعدادات 8) مخفية في IndexedStack ويبقى مؤشر التنقّل على «المزيد».
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  String? _adhkarSectionKey;

  @override
  void initState() {
    super.initState();
    // توجيه نقر الإشعارات (كهف/أذكار/صلاة) إلى الشاشة المناسبة.
    PrayerNotificationService.onPayload = _handleNotificationPayload;
    // فحص تحديثات صامت بعد أول إطار — لا يعطّل الإقلاع أبدًا.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      maybeCheckForUpdateOnStart(context);
      final app = AppScope.of(context);
      configureRecitation(app);
      // تجديد جدولة تنبيهات 7 أيام وتحديث الودجت عند كل فتح، ثم
      // تحديث المواقيت من AlAdhan إن توفر إنترنت وإعادة الجدولة بها.
      unawaited(() async {
        await PrayerNotificationService.instance.applySettings(app);
        final updated = await app.refreshPrayerTimes();
        if (updated) {
          await PrayerNotificationService.instance.applySettings(app);
        }
      }());
      // مزامنة حساب مؤهل مسجّل مسبقًا + دفع مؤجّل عند التغييرات.
      unawaited(AccountSyncService.instance.onSignedIn(app));
      // حمولة إقلاع بارد من نقر إشعار.
      final pending = PrayerNotificationService.takePendingPayload();
      if (pending != null) _handleNotificationPayload(pending);
    });
  }

  @override
  void dispose() {
    if (PrayerNotificationService.onPayload == _handleNotificationPayload) {
      PrayerNotificationService.onPayload = null;
    }
    super.dispose();
  }

  void _handleNotificationPayload(String payload) {
    if (!mounted) return;
    switch (payload) {
      case kahfPayload:
        setState(() => _tab = 2);
        Navigator.of(context)
            .push(premiumRoute((_) => const SurahReaderScreen(surah: 18)));
      case adhkarMorningPayload:
        setState(() {
          _adhkarSectionKey = 'morning';
          _tab = 1;
        });
      case adhkarEveningPayload:
        setState(() {
          _adhkarSectionKey = 'evening';
          _tab = 1;
        });
      default:
        // تنبيه صلاة: الرئيسية.
        setState(() => _tab = 0);
    }
  }

  static const _destinations = [
    ('assets/icons/mosque.png', 'الرئيسية'),
    ('assets/icons/sunrise.png', 'الأذكار'),
    ('assets/icons/book.png', 'المصحف'),
    ('assets/icons/tasbih.png', 'المسبحة'),
    ('assets/icons/sparkles.png', 'المزيد'),
  ];

  void _open(int tab) => setState(() => _tab = tab);

  /// صفحة مخفية مع شريط رجوع إلى قائمة «المزيد».
  Widget _hiddenPage(Widget page) {
    return Column(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 2),
            child: GlassSurface(
              radius: Radii.pill,
              padding: EdgeInsets.zero,
              glow: false,
              onTap: () => _open(4),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.chevron_right, size: 20),
                    SizedBox(width: 4),
                    Text(
                      'المزيد',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(child: page),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTab: _open),
      AdhkarScreen(initialSectionKey: _adhkarSectionKey),
      const QuranScreen(),
      const TasbihScreen(),
      MoreScreen(onOpenPage: _open),
      _hiddenPage(const PrayerScreen()),
      _hiddenPage(QiblaScreen(active: _tab == 6)),
      _hiddenPage(const SupportScreen()),
      _hiddenPage(SettingsScreen(onSignedOut: () => _open(0))),
    ];
    final selected = _tab <= 4 ? _tab : 4;

    return Scaffold(
      body: PremiumBackground(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: [
              // إيقاف الحركات/المؤقتات البصرية في التبويبات الخفية.
              for (var i = 0; i < pages.length; i++)
                TickerMode(enabled: i == _tab, child: pages[i]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayerBar(
            onOpen: (surah, ayah) => Navigator.of(context).push(
              premiumRoute(
                (_) => SurahReaderScreen(surah: surah, gotoAyah: ayah),
              ),
            ),
          ),
          FloatingGlassNav(
            child: NavigationBar(
              // الصفحات المخفية (5..8) تُبقي التحديد على «المزيد» (4).
              selectedIndex: selected,
              onDestinationSelected: _open,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (var i = 0; i < _destinations.length; i++)
                  NavigationDestination(
                    icon: AnimatedScale(
                      scale: i == selected ? 1.06 : 1,
                      duration: MotionPrefs.duration(
                        context,
                        MotionTokens.fast,
                        Duration.zero,
                      ),
                      curve: Curves.easeOutCubic,
                      child: FluentIcon(_destinations[i].$1, size: 26),
                    ),
                    selectedIcon: AnimatedScale(
                      scale: 1.06,
                      duration: MotionPrefs.duration(
                        context,
                        MotionTokens.fast,
                        Duration.zero,
                      ),
                      curve: Curves.easeOutCubic,
                      child: FluentIcon(_destinations[i].$1, size: 28),
                    ),
                    label: _destinations[i].$2,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// ترحيب أول مرة فقط (لا يراه المستخدمون الحاليون): اختيار الولاية.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.controller});
  final AppController controller;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _wilaya = 16;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PremiumBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(
              Responsive.pagePadding(MediaQuery.sizeOf(context).width),
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height - 96,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandLogo(size: 112)),
                  const SizedBox(height: 20),
                  const Text(
                    AppBrand.name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontWeight: FontWeight.w700,
                      fontSize: 44,
                      height: 1.15,
                    ),
                  ),
                  Text(
                    '${AppBrand.tagline} • ${AppBrand.subtitle}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: context.palette.accentText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'رفيقك اليومي في الصلاة والذكر — مواقيت جزائرية دقيقة، '
                    'أذكار، مصحف بتلاوة، مسبحة وقبلة، دون إعلانات.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  PremiumCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<int>(
                          initialValue: _wilaya,
                          decoration: const InputDecoration(
                            labelText:
                                'ولايتك (69 ولاية — البلدية من الإعدادات)',
                          ),
                          items: [
                            for (final w in wilayas)
                              DropdownMenuItem(
                                value: w.code,
                                child: Text('${w.code} — ${w.name}'),
                              ),
                          ],
                          onChanged: (v) => setState(() => _wilaya = v ?? 16),
                        ),
                        const SizedBox(height: 16),
                        GlassPillButton(
                          label: 'ابدأ رحلتك',
                          icon: Icons.arrow_back_rounded,
                          onPressed: () async {
                            await widget.controller.setWilaya(_wilaya);
                            await widget.controller.setOnboarded();
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
