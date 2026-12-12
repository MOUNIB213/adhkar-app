/// اختبارات دمج حزمة الواجهات v3.1.0: مدخل المصحف الجديد،
/// اختيار السورة والموضع، ربط القارئ، تقليب الصفحات حول
/// محتوى حقيقي، وخلفية الدخول — دون قص نصوص على عروض مختلفة.
library;

import 'dart:convert';

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/quran_data.dart';
import 'package:adhkar_app/recitation.dart';
import 'package:adhkar_app/screens/login_screen.dart';
import 'package:adhkar_app/screens/quran_screen.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/ui/premium_login_motion.dart';
import 'package:adhkar_app/ui/premium_mushaf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<AppController> guestApp([Map<String, Object> extra = const {}]) async {
    SharedPreferences.setMockInitialValues(extra);
    final prefs = await SharedPreferences.getInstance();
    final app = AppController(prefs);
    await app.setSession(
      const Session(type: SessionType.guest, displayName: 'منيب'),
    );
    return app;
  }

  Widget wrap(AppController app, Widget child, {bool dark = true}) {
    return AppScope(
      controller: app,
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: const Locale('ar'),
        home: Scaffold(body: child),
      ),
    );
  }

  for (final width in [320.0, 360.0, 390.0, 800.0]) {
    testWidgets('مدخل المصحف بلا قص أو فيض عند عرض $width', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await guestApp();
      await tester.pumpWidget(wrap(app, const QuranScreen()));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(find.byType(PremiumMushafLanding), findsOneWidget);
      expect(find.text('المصحف الشريف'), findsOneWidget);
      expect(find.text('اضغط لفتح المصحف'), findsOneWidget);
      expect(find.text('اختيار السورة'), findsOneWidget);
      expect(find.text('القارئ الحالي'), findsOneWidget);
      // اسم القارئ الحقيقي الحالي ظاهر كاملاً دون قص.
      final reciterText = find.text(app.reciter.nameAr);
      expect(reciterText, findsOneWidget);
      final w = tester.widget<Text>(reciterText);
      expect(w.overflow, isNot(TextOverflow.ellipsis));
      // قائمة السور التقليدية ليست المدخل بعد الآن.
      expect(find.text('سورة البقرة'), findsNothing);
    });
  }

  testWidgets('الضغط على المصحف يفتح اختيار السورة والموضع', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await guestApp();
    await app.saveBookmark(const QuranBookmark(surah: 18, ayah: 10));
    await tester.pumpWidget(wrap(app, const QuranScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('اضغط لفتح المصحف'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('اختر السورة'), findsOneWidget);
    expect(find.text('مواضع القراءة'), findsOneWidget);
    expect(find.text('أكمل من حيث توقفت'), findsWidgets);
    expect(find.textContaining('سورة الكهف'), findsWidgets);
    expect(tester.takeException(), isNull);

    // بحث برقم السورة ثم اختيارها يفتح القارئ الحقيقي.
    await tester.enterText(find.byType(TextField).last, '112');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('الإخلاص'), findsOneWidget);
    await tester.tap(find.text('الإخلاص'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    expect(find.textContaining('سورة الإخلاص'), findsWidgets);
  });

  testWidgets('اختيار القارئ من المدخل يفتح المنتقي الحالي ويتحدث الاسم', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await guestApp();
    await tester.pumpWidget(wrap(app, const QuranScreen()));
    await tester.pump(const Duration(milliseconds: 300));
    final before = app.reciter;

    await tester.tap(find.text('القارئ الحالي'));
    await tester.pump(const Duration(milliseconds: 600));
    // منتقي القارئ الحالي نفسه (16 قارئاً) لا نظام صوت جديد.
    expect(find.textContaining('قارئًا بمصادر متحقق منها'), findsOneWidget);
    final other = reciters.firstWhere((r) => r != before);
    final tile = find.text(other.nameAr).first;
    await tester.ensureVisible(tile);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(tile);
    await tester.pump(const Duration(milliseconds: 600));
    expect(app.reciter, other);
    // إغلاق الورقة بالسحب لأسفل/الرجوع.
    await tester.tapAt(const Offset(195, 60));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(other.nameAr), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('وضع الصفحات يقلّب آيات حقيقية ويحفظ الموضع', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // آيات الإخلاص الأربع من كاش التطبيق (نص حقيقي مخزّن، لا تجريبي
    // مولّد في الواجهة): نزرع كاشاً بنفس مفتاح التطبيق.
    final ayahs = ['نص مخزّن أ', 'نص مخزّن ب', 'نص مخزّن ج', 'نص مخزّن د'];
    final app = await guestApp({'adhkar:quran:surah:112': jsonEncode(ayahs)});
    await tester.pumpWidget(wrap(app, const SurahReaderScreen(surah: 112)));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('نص مخزّن أ'), findsOneWidget);

    await tester.tap(find.byTooltip('وضع الصفحات (تقليب)'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MushafFlipBook), findsOneWidget);
    expect(find.textContaining('/'), findsWidgets);
    expect(tester.takeException(), isNull);

    // العودة لوضع القائمة تبقي كل الميزات.
    await tester.tap(find.byTooltip('وضع القائمة'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MushafFlipBook), findsNothing);
    expect(find.text('نص مخزّن د'), findsOneWidget);
  });

  testWidgets('خلفية الدخول الجديدة حول الحقول والأزرار كلها', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await guestApp();
    await tester.pumpWidget(
      AppScope(
        controller: app,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: ThemeMode.dark,
          locale: const Locale('ar'),
          home: LoginScreen(onSignedIn: (_) {}),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PremiumLoginMotion), findsOneWidget);
    expect(find.text('تسجيل الدخول'), findsOneWidget);
    expect(find.textContaining('الدخول بتيليجرام'), findsOneWidget);
    expect(find.text('الدخول بغوغل'), findsOneWidget);
    expect(find.textContaining('المتابعة كضيف'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('بيانات منتقي السور من quran_data كاملة', () {
    expect(surahs.length, 114);
    expect(surahs.first.name, 'الفاتحة');
    expect(surahs.last.name, 'الناس');
  });
}
