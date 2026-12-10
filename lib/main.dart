/// أذكار ومواقيت — تطبيق أندرويد لبوت الأذكار @adhkar_is_bot.
/// تصميم ياباني (واشي/إنسو/سيغايها/ساكورا/هانكو) وأيقونات Fluent 3D،
/// عربي RTL كامل، يعمل محليًا كضيف قبل ربط Firebase.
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
import 'config.dart';
import 'notifications.dart';
import 'screens/adhkar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/more_screen.dart';
import 'screens/qibla_screen.dart';
import 'screens/quran_screen.dart';
import 'screens/settings_support.dart';
import 'theme.dart';
import 'update_check.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  await tryInitFirebase(); // بهدوء: false إن لم يُربط Firebase بعد
  runApp(AdhkarApp(controller: AppController(prefs)));
}

class AdhkarApp extends StatelessWidget {
  const AdhkarApp({super.key, required this.controller});
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return MaterialApp(
            title: appDisplayName,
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
            home: controller.isLoggedIn
                ? const MainShell()
                : LoginScreen(
                    onSignedIn: (session) => controller.setSession(session),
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

  @override
  void initState() {
    super.initState();
    // فحص تحديثات صامت بعد أول إطار — لا يعطّل الإقلاع أبدًا.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      maybeCheckForUpdateOnStart(context);
      // تجديد جدولة تنبيهات 7 أيام وتحديث الودجت عند كل فتح.
      unawaited(
        PrayerNotificationService.instance.applySettings(AppScope.of(context)),
      );
    });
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
          child: TextButton.icon(
            onPressed: () => _open(4),
            icon: const Icon(Icons.chevron_right, size: 22),
            label: const Text('المزيد'),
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
      const AdhkarScreen(),
      const QuranScreen(),
      const TasbihScreen(),
      MoreScreen(onOpenPage: _open),
      _hiddenPage(const PrayerScreen()),
      _hiddenPage(const QiblaScreen()),
      _hiddenPage(const SupportScreen()),
      _hiddenPage(SettingsScreen(onSignedOut: () => _open(0))),
    ];

    return Scaffold(
      body: SeigaihaBackground(
        child: SafeArea(
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        // الصفحات المخفية (5..8) تُبقي التحديد على «المزيد» (4).
        selectedIndex: _tab <= 4 ? _tab : 4,
        onDestinationSelected: _open,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          for (final (icon, label) in _destinations)
            NavigationDestination(
              icon: FluentIcon(icon, size: 26),
              selectedIcon: FluentIcon(icon, size: 30),
              label: label,
            ),
        ],
      ),
    );
  }
}
