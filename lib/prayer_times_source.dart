/// تحديث مواقيت الصلاة عند الاتصال بالإنترنت (v5.1.0).
///
/// المصدر: AlAdhan API بطريقة الجزائر (method=19)، مجاني بلا مفتاح:
/// https://api.aladhan.com/v1/calendar/{year}/{month}?latitude=..&longitude=..&method=19
/// مواقيته الخام بلا احتياط المساجد، لذا يُضاف احتياط طريقة الجزائر
/// نفسه (فجر/ظهر/عصر +2، مغرب +4، عشاء +1) فوقها لتطابق تقاويم
/// المساجد، وتعديلات المستخدم اليدوية تعمل فوق الكل.
///
/// لماذا لا MAWAQIT؟ واجهته تتطلب توكن وتصريحاً وتمنع الاستخدام خارج
/// تطبيقاته الرسمية. ووزارة الشؤون الدينية لا توفر API عاماً. لذا
/// AlAdhan هو البديل الموثوق المجاني بلا مفتاح ولا تتبع.
///
/// بلا إنترنت: الكاش الصالح ثم الحساب الفلكي المحلي المعاير —
/// الأذان لا يتوقف أبداً، وفشل الجلب صامت لا يكسر شيئاً.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'prayer.dart';

/// دالة جلب قابلة للحقن في الاختبارات (ترجع جسم الرد نصاً).
typedef PrayerTimesFetcher = Future<String> Function(Uri uri);

Future<String> _defaultFetcher(Uri uri) async {
  final response = await http
      .get(uri, headers: const {'Accept': 'application/json'})
      .timeout(const Duration(seconds: 15));
  if (response.statusCode != 200) {
    throw StateError('AlAdhan HTTP ${response.statusCode}');
  }
  return response.body;
}

const String prayerTimesCacheKey = 'adhkar:v510:prayerTimesCache';
const String prayerTimesSourceName = 'AlAdhan (طريقة الجزائر)';

String _dayKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

double _round4(double v) => (v * 10000).round() / 10000;

/// كاش مواقيت شهرية مجلوبة: أيام بدقائق من منتصف الليل (مع الاحتياط،
/// قبل التعديلات اليدوية)، مع المصدر ووقت التحديث وتاريخ الصلاحية.
class PrayerTimesCache {
  const PrayerTimesCache({
    required this.lat,
    required this.lng,
    required this.asrFactor,
    required this.fetchedAt,
    required this.expiresAt,
    required this.days,
    this.source = prayerTimesSourceName,
  });

  final double lat;
  final double lng;
  final int asrFactor;
  final DateTime fetchedAt;

  /// نهاية آخر يوم مغطى (الكاش صالح قبل هذا الوقت).
  final DateTime expiresAt;
  final String source;

  /// 'yyyy-mm-dd' ← {fajr: دقائق, sunrise: .., ...}
  final Map<String, Map<String, int>> days;

  bool matches(double lat, double lng, int asrFactor) =>
      _round4(this.lat) == _round4(lat) &&
      _round4(this.lng) == _round4(lng) &&
      this.asrFactor == asrFactor;

  bool isValidAt(DateTime now) => now.isBefore(expiresAt);

  /// مواقيت يوم من الكاش إن وُجدت وكانت صالحة ومطابقة للموقع.
  Map<String, int>? dayTimes(
    DateTime date, {
    required double lat,
    required double lng,
    required int asrFactor,
    required DateTime now,
  }) {
    if (!matches(lat, lng, asrFactor) || !isValidAt(now)) return null;
    final day = days[_dayKey(date)];
    if (day == null || day.length < prayers.length) return null;
    return day;
  }

  /// هل يغطي الكاش شهراً كاملاً (أوله وآخره موجودان)؟
  bool coversMonth(int year, int month) {
    final last = DateTime(year, month + 1, 0);
    return days.containsKey(_dayKey(DateTime(year, month, 1))) &&
        days.containsKey(_dayKey(last));
  }

  Map<String, Object?> toJson() => {
    'lat': lat,
    'lng': lng,
    'asr': asrFactor,
    'fetchedAt': fetchedAt.millisecondsSinceEpoch,
    'expiresAt': expiresAt.millisecondsSinceEpoch,
    'source': source,
    'days': days,
  };

