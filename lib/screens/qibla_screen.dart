/// شاشة القبلة v2.0.0: قرص بوصلة دائري N/E/S/W بإبرة ذهبية
/// وكعبة مرسومة في المركز، وبوصلة حيّة بالمستشعرات تدير القرص
/// مع اتجاه الجهاز فتشير الإبرة للقبلة نسبةً لأعلى الهاتف.
///
/// إن غاب حسّاس المغناطومتر أو أخطأ يبقى القرص اليدوي: الزاوية
/// من الشمال وتوجيه صريح باستعمال بوصلة الجهاز.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../compass.dart';
import '../features.dart';
import '../notifications.dart';
import '../prayer.dart';
import '../theme.dart';
import 'v2_screens.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key, this.active = true});

  /// هل الشاشة ظاهرة الآن؟ الحسّاسات تعمل فقط أثناء الظهور
  /// (الشاشة داخل IndexedStack في الهيكل الرئيسي).
  final bool active;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<double>? _compassSub;
  double? _heading;
  bool _compassUnavailable = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _startCompass();
  }

  @override
  void didUpdateWidget(QiblaScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      _startCompass();
    } else if (!widget.active && oldWidget.active) {
      _stopCompass();
    }
  }

  void _startCompass() {
    if (_compassSub != null) return;
    _compassUnavailable = false;
    _compassSub = compassHeadingStream().listen(
      (heading) {
        if (mounted) setState(() => _heading = heading);
      },
      onError: (_) {
        // لا مغناطومتر/لا دعم: الوضع اليدوي يبقى معروضًا بصدق.
        if (mounted) {
          setState(() {
            _compassUnavailable = true;
            _heading = null;
          });
        }
      },
    );
  }

  void _stopCompass() {
    unawaited(_compassSub?.cancel());
    _compassSub = null;
  }

  @override
  void dispose() {
    _stopCompass();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wilaya = app.wilaya;
    final bearing = qiblaBearing(wilaya.lat, wilaya.lng);
    final degrees = bearing.round() % 360;
    final dark = v2IsDark(context);
    final heading = _heading;
    final facing =
        heading != null &&
        isFacingQibla(qiblaBearing: bearing, heading: heading);
    final relative = heading == null
        ? null
        : relativeQiblaAngle(qiblaBearing: bearing, heading: heading);

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.page, 8, Space.page, 28),
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: V2Colors.emerald.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.mosque_rounded,
                color: V2Colors.emerald,
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'اتجاه القبلة',
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 21,
                      color: dark ? V2Colors.nightText : V2Colors.ink,
                    ),
                  ),
                  Text(
                    'من ${wilaya.name} نحو الكعبة المشرفة',
                    style: v2Soft(context),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        V2Card(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: V2Colors.emerald,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: wilaya.code,
                  isExpanded: true,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                    color: dark ? V2Colors.nightText : V2Colors.ink,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'الولاية (58 ولاية)',
                    labelStyle: TextStyle(fontFamily: 'Tajawal'),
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
                  onChanged: (code) async {
                    if (code == null) return;
                    await app.setWilaya(code);
                    await PrayerNotificationService.instance.applySettings(app);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: NavyCard(
            padding: const EdgeInsets.all(Space.lg),
            radius: Radii.xl,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: QiblaDialPainter(
                          bearing: bearing,
                          dark: dark,
                          heading: heading,
                          facing: facing,
                        ),
                      ),
                    ),
                    // علامة ثابتة أعلى القرص: اتجاه أعلى الهاتف.
                    Align(
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 38,
                        color: facing ? V2Colors.warm : V2Colors.emeraldDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // بطاقة الزاوية الكحلية بإطار ذهبي.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            gradient: V2Colors.gradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: V2Colors.warm.withValues(alpha: 0.65)),
            boxShadow: [
              BoxShadow(
                color: V2Colors.emeraldDeep.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(
                '$degrees°',
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 42,
                  height: 1.05,
                  color: Colors.white,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'من الشمال — نحو ${cardinalName(bearing)}',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      heading == null
                          ? 'زاوية القبلة من ${wilaya.name}'
                          : facing
                          ? 'أنت تواجه القبلة الآن'
                          : 'اتجاهك الآن ${heading.round() % 360}° — '
                                'أدر ${relative! <= 180 ? 'يمينًا' : 'يسارًا'} '
                                '${(relative <= 180 ? relative : 360 - relative).round()}°',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              if (facing)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 34,
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_compassUnavailable)
          _alertCard(
            context,
            icon: Icons.explore_off_rounded,
            title: 'بوصلة الجهاز غير متاحة',
            body:
                'تعذّرت قراءة حسّاس البوصلة في هذا الجهاز، لذا يعرض '
                'القرص زاوية القبلة من الشمال فقط ($degrees°). '
                'حدّد الشمال ببوصلة خارجية ثم أدر باتجاه عقارب '
                'الساعة بمقدار الزاوية.',
          )
        else if (heading == null)
          _alertCard(
            context,
            icon: Icons.explore_rounded,
            title: 'جارٍ تشغيل البوصلة الحيّة…',
            body:
                'إن لم يدر القرص بعد لحظات فجهازك بلا حسّاس بوصلة، '
                'واستعمل الزاوية اليدوية أعلاه.',
          )
        else
          _alertCard(
            context,
            icon: Icons.screen_rotation_alt_rounded,
            title: 'معايرة البوصلة',
            body:
                'أمسك الهاتف مستويًا وأدر نفسك حتى تشير الإبرة '
                'الخضراء إلى العلامة أعلى القرص. إن بدت القراءة '
                'غير دقيقة حرّك الهاتف في الهواء على شكل رقم 8 '
                'عدة مرات، وابتعد عن المعادن والمغناطيس والأغطية '
                'المغناطيسية.',
          ),
        const SizedBox(height: 14),
        V2Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'كيف تستعملها؟',
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: dark ? V2Colors.nightText : V2Colors.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                heading != null
                    ? 'البوصلة الحيّة تعمل: القرص يدور مع هاتفك. '
                          'الحرف N هو الشمال، والإبرة الذهبية تشير '
                          'دائمًا إلى القبلة من ${wilaya.name} '
                          '($degrees° من الشمال).'
                    : '1. وجّه أعلى الهاتف نحو الشمال تمامًا '
                          '(الحرف N أعلى القرص).\n'
                          '2. ثم أدر نفسك باتجاه عقارب الساعة '
                          'بمقدار $degrees° — هذا اتجاه القبلة من '
                          '${wilaya.name}.\n'
                          'الإبرة الذهبية في القرص تشير إلى القبلة، '
                          'والشرق (E) يمينًا كما في الخرائط.',
                style: v2Body(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _alertCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: V2Colors.emerald.withValues(
          alpha: v2IsDark(context) ? 0.14 : 0.09,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: V2Colors.emerald.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: V2Colors.emeraldDeep, size: 26),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: v2IsDark(context)
                        ? V2Colors.nightText
                        : V2Colors.emeraldDeep,
                  ),
                ),
                const SizedBox(height: 3),
                Text(body, style: v2Body(context, size: 13.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// قرص بوصلة دائري: علامات درجات، حروف N/E/S/W (الشمال أعلى
/// والشرق يمينًا كالخرائط مهما كانت جهة الواجهة)، إبرة ذهبية
/// على زاوية القبلة، وكعبة مرسومة في المركز.
class QiblaDialPainter extends CustomPainter {
  QiblaDialPainter({
    required this.bearing,
    required this.dark,
    this.heading,
    this.facing = false,
  });

  /// زاوية القبلة بالدرجات من الشمال باتجاه عقارب الساعة.
  final double bearing;
  final bool dark;

  /// اتجاه الجهاز الحالي (بوصلة حيّة) أو null للوضع اليدوي.
  /// عند وجوده يدور القرص كله بمقدار ‎-heading فتبقى الإبرة مشيرة
  /// للقبلة نسبةً لأعلى الهاتف.
  final double? heading;

  /// هل يواجه الجهاز القبلة الآن؟ (توهّج أخضر حول القرص).
  final bool facing;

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
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    final ringColor = dark ? V2Colors.nightLine : V2Colors.line;
    final inkColor = dark ? V2Colors.nightText : V2Colors.ink;
    final softColor = dark ? V2Colors.nightSoft : V2Colors.inkSoft;

    // ظل وتوهّج عند مواجهة القبلة (لا يدوران مع القرص).
    canvas.drawCircle(
      center + const Offset(0, 6),
      radius,
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.35 : 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    if (facing) {
      canvas.drawCircle(
        center,
        radius + 3,
        Paint()
          ..color = V2Colors.warm.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    if (heading != null) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-heading! * math.pi / 180);
      canvas.translate(-center.dx, -center.dy);
    }

    // وجه القرص وحلقتاه.
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = dark ? V2Colors.darkCard : Colors.white,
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
      radius * 0.70,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    // علامات الدرجات كل 10° (أطول وأخضر عند الاتجاهات الأساسية).
    for (var deg = 0; deg < 360; deg += 10) {
      final major = deg % 90 == 0;
      final mid = deg % 30 == 0;
      final outer = _point(center, radius - 5, deg.toDouble());
      final inner = _point(
        center,
        radius -
            (major
                ? 20
                : mid
                ? 15
                : 10),
        deg.toDouble(),
      );
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = major ? V2Colors.emerald : softColor.withValues(alpha: 0.55)
          ..strokeWidth = major ? 2.6 : 1.2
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
        10.5,
        softColor,
        weight: FontWeight.w500,
      );
    }

    // الاتجاهات الأساسية: N أعلى، E يمينًا، S أسفل، W يسارًا.
    final labelRadius = radius * 0.575;
    _label(
      canvas,
      'N',
      _point(center, labelRadius, 0),
      21,
      V2Colors.emeraldDeep,
      weight: FontWeight.w800,
    );
    _label(canvas, 'E', _point(center, labelRadius, 90), 18, inkColor);
    _label(canvas, 'S', _point(center, labelRadius, 180), 18, inkColor);
    _label(canvas, 'W', _point(center, labelRadius, 270), 18, inkColor);

    // إبرة القبلة الخضراء: ذيل رمادي قصير ورأس مثلث نحو الكعبة.
    final tip = _point(center, radius * 0.90, bearing);
    final tail = _point(center, radius * 0.36, bearing + 180);
    canvas.drawLine(
      center,
      tail,
      Paint()
        ..color = softColor.withValues(alpha: 0.7)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..shader = const LinearGradient(
          colors: [V2Colors.emeraldDeep, V2Colors.emeraldBright],
        ).createShader(Rect.fromPoints(center, tip))
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
    final a = (bearing - 90) * math.pi / 180;
    final perp = Offset(-math.sin(a), math.cos(a));
    final headBase = _point(center, radius * 0.90 - 26, bearing);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(headBase.dx + perp.dx * 12, headBase.dy + perp.dy * 12)
      ..lineTo(headBase.dx - perp.dx * 12, headBase.dy - perp.dy * 12)
      ..close();
    canvas.drawPath(head, Paint()..color = V2Colors.emerald);

    // مركز القرص: الكعبة مرسومة (مكعب أسود بحزام فاتح).
    _drawKaaba(canvas, center, radius * 0.30);
    if (heading != null) canvas.restore();
  }

  /// كعبة أيزومترية بسيطة: وجه أمامي أسود، وجه جانبي أفتح،
  /// سطح علوي، وحزام فاتح حول الثلث العلوي.
  void _drawKaaba(Canvas canvas, Offset center, double w) {
    final h = w * 0.92;
    final left = center.dx - w / 2;
    final top = center.dy - h / 2;
    final depth = w * 0.30; // إزاحة الوجه الجانبي
    final rise = h * 0.20;

    final front = Rect.fromLTWH(left, top + rise, w * 0.72, h - rise);
    // الوجه الجانبي (يمين).
    final side = Path()
      ..moveTo(front.right, front.top)
      ..lineTo(front.right + depth, front.top - rise)
      ..lineTo(front.right + depth, front.bottom - rise)
      ..lineTo(front.right, front.bottom)
      ..close();
    canvas.drawPath(side, Paint()..color = PColors.kaabaSide);
    // السطح العلوي.
    final roof = Path()
      ..moveTo(front.left, front.top)
      ..lineTo(front.left + depth, front.top - rise)
      ..lineTo(front.right + depth, front.top - rise)
      ..lineTo(front.right, front.top)
      ..close();
    canvas.drawPath(roof, Paint()..color = PColors.kaabaRoof);
    // الوجه الأمامي.
    canvas.drawRect(front, Paint()..color = PColors.kaabaFront);
    // الحزام الفاتح حول الثلث العلوي (أمامي وجانبي).
    const band = PColors.goldSand;
    final bandTop = front.top + front.height * 0.16;
    final bandHeight = front.height * 0.15;
    canvas.drawRect(
      Rect.fromLTWH(front.left, bandTop, front.width, bandHeight),
      Paint()..color = band,
    );
    final sideBand = Path()
      ..moveTo(front.right, bandTop)
      ..lineTo(front.right + depth, bandTop - rise)
      ..lineTo(front.right + depth, bandTop - rise + bandHeight)
      ..lineTo(front.right, bandTop + bandHeight)
      ..close();
    canvas.drawPath(sideBand, Paint()..color = band.withValues(alpha: 0.75));
    // باب الكعبة.
    canvas.drawRect(
      Rect.fromLTWH(
        front.left + front.width * 0.58,
        front.bottom - front.height * 0.42,
        front.width * 0.24,
        front.height * 0.42,
      ),
      Paint()..color = band.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(QiblaDialPainter old) =>
      old.bearing != bearing ||
      old.dark != dark ||
      old.heading != heading ||
      old.facing != facing;
}
