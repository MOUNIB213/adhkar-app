/// اختبارات «ذكر» v4.0: تصميم نظيف بلا أبيض أو زخارف،
/// تجاوب كل العروض، وحركة قصيرة سلسة.
library;

import 'dart:io';

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/ui/glass.dart';
import 'package:adhkar_app/ui/welcome.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('لا أبيض نقي في كود الواجهة إطلاقاً', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (source.contains('Colors.white') ||
          source.contains('white70') ||
          source.toUpperCase().contains('FFFFFF')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty, reason: 'ملفات فيها أبيض نقي: $offenders');
  });

  test('لوحة زمردية وذهبية وكريمية بأسطح معتمة', () {
    expect(PColors.navy, const Color(0xFF00433D));
    expect(PColors.deepBlue, const Color(0xFF0D5C54));
    expect(PColors.gold, const Color(0xFFD2A444));
    expect(PColors.goldBright, const Color(0xFFF0BF5C));
    expect(PColors.ivory, const Color(0xFFFFEFD6));
    expect(AppPalette.light.page, const Color(0xFFF4F8F7));
    expect(AppPalette.dark.page, const Color(0xFF0A1514));
    expect(AppPalette.light.card.a, 1);
    expect(AppPalette.dark.card.a, 1);
    for (final brightness in Brightness.values) {
      final theme = buildTheme(brightness);
      expect(theme.scaffoldBackgroundColor, isNot(const Color(0xFFFFFFFF)));
      expect(theme.colorScheme.surface, isNot(const Color(0xFFFFFFFF)));
      expect(theme.colorScheme.onPrimary, isNot(const Color(0xFFFFFFFF)));
    }
  });

  test('حركة قصيرة سلسة ومتدرجة بسقف واضح', () {
    expect(MotionTokens.press, const Duration(milliseconds: 120));
    expect(MotionTokens.enter, const Duration(milliseconds: 300));
    expect(MotionTokens.page, const Duration(milliseconds: 360));
    expect(MotionTokens.staggerStep, const Duration(milliseconds: 50));
    expect(MotionTokens.enterCurve, Curves.easeOutQuart);
    expect(MotionTokens.pressCurve, Curves.easeOutCubic);
  });

  test('سقف عرض المحتوى يتجاوب مع الشاشات الواسعة', () {
    expect(Responsive.contentMaxWidth(320), double.infinity);
    expect(Responsive.contentMaxWidth(430), double.infinity);
    expect(Responsive.contentMaxWidth(800), 760);
    expect(Responsive.contentMaxWidth(1024), 880);
    expect(Responsive.pagePadding(320), 16);
    expect(Responsive.pagePadding(390), 20);
  });

  Future<AppController> guestApp() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.setSession(
      const Session(type: SessionType.guest, displayName: 'منيب'),
    );
    return app;
  }

  for (final width in [320.0, 360.0, 390.0, 430.0, 800.0, 1024.0]) {
    testWidgets('الرئيسية نظيفة ومتجاوبة بلا فيض عند عرض $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await guestApp();
      await tester.pumpWidget(AdhkarApp(controller: app));
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byType(WelcomeSplash).evaluate().isNotEmpty) {
        await tester.tap(find.byType(WelcomeSplash));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(FloatingGlassNav), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
      // ساعة الصلاة القادمة في وسط الشاشة تماماً.
      final times = find.textContaining(RegExp(r'^\d{2}:\d{2}$'));
      expect(times, findsWidgets);
      // أكبر نص ساعة هو ساعة الصلاة القادمة في البطاقة الرئيسية.
      var biggest = times.hitTestable().first;
      var biggestSize = 0.0;
      for (final element in times.hitTestable().evaluate()) {
        final widget = element.widget as Text;
        final size = widget.style?.fontSize ?? 0;
        if (size > biggestSize) {
          biggestSize = size;
          biggest = find.byWidget(widget);
        }
      }
      final center = tester.getCenter(biggest);
      expect((center.dx - width / 2).abs(), lessThan(2.0));
    });
  }

  testWidgets('أزرار نظيفة بأهداف لمس لا تقل عن 48', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        locale: const Locale('ar'),
        home: Scaffold(
          body: Column(
            children: [
              GlassPillButton(label: 'ابدأ التسبيح', onPressed: () {}),
              GlassIconButton(
                icon: Icons.settings,
                tooltip: 'الإعدادات',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
    final iconSize = tester.getSize(find.byType(GlassIconButton));
    expect(iconSize.width, greaterThanOrEqualTo(48));
    expect(iconSize.height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });
}
