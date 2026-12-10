/// أذكار ومواقيت — تطبيق أندرويد لبوت الأذكار @adhkar_is_bot.
/// تصميم ياباني (واشي/إنسو/سيغايها/ساكورا/هانكو) وأيقونات Fluent 3D،
/// عربي RTL كامل، يعمل محليًا كضيف قبل ربط Firebase.
library;

import 'package:material_ui/material_ui.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:shared_preferences/shared_preferences.dart';

import 'app_state.dart';
import 'auth.dart';
import 'config.dart';
import 'screens/adhkar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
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

/// الهيكل الرئيسي: الرئيسية، الأذكار، المسبحة، المصحف، المواقيت،
/// الدعم، الإعدادات — بأيقونات Fluent 3D.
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
      if (mounted) maybeCheckForUpdateOnStart(context);
    });
  }

  static const _destinations = [
    ('assets/icons/mosque.png', 'الرئيسية'),
    ('assets/icons/sunrise.png', 'الأذكار'),
    ('assets/icons/tasbih.png', 'المسبحة'),
    ('assets/icons/book.png', 'المصحف'),
    ('assets/icons/clock.png', 'المواقيت'),
    ('assets/icons/support.png', 'الدعم'),
    ('assets/icons/gear.png', 'الإعدادات'),
  ];

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(onOpenTab: (tab) => setState(() => _tab = tab)),
      const AdhkarScreen(),
      const TasbihScreen(),
      const QuranScreen(),
      const PrayerScreen(),
      const SupportScreen(),
      SettingsScreen(onSignedOut: () => setState(() => _tab = 0)),
    ];

    return Scaffold(
      body: SeigaihaBackground(
        child: SafeArea(
          child: IndexedStack(index: _tab, children: pages),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          for (final (icon, label) in _destinations)
            NavigationDestination(
              icon: FluentIcon(icon, size: 30),
              selectedIcon: FluentIcon(icon, size: 34),
              label: label,
            ),
        ],
      ),
    );
  }
}