  static PrayerTimesCache? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final lat = (raw['lat'] as num?)?.toDouble();
    final lng = (raw['lng'] as num?)?.toDouble();
    final fetchedAt = (raw['fetchedAt'] as num?)?.toInt();
    final expiresAt = (raw['expiresAt'] as num?)?.toInt();
    final rawDays = raw['days'];
    if (lat == null || lng == null || fetchedAt == null || expiresAt == null) {
      return null;
    }
    if (rawDays is! Map) return null;
    final days = <String, Map<String, int>>{};
    for (final entry in rawDays.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      days['${entry.key}'] = {
        for (final e in value.entries)
          if (e.value is num) '${e.key}': (e.value as num).toInt(),
      };
    }
    if (days.isEmpty) return null;
    return PrayerTimesCache(
      lat: lat,
      lng: lng,
      asrFactor: (raw['asr'] as num?)?.toInt() ?? 1,
      fetchedAt: DateTime.fromMillisecondsSinceEpoch(fetchedAt),
      expiresAt: DateTime.fromMillisecondsSinceEpoch(expiresAt),
      source: raw['source'] as String? ?? prayerTimesSourceName,
      days: days,
    );
  }
}

/// تحليل رد AlAdhan الشهري إلى أيام بدقائق، مع احتياط طريقة الجزائر.
/// يرجع خريطة فارغة عند أي شكل غير متوقع (لا استثناءات للواجهة).
Map<String, Map<String, int>> parseAlAdhanCalendar(String body) {
  const fields = {
    'fajr': 'Fajr',
    'sunrise': 'Sunrise',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };
  final ihtiyat = methodByKey('Algeria').ihtiyatMinutes;
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map || decoded['data'] is! List) return const {};
    final days = <String, Map<String, int>>{};
    for (final entry in decoded['data'] as List) {
      if (entry is! Map) continue;
      final timings = entry['timings'];
      final date = entry['date'];
      if (timings is! Map || date is! Map) continue;
      final gregorian = date['gregorian'];
      if (gregorian is! Map) continue;
      // "12-12-2026" (dd-mm-yyyy)
      final parts = '${gregorian['date']}'.split('-');
      if (parts.length != 3) continue;
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);
      if (day == null || month == null || year == null) continue;
      final times = <String, int>{};
      var complete = true;
      for (final field in fields.entries) {
        final raw = '${timings[field.value] ?? ''}';
        final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(raw);
        if (match == null) {
          complete = false;
          break;
        }
        final minutes =
            int.parse(match.group(1)!) * 60 +
            int.parse(match.group(2)!) +
            (ihtiyat[field.key] ?? 0);
        times[field.key] = minutes % 1440;
      }
      if (complete) {
        days[_dayKey(DateTime(year, month, day))] = times;
      }
    }
    return days;
  } catch (_) {
    return const {};
  }
}

/// خدمة تحديث/كاش المواقيت. طلب شهري تقريباً: يجلب الشهر الحالي
/// والتالي مرة، ثم لا يجلب حتى تنفد التغطية أو يتغير الموقع.
class PrayerTimesSync {
  PrayerTimesSync(
    this.prefs, {
    PrayerTimesFetcher? fetcher,
    DateTime Function()? clock,
  }) : _fetcher = fetcher ?? _defaultFetcher,
       _clock = clock ?? DateTime.now;

  final SharedPreferences prefs;
  final PrayerTimesFetcher _fetcher;
  final DateTime Function() _clock;
  bool _refreshing = false;

