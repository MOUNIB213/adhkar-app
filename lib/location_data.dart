/// بيانات الولايات والبلديات الجزائرية (v5.1.0).
///
/// المصدر: مستودع me-yasserzaouag/algeria-wilayas-communes على GitHub
/// (data/communes.json وdata/wilayas.json)، ترخيص MIT. ضُمّنت نسخة
/// مضغوطة الحقول في assets/data/communes.json: الاسم العربي + رمز
/// الولاية + الإحداثيات فقط (1541 بلدية في 69 ولاية؛ الأكواد 1–58 كما
/// كانت، و59–69 الولايات الجديدة بقانون 2026).
library;

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'prayer.dart';

/// بلدية جزائرية بإحداثياتها.
class Commune {
  const Commune({
    required this.name,
    required this.wilayaCode,
    required this.lat,
    required this.lng,
  });

  final String name;
  final int wilayaCode;
  final double lat;
  final double lng;

  Map<String, Object?> toJson() => {
    'n': name,
    'w': wilayaCode,
    'lat': lat,
    'lng': lng,
  };

  static Commune? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['n'];
    final wilaya = (raw['w'] as num?)?.toInt();
    final lat = (raw['lat'] as num?)?.toDouble();
    final lng = (raw['lng'] as num?)?.toDouble();
    if (name is! String || name.isEmpty) return null;
    if (wilaya == null || lat == null || lng == null) return null;
    if (wilaya < 1 || wilaya > 69) return null;
    if (!lat.isFinite || !lng.isFinite) return null;
    return Commune(name: name, wilayaCode: wilaya, lat: lat, lng: lng);
  }

  @override
  bool operator ==(Object other) =>
      other is Commune &&
      other.name == name &&
      other.wilayaCode == wilayaCode &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(name, wilayaCode, lat, lng);

  @override
  String toString() => 'Commune($name, $wilayaCode, $lat, $lng)';
}

const String communesAssetPath = 'assets/data/communes.json';

/// فكّ أصل البلديات المضغوط (قابل للاختبار دون أصول Flutter).
List<Commune> parseCommunesAsset(String raw) {
  final decoded = jsonDecode(raw);
  final list = decoded is Map ? decoded['communes'] : decoded;
  if (list is! List) return const [];
  final communes = <Commune>[];
  for (final entry in list) {
    final commune = Commune.fromJson(entry);
    if (commune != null) communes.add(commune);
  }
  return communes;
}

/// تحميل البلديات من الأصل المضمّن؛ [loader] للحقن في الاختبارات.
Future<List<Commune>> loadCommunes({
  Future<String> Function(String path)? loader,
}) async {
  final raw = await (loader ?? rootBundle.loadString)(communesAssetPath);
  return parseCommunesAsset(raw);
}

/// تطبيع عربي للبحث: إزالة التشكيل والتطويل وتوحيد الألف/الياء/التاء.
String normalizeArabicSearch(String input) {
  var s = input.trim().toLowerCase();
  s = s.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  s = s
      .replaceAll(RegExp('[إأآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll('ؤ', 'و')
      .replaceAll('ئ', 'ي');
  return s.replaceAll(RegExp(r'\s+'), ' ');
}

/// بحث الولايات بالاسم (أو الرمز) مع تطبيع عربي.
List<Wilaya> searchWilayas(String query) {
  final q = normalizeArabicSearch(query);
  if (q.isEmpty) return wilayas;
  return [
    for (final w in wilayas)
      if (normalizeArabicSearch(w.name).contains(q) || '${w.code}' == q) w,
  ];
}

/// بلديات ولاية واحدة، مصفّاة ببحث الاسم إن وُجد.
List<Commune> communesOfWilaya(
  List<Commune> all,
  int wilayaCode, {
  String query = '',
}) {
  final q = normalizeArabicSearch(query);
  return [
    for (final c in all)
      if (c.wilayaCode == wilayaCode &&
          (q.isEmpty || normalizeArabicSearch(c.name).contains(q)))
        c,
  ];
}
