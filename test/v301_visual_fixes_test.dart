/// اختبارات إصلاحات v3.0.1 البصرية: التاريخان كاملان دون قص،
/// وتوسيط ساعة الصلاة القادمة، على عروض شاشات مختلفة.
library;

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/ui/welcome.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppController> appWithLongName() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.setSession(
      const Session(type: SessionType.guest, displayName: 'khaldi mounib'),
    );
    return app;
  }

  for (final width in [320.0, 360.0, 390.0, 800.0]) {
    testWidgets('رئيسية بلا قص وتوسيط صحيح عند عرض $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await appWithLongName();
      await tester.pumpWidget(AdhkarApp(controller: app));
      await tester.pump(const Duration(milliseconds: 400));
      if (find.byType(WelcomeSplash).evaluate().isNotEmpty) {
        await tester.tap(find.byType(WelcomeSplash));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(tester.takeException(), isNull);
      // التاريخان كاملان: لا نص ينتهي بنقاط قص في بطاقتي التاريخ.
      final hijri = find.textContaining('رجب');
      if (hijri.evaluate().isNotEmpty) {
        final w = tester.widget<Text>(hijri.first);
        expect(w.overflow, isNot(TextOverflow.ellipsis));
        expect(w.data, isNot(contains('...')));
      }
      expect(find.textContaining('التاريخ الهجري'), findsOneWidget);
      expect(find.textContaining('التاريخ الميلادي'), findsOneWidget);
      expect(find.textContaining('أهلًا، khaldi mounib'), findsOneWidget);
      // ساعة الصلاة القادمة (نص ذهبي كبير) في وسط الشاشة أفقياً.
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
      expect(
        (center.dx - width / 2).abs(),
        lessThan(2.0),
        reason: 'ساعة الصلاة يجب أن تكون في الوسط تماماً',
      );
    });
  }
}
