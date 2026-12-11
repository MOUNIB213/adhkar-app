/// بوصلة حقيقية لشاشة القبلة (v1.3.0) عبر sensors_plus:
/// مغناطومتر + مقياس تسارع، وحساب اتجاه (heading) معوَّض عن الميل
/// بنفس رياضيات Android `SensorManager.getRotationMatrix` +
/// `getOrientation`.
///
/// - لا إذن تشغيل مطلوبًا لحسّاسَي المغناطومتر/التسارع في أندرويد.
/// - الرياضيات دوال نقية قابلة للاختبار؛ البثّ يغلّفها فقط.
/// - إن غاب الحسّاس أو أخطأ البثّ ترجع الشاشة لقرص الزاوية اليدوي
///   (سلوك v1.2.0) دون انهيار.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:sensors_plus/sensors_plus.dart';

/// متجه ثلاثي بسيط (إحداثيات الجهاز: x يمينًا، y نحو أعلى الهاتف،
/// z خارجًا من الشاشة).
typedef Vec3 = ({double x, double y, double z});

Vec3 _cross(Vec3 a, Vec3 b) => (
  x: a.y * b.z - a.z * b.y,
  y: a.z * b.x - a.x * b.z,
  z: a.x * b.y - a.y * b.x,
);

double _length(Vec3 v) => math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);

Vec3? _normalized(Vec3 v) {
  final len = _length(v);
  if (len < 1e-9) return null;
  return (x: v.x / len, y: v.y / len, z: v.z / len);
}

/// تطبيع زاوية إلى المجال 0..360.
double normalizeDegrees(double degrees) {
  final d = degrees % 360;
  return d < 0 ? d + 360 : d;
}

/// اتجاه أعلى الهاتف (heading) بالدرجات من الشمال باتجاه عقارب
/// الساعة، من قراءتَي التسارع [accel] (يشمل الجاذبية، m/s²) والمجال
/// المغناطيسي [mag] (µT)، مع تعويض ميل الجهاز.
///
/// الطريقة (Android): H = normalize(mag × accel) يشير شرقًا،
/// M = accel̂ × H يشير شمالًا في مستوى الجهاز، والاتجاه
/// atan2(H.y, M.y). يرجع null عند قراءات منحلّة (جهاز في سقوط حر،
/// أو مجال موازٍ للجاذبية تمامًا).
double? headingFromSensors({required Vec3 accel, required Vec3 mag}) {
  final a = _normalized(accel);
  if (a == null) return null;
  final h = _normalized(_cross(mag, a));
  if (h == null) return null;
  final m = _cross(a, h);
  return normalizeDegrees(math.atan2(h.y, m.y) * 180 / math.pi);
}

/// زاوية القبلة بالنسبة إلى اتجاه الجهاز الحالي: 0 يعني أن أعلى
/// الهاتف يشير إلى القبلة تمامًا، والموجب يعني أدر يمينًا.
double relativeQiblaAngle({
  required double qiblaBearing,
  required double heading,
}) => normalizeDegrees(qiblaBearing - heading);

/// هل يواجه الجهاز القبلة ضمن [tolerance] درجة؟
bool isFacingQibla({
  required double qiblaBearing,
  required double heading,
  double tolerance = 5,
}) {
  final rel = relativeQiblaAngle(qiblaBearing: qiblaBearing, heading: heading);
  return rel <= tolerance || rel >= 360 - tolerance;
}

/// تنعيم دائري للاتجاه (مرشّح تمرير منخفض يحترم التفاف 0/360):
/// يحرّك [previous] نحو [next] بنسبة [alpha] على أقصر قوس.
double smoothHeading(double previous, double next, {double alpha = 0.25}) {
  var delta = normalizeDegrees(next - previous);
  if (delta > 180) delta -= 360;
  return normalizeDegrees(previous + delta * alpha.clamp(0, 1));
}

/// بثّ اتجاهات البوصلة الحيّة (منعّمة). يرمي/يخطئ إن غاب الحسّاس،
/// وعلى المستدعي الرجوع للوضع اليدوي عند الخطأ.
Stream<double> compassHeadingStream({
  Stream<Vec3>? accelStream,
  Stream<Vec3>? magStream,
}) {
  final accel =
      accelStream ??
      accelerometerEventStream(samplingPeriod: const Duration(milliseconds: 60))
          .map((e) => (x: e.x, y: e.y, z: e.z));
  final mag =
      magStream ??
      magnetometerEventStream(samplingPeriod: const Duration(milliseconds: 60))
          .map((e) => (x: e.x, y: e.y, z: e.z));

  late StreamController<double> controller;
  StreamSubscription<Vec3>? accelSub;
  StreamSubscription<Vec3>? magSub;
  Vec3? lastAccel;
  double? smoothed;

  void emit(Vec3 magValue) {
    final a = lastAccel;
    if (a == null) return;
    final heading = headingFromSensors(accel: a, mag: magValue);
    if (heading == null) return;
    smoothed = smoothed == null ? heading : smoothHeading(smoothed!, heading);
    if (!controller.isClosed) controller.add(smoothed!);
  }

  controller = StreamController<double>(
    onListen: () {
      accelSub = accel.listen(
        (v) => lastAccel = v,
        onError: controller.addError,
      );
      magSub = mag.listen(emit, onError: controller.addError);
    },
    onCancel: () async {
      await accelSub?.cancel();
      await magSub?.cancel();
    },
  );
  return controller.stream;
}
