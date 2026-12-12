/// اختبارات إعادة التصميم الزجاجية v3.0: شاشة الترحيب،
/// التنقّل العائم الزجاجي، واحترام تقليل الحركة.
library;

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/ui/glass.dart';
import 'package:adhkar_app/ui/welcome.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppController> guestApp() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.setSession(
      const Session(type: SessionType.guest, displayName: 'ضيف'),
    );
    return app;
  }

  testWidgets('الترحيب يظهر عند البدء ويُتخطى بالنقر', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await guestApp();
    await tester.pumpWidget(AdhkarApp(controller: app));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(WelcomeSplash), findsOneWidget);
    expect(find.text('وقتك مع الله أجمل'), findsOneWidget);
    await tester.tap(find.byType(WelcomeSplash));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(WelcomeSplash), findsNothing);
    expect(find.byType(FloatingGlassNav), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الترحيب يختفي تلقائيًا دون نقر', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await guestApp();
    await tester.pumpWidget(AdhkarApp(controller: app));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(WelcomeSplash), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(WelcomeSplash), findsNothing);
  });

  testWidgets('بطاقة زجاجية رئيسية تستعمل blur والقائمة لا', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: const Scaffold(
          body: Column(
            children: [
              PremiumCard(child: Text('رئيسية')),
              WashiCard(child: Text('قائمة')),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
