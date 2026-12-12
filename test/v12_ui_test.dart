import 'package:adhkar_app/adhkar_data.dart';
import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/features.dart';
import 'package:adhkar_app/main.dart';
import 'package:adhkar_app/prayer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('اتجاه القبلة', () {
    test('الجزائر العاصمة ≈ 105.4° وخنشلة ≈ 107.3°', () {
      final algiers = wilayaByCode(16);
      final khenchela = wilayaByCode(40);
      expect(khenchela.name, 'خنشلة');
      final algiersBearing = qiblaBearing(algiers.lat, algiers.lng);
      final khenchelaBearing = qiblaBearing(khenchela.lat, khenchela.lng);
      expect(algiersBearing, closeTo(105.4, 0.5));
      expect(algiersBearing, inInclusiveRange(100, 110));
      expect(khenchelaBearing, closeTo(107.3, 0.5));
      // كل الولايات: زاوية مُطبَّعة 0..360 ونحو الشرق تقريبًا.
      for (final w in wilayas) {
        final b = qiblaBearing(w.lat, w.lng);
        expect(b, inInclusiveRange(0, 360), reason: w.name);
        expect(b, inInclusiveRange(80, 115), reason: w.name);
      }
    });

    test('أسماء الاتجاهات الأساسية', () {
      expect(cardinalName(0), 'الشمال');
      expect(cardinalName(45), 'الشمال الشرقي');
      expect(cardinalName(90), 'الشرق');
      expect(cardinalName(105.4), 'الشرق');
      expect(cardinalName(135), 'الجنوب الشرقي');
      expect(cardinalName(180), 'الجنوب');
      expect(cardinalName(225), 'الجنوب الغربي');
      expect(cardinalName(270), 'الغرب');
      expect(cardinalName(315), 'الشمال الغربي');
      expect(cardinalName(359), 'الشمال');
      expect(cardinalName(-90), 'الغرب');
    });
  });

  group('ذكر اليوم', () {
    test('تناوب حتمي بحسب يوم السنة', () {
      final date = DateTime(2026, 12, 10);
      expect(dailyDhikrFor(date), same(dailyDhikrFor(date)));
      expect(
        dailyDhikrFor(date.add(const Duration(days: 1))),
        isNot(same(dailyDhikrFor(date))),
      );
      expect(dayOfYear(DateTime(2026, 1, 1)), 1);
      expect(dayOfYear(DateTime(2026, 12, 31)), 365);
      for (final dhikr in dailyAdhkar) {
        expect(dhikr.text, isNotEmpty);
        expect(dhikr.source, isNotEmpty);
      }
    });
  });

  group('سلسلة الأيام', () {
    final today = DateTime(2026, 12, 10);
    DateTime daysAgo(int n) => today.subtract(Duration(days: n));

    test('أيام متتالية تنتهي اليوم', () {
      expect(computeStreak({daysAgo(0), daysAgo(1), daysAgo(2)}, today), 3);
      expect(computeStreak({daysAgo(0)}, today), 1);
    });

    test('فجوة تقطع السلسلة', () {
      expect(computeStreak({daysAgo(0), daysAgo(2), daysAgo(3)}, today), 1);
      expect(computeStreak({daysAgo(2), daysAgo(3)}, today), 0);
      expect(computeStreak(<DateTime>{}, today), 0);
    });

    test('اليوم لم يكتمل بعد لكن أمس مكتمل: السلسلة باقية', () {
      expect(computeStreak({daysAgo(1), daysAgo(2), daysAgo(3)}, today), 3);
    });

    test('نقاط آخر 7 أيام من الأقدم إلى اليوم', () {
      expect(weekDots({daysAgo(0), daysAgo(6)}, today), [
        true,
        false,
        false,
        false,
        false,
        false,
        true,
      ]);
      expect(weekDots(<DateTime>{}, today), List.filled(7, false));
    });

    test('مفاتيح الأيام yyyy-mm-dd ذهابًا وإيابًا', () {
      expect(streakDayKey(DateTime(2026, 1, 5)), '2026-01-05');
      expect(parseStreakDayKey('2026-01-05'), DateTime(2026, 1, 5));
      expect(parseStreakDayKey('تالف'), isNull);
    });

    test('إكمال الصباح والمساء يسجّل اليوم في السلسلة', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      expect(app.streakCount, 0);
      expect(app.todayComplete, isFalse);

      final morning = adhkarSectionByKey('morning');
      final evening = adhkarSectionByKey('evening');
      await app.saveRemaining(morning, List.filled(morning.items.length, 0));
      // الصباح وحده لا يكفي.
      expect(app.streakCount, 0);
      expect(app.sectionProgress(morning), 1);

      await app.saveRemaining(evening, List.filled(evening.items.length, 0));
      expect(app.todayComplete, isTrue);
      expect(app.streakCount, 1);
      expect(app.last7Days.last, isTrue);
      expect(prefs.getStringList('adhkar:streak:days'), [
        streakDayKey(DateTime.now()),
      ]);
      // تقدّم يوم آخر مستقل.
      expect(
        app.sectionProgressForDay(
          morning,
          DateTime.now().add(const Duration(days: 1)),
        ),
        0,
      );
    });
  });

  group('التنقّل v1.2.0', () {
    Future<AppController> controllerWithGuest() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final app = AppController(prefs);
      await app.setSession(
        const Session(type: SessionType.guest, displayName: 'ضيف'),
      );
      return app;
    }

    testWidgets('5 تبويبات فقط، والمزيد يعرض صفحاته الأربع (320×640)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await controllerWithGuest();
      await tester.pumpWidget(AdhkarApp(controller: app));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      final navBar = find.byType(NavigationBar);
      expect(navBar, findsOneWidget);
      final bar = tester.widget<NavigationBar>(navBar);
      expect(bar.destinations.length, 5);
      expect(bar.labelBehavior, NavigationDestinationLabelBehavior.alwaysShow);
      for (final label in [
        'الرئيسية',
        'الأذكار',
        'المصحف',
        'المسبحة',
        'المزيد',
      ]) {
        expect(
          find.descendant(of: navBar, matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      // ذكر اليوم وسلسلة الأيام في الرئيسية (بالتمرير عند الحاجة؛
      // v5 أضاف بطاقة اللاعب والتحديات والمسار قبل ذكر اليوم).
      await tester.scrollUntilVisible(
        find.text('ذكر اليوم'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ذكر اليوم'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('سلسلة الأيام'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('سلسلة الأيام'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // المزيد: البطاقات الأربع.
      await tester.tap(
        find.descendant(of: navBar, matching: find.text('المزيد')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      for (final label in ['المواقيت', 'القبلة', 'الدعم', 'الإعدادات']) {
        for (var i = 0; i < 6 && find.text(label).evaluate().isEmpty; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(find.text(label), findsWidgets, reason: label);
      }
      await tester.drag(find.byType(ListView).last, const Offset(0, 2400));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);

      // القبلة: قرص + زاوية الولاية الافتراضية (الجزائر العاصمة 105°).
      await tester.tap(find.text('القبلة'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('اتجاه القبلة'), findsOneWidget);
      for (
        var i = 0;
        i < 6 && find.textContaining('105°').evaluate().isEmpty;
        i++
      ) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.textContaining('105°'), findsWidgets);
      expect(tester.takeException(), isNull);

      // الرجوع لقائمة المزيد ثم الإعدادات.
      await tester.tap(find.text('المزيد').first);
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 6 && find.text('الإعدادات').evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -400));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.ensureVisible(find.text('الإعدادات').last);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('الإعدادات').last);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('تسجيل الخروج'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // إلغاء مؤقّت الرئيسية قبل نهاية الاختبار.
      await tester.pumpWidget(const SizedBox());
    });
  });
}
