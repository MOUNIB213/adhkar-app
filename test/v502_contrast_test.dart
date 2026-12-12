/// اختبارات «ذكر» v5.0.2: تباين الأرقام والنصوص WCAG AA
/// في الوضعين، بلاطات الصلوات الملونة، والنهاري افتراضياً.
library;

import 'dart:math' as math;

import 'package:adhkar_app/app_state.dart';
import 'package:adhkar_app/theme.dart';
import 'package:adhkar_app/ui/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('ألوان الأرقام والنصوص الأساسية AA على أسطحها في الوضعين', () {
    for (final pal in [AppPalette.light, AppPalette.dark]) {
      for (final surface in [pal.page, pal.card, pal.cardRaised]) {
        expect(contrast(pal.ink, surface), greaterThanOrEqualTo(4.5));
        expect(contrast(pal.soft, surface), greaterThanOrEqualTo(4.5));
        // accentInk: عدّاد رمضان ورقم الإمساك ونسبة الختمة.
        expect(contrast(pal.accentText, surface), greaterThanOrEqualTo(4.5));
      }
    }
    // tealInk في الوضعين.
    expect(
      contrast(PColors.deepBlue, AppPalette.light.card),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(const Color(0xFF8FD3C9), AppPalette.dark.card),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('نص البلاطات الملونة مقروء على كل تدرج (صلوات/اختصارات/شارات)', () {
    for (var i = 0; i < GameColors.cycle.length; i++) {
      final fg = GameColors.cycleForeground(i);
      for (final stop in GameColors.cycle[i].colors) {
        expect(
          contrast(fg, stop),
          greaterThanOrEqualTo(4.5),
          reason: 'cycle[$i] stop $stop',
        );
      }
    }
    for (final gradient in [
      GameColors.heroGradient,
      GameColors.emeraldGradient,
    ]) {
      for (final stop in gradient.colors) {
        expect(contrast(GameColors.cream, stop), greaterThanOrEqualTo(4.5));
      }
    }
  });

  test('النهاري افتراضياً واختيار المستخدم محفوظ', () async {
    SharedPreferences.setMockInitialValues({});
    var prefs = await SharedPreferences.getInstance();
    expect(AppController(prefs).themeMode, ThemeMode.light);

    SharedPreferences.setMockInitialValues({'adhkar:theme': 'dark'});
    prefs = await SharedPreferences.getInstance();
    expect(AppController(prefs).themeMode, ThemeMode.dark);

    SharedPreferences.setMockInitialValues({'adhkar:theme': 'system'});
    prefs = await SharedPreferences.getInstance();
    expect(AppController(prefs).themeMode, ThemeMode.system);
  });
}