  PrayerTimesCache? get cache {
    final raw = prefs.getString(prayerTimesCacheKey);
    if (raw == null) return null;
    try {
      return PrayerTimesCache.fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Uri calendarUri({
    required int year,
    required int month,
    required double lat,
    required double lng,
    required int asrFactor,
  }) => Uri.https('api.aladhan.com', '/v1/calendar/$year/$month', {
    'latitude': '$lat',
    'longitude': '$lng',
    'method': '19', // طريقة الجزائر
    'school': asrFactor == 2 ? '1' : '0',
  });

  /// هل نحتاج جلباً؟ (لا كاش/موقع مختلف/منتهٍ/تغطية ناقصة)
  bool needsRefresh({
    required double lat,
    required double lng,
    required int asrFactor,
    DateTime? now,
  }) {
    final effectiveNow = now ?? _clock();
    final current = cache;
    if (current == null || !current.matches(lat, lng, asrFactor)) return true;
    if (!current.isValidAt(effectiveNow)) return true;
    final nextMonth = DateTime(effectiveNow.year, effectiveNow.month + 1);
    return !current.coversMonth(effectiveNow.year, effectiveNow.month) ||
        !current.coversMonth(nextMonth.year, nextMonth.month);
  }

  /// جلب الشهر الحالي والتالي عند الحاجة (أو [force] عند تغيير
  /// البلدية). يرجع true إن حُدّث الكاش. الفشل صامت دائماً.
  Future<bool> refreshIfNeeded({
    required double lat,
    required double lng,
    required int asrFactor,
    bool force = false,
    DateTime? now,
  }) async {
    if (_refreshing) return false;
    final effectiveNow = now ?? _clock();
    if (!force &&
        !needsRefresh(
          lat: lat,
          lng: lng,
          asrFactor: asrFactor,
          now: effectiveNow,
        )) {
      return false;
    }
    _refreshing = true;
    try {
      final previous = cache;
      final samePlace =
          previous != null && previous.matches(lat, lng, asrFactor);
      final days = <String, Map<String, int>>{if (samePlace) ...previous.days};
      var fetchedAny = false;
      for (final offset in [0, 1]) {
        final monthDate = DateTime(
          effectiveNow.year,
          effectiveNow.month + offset,
        );
        if (!force &&
            samePlace &&
            previous.coversMonth(monthDate.year, monthDate.month)) {
          continue;
        }
        try {
          final body = await _fetcher(
            calendarUri(
              year: monthDate.year,
              month: monthDate.month,
              lat: lat,
              lng: lng,
              asrFactor: asrFactor,
            ),
          );
          final parsed = parseAlAdhanCalendar(body);
          if (parsed.isNotEmpty) {
            days.addAll(parsed);
            fetchedAny = true;
          }
        } catch (_) {
          // بلا نت/فشل شهر: نبقي ما عندنا ونكمل بصمت.
        }
      }
      if (!fetchedAny || days.isEmpty) return false;
      // تنقية أشهر ماضية فقط (إبقاء الشهر الحالي كاملاً كي يصحّ
      // فحص التغطية فلا يُعاد الجلب عند كل فتح) وإيجاد نهاية التغطية.
      final monthStartKey = _dayKey(
        DateTime(effectiveNow.year, effectiveNow.month, 1),
      );
      days.removeWhere((key, _) => key.compareTo(monthStartKey) < 0);
      if (days.isEmpty) return false;
      final sortedKeys = days.keys.toList()..sort();
      final lastParts = sortedKeys.last.split('-').map(int.parse).toList();
      final expiresAt = DateTime(lastParts[0], lastParts[1], lastParts[2] + 1);
      final updated = PrayerTimesCache(
        lat: lat,
        lng: lng,
        asrFactor: asrFactor,
        fetchedAt: effectiveNow,
        expiresAt: expiresAt,
        days: days,
      );
      await prefs.setString(prayerTimesCacheKey, jsonEncode(updated.toJson()));
      return true;
    } catch (_) {
      return false;
    } finally {
      _refreshing = false;
    }
  }
}

/// أحداث يوم مع حلّ المصدر: كاش الشبكة الصالح إن وُجد (طريقة الجزائر
/// فقط)، وإلا الحساب الفلكي المحلي. التعديلات اليدوية فوق الاثنين.
List<PrayerEvent> resolvedPrayerEventsForDay({
  required DateTime date,
  required Wilaya place,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
  PrayerTimesCache? cache,
  DateTime? now,
}) {
  if (method == 'Algeria' && cache != null) {
    final cached = cache.dayTimes(
      date,
      lat: place.lat,
      lng: place.lng,
      asrFactor: asrFactor,
      now: now ?? DateTime.now(),
    );
    if (cached != null) {
      return [
        for (final p in prayers)
          PrayerEvent(
            info: p,
            date: date,
            hours: (cached[p.key]! + (offsetsMinutes[p.key] ?? 0)) / 60,
          ),
      ];
    }
  }
  return prayerEventsForDay(
    date: date,
    wilaya: place,
    method: method,
    asrFactor: asrFactor,
    offsetsMinutes: offsetsMinutes,
  );
}

/// الصلاة القادمة مع حلّ المصدر نفسه (كاش ثم حساب محلي).
PrayerEvent resolvedNextPrayerEvent({
  required DateTime now,
  required Wilaya place,
  String method = 'Algeria',
  int asrFactor = 1,
  Map<String, int> offsetsMinutes = const {},
  PrayerTimesCache? cache,
}) {
  final today = DateTime(now.year, now.month, now.day);
  for (final offset in [0, 1]) {
    final date = today.add(Duration(days: offset));
    for (final e in resolvedPrayerEventsForDay(
      date: date,
      place: place,
      method: method,
      asrFactor: asrFactor,
      offsetsMinutes: offsetsMinutes,
      cache: cache,
      now: now,
    )) {
      if (e.at.isAfter(now)) return e;
    }
  }
  return resolvedPrayerEventsForDay(
    date: today.add(const Duration(days: 1)),
    place: place,
    method: method,
    asrFactor: asrFactor,
    offsetsMinutes: offsetsMinutes,
    cache: cache,
    now: now,
  ).first;
}
