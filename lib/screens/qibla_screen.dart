/// شاشة القبلة: قرص بوصلة مرسوم (CustomPaint) بإبرة على زاوية
/// القبلة من الشمال لولاية المستخدم.
///
/// ملاحظة صادقة: لا توجد إضافة حسّاس بوصلة في التطبيق، فالقرص
/// يبيّن الزاوية من الشمال فقط، ويوجّه المستخدم هاتفه ببوصلة
/// الجهاز ثم يديره بمقدار الزاوية.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../features.dart';
import '../prayer.dart';
import '../theme.dart';

class QiblaScreen extends StatelessWidget {
  const QiblaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wilaya = app.wilaya;
    final bearing = qiblaBearing(wilaya.lat, wilaya.lng);
    final degrees = bearing.round() % 360;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/mosque.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اتجاه القبلة',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    'من ${wilaya.name} نحو الكعبة المشرفة',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const VerticalJapanese(),
          ],
        ),
        const SizedBox(height: 16),
        WashiCard(
          child: Row(
            children: [
              const FluentIcon('assets/icons/pin.png', size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: wilaya.code,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'الولاية (58 ولاية)',
                    border: InputBorder.none,
                    filled: false,
                  ),
                  items: [
                    for (final w in wilayas)
                      DropdownMenuItem(
                        value: w.code,
                        child: Text('${w.code} — ${w.name}'),
                      ),
                  ],
                  onChanged: (code) {
                    if (code != null) app.setWilaya(code);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: QiblaDialPainter(bearing: bearing, dark: dark),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            '$degrees° من الشمال — نحو ${cardinalName(bearing)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.w800,
              fontSize: 22,
              color: JColors.gold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 16),
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'كيف تستعملها؟',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                '1. افتح تطبيق البوصلة في هاتفك ووجّه أعلى الهاتف '
                'نحو الشمال تمامًا.\n'
                '2. ثم أدر نفسك باتجاه عقارب الساعة بمقدار '
                '$degrees° — هذا هو اتجاه القبلة من ${wilaya.name}.\n'
                'الإبرة الذهبية في القرص تشير إلى القبلة، '
                'والشمال في أعلى القرص.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'ملاحظة: هذا القرص يحسب زاوية القبلة من الشمال '
                'فقط ولا يقرأ بوصلة الهاتف تلقائيًا، لذا استعمل '
                'بوصلة الجهاز لتحديد الشمال أولًا.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// قرص بوصلة: حلقة بعلامات درجات، اتجاهات أساسية بالعربية،
/// وإبرة ذهبية/قرمزية على زاوية القبلة (الشمال في الأعلى،
/// والشرق يمينًا كما في الخرائط مهما كانت جهة الواجهة).
class QiblaDialPainter extends CustomPainter {
  QiblaDialPainter({required this.bearing, required this.dark});

  /// زاوية القبلة بالدرجات من الشمال باتجاه عقارب الساعة.
  final double bearing;
  final bool dark;

  Offset _point(Offset center, double radius, double bearingDeg) {
    final a = (bearingDeg - 90) * math.pi / 180;
    return center + Offset(math.cos(a) * radius, math.sin(a) * radius);
  }

  void _label(
    Canvas canvas,
    String text,
    Offset center,
    double fontSize,
    Color color, {
    FontWeight weight = FontWeight.w700,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Tajawal',
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;
    final ringColor = dark ? JColors.nightLine : JColors.paperLine;
    final inkColor = dark ? JColors.nightText : JColors.ai;
    final softColor = dark ? JColors.nightSoft : JColors.inkSoft;

    // خلفية القرص وحلقتاه.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = dark ? JColors.sumiCard : JColors.washiCard,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // علامات الدرجات كل 15° (أطول عند الاتجاهات الأساسية).
    for (var deg = 0; deg < 360; deg += 15) {
      final major = deg % 90 == 0;
      final outer = _point(center, radius - 4, deg.toDouble());
      final inner = _point(center, radius - (major ? 18 : 11), deg.toDouble());
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = major ? JColors.gold : softColor.withValues(alpha: 0.6)
          ..strokeWidth = major ? 2.4 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // أرقام كل 30° داخل الحلقة.
    for (var deg = 0; deg < 360; deg += 30) {
      if (deg % 90 == 0) continue;
      _label(
        canvas,
        '$deg',
        _point(center, radius * 0.82, deg.toDouble()),
        10,
        softColor,
        weight: FontWeight.w500,
      );
    }

    // الاتجاهات الأساسية: الشمال أعلى، الشرق يمينًا (كالخرائط).
    final labelRadius = radius * 0.6;
    _label(
      canvas,
      'شمال',
      _point(center, labelRadius, 0),
      15,
      JColors.shu,
      weight: FontWeight.w800,
    );
    _label(canvas, 'شرق', _point(center, labelRadius, 90), 14, inkColor);
    _label(canvas, 'جنوب', _point(center, labelRadius, 180), 14, inkColor);
    _label(canvas, 'غرب', _point(center, labelRadius, 270), 14, inkColor);

    // إبرة القبلة: ذيل قصير ورأس مثلث ذهبي نحو الكعبة.
    final tip = _point(center, radius * 0.88, bearing);
    final tail = _point(center, radius * 0.34, bearing + 180);
    canvas.drawLine(
      tail,
      tip,
      Paint()
        ..color = JColors.gold
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final a = (bearing - 90) * math.pi / 180;
    final perp = Offset(-math.sin(a), math.cos(a));
    final headBase = _point(center, radius * 0.88 - 22, bearing);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(headBase.dx + perp.dx * 10, headBase.dy + perp.dy * 10)
      ..lineTo(headBase.dx - perp.dx * 10, headBase.dy - perp.dy * 10)
      ..close();
    canvas.drawPath(head, Paint()..color = JColors.shu);

    // مركز القرص: مربع هانكو صغير.
    final seal = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 26, height: 26),
      const Radius.circular(5),
    );
    canvas.drawRRect(seal, Paint()..color = JColors.shu);
    _label(canvas, 'قبلة', center, 11, JColors.washi, weight: FontWeight.w800);
  }

  @override
  bool shouldRepaint(QiblaDialPainter old) =>
      old.bearing != bearing || old.dark != dark;
}
