/// التحقق من التحديثات عبر GitHub Releases.
///
/// عند بدء التطبيق يسأل GitHub عن أحدث إصدار منشور في مستودع
/// MOUNIB213/adhkar-app، ويقارن وسمه (vX.Y.Z) بإصدار التطبيق الحالي.
/// إن وُجد أحدث تظهر نافذة عربية بزر «حمّل الآن» يفتح ملف APK
/// المرفق بالإصدار (أو صفحة الإصدار عند غيابه).
///
/// كل الأخطاء صامتة في الفحص التلقائي: لا إصدارات بعد (404)،
/// أو انقطاع الشبكة، أو حدّ الطلبات — لا شيء يزعج المستخدم.
/// زر «لاحقاً» يؤجّل هذا الإصدار فقط؛ يظهر التنبيه مجددًا عند
/// صدور إصدار أحدث منه. الفحص اليدوي من الإعدادات يتجاهل التأجيل.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'config.dart';
import 'ui/glass.dart';

/// مستودع GitHub الذي تُنشر فيه الإصدارات.
const String updateRepo = 'MOUNIB213/adhkar-app';

/// رابط API لأحدث إصدار منشور.
const String latestReleaseApiUrl =
    'https://api.github.com/repos/$updateRepo/releases/latest';

/// مفتاح حفظ الإصدار المؤجَّل في shared_preferences.
const String dismissedVersionKey = 'update_dismissed_version';

/// هل رابط التحديث موثوق المضيف؟ (M-3) لا نفتح إلا روابط HTTPS على
/// نطاقات GitHub الرسمية، حتى لو جاء الرد معدّلاً أو مخترقًا.
/// الحماية الأساسية تبقى توقيع أندرويد عند التثبيت فوق النسخة القائمة.
bool isTrustedUpdateUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return false;
  return uri.host == 'github.com' ||
      uri.host == 'objects.githubusercontent.com';
}

/// معلومات إصدار منشور على GitHub.
class ReleaseInfo {
  const ReleaseInfo({
    required this.version,
    required this.tag,
    required this.title,
    required this.notes,
    required this.pageUrl,
    required this.apkUrl,
  });

  /// رقم الإصدار دون حرف v، مثل 1.2.0.
  final String version;

  /// الوسم كما هو، مثل v1.2.0.
  final String tag;
  final String title;
  final String notes;

  /// صفحة الإصدار على GitHub.
  final String pageUrl;

  /// رابط تحميل ملف APK المرفق، أو null إن لم يُرفق.
  final String? apkUrl;

  /// الرابط الذي يفتحه زر «حمّل الآن».
  String get downloadUrl => apkUrl ?? pageUrl;

  /// تحليل رد GitHub API. يعيد null عند أي نقص أو خلل.
  static ReleaseInfo? fromJson(Object? json) {
    if (json is! Map) return null;
    final tag = json['tag_name'];
    if (tag is! String || tag.isEmpty) return null;
    final version = normalizeVersion(tag);
    if (version == null) return null;
    final pageUrl = json['html_url'];
    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = asset['name'];
        final url = asset['browser_download_url'];
        if (name is String &&
            name.toLowerCase().endsWith('.apk') &&
            url is String &&
            isTrustedUpdateUrl(url)) {
          apkUrl = url;
          break;
        }
      }
    }
    return ReleaseInfo(
      version: version,
      tag: tag,
      title: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : tag,
      notes: (json['body'] as String?)?.trim() ?? '',
      pageUrl: pageUrl is String && isTrustedUpdateUrl(pageUrl)
          ? pageUrl
          : 'https://github.com/$updateRepo/releases',
      apkUrl: apkUrl,
    );
  }
}

/// تطبيع رقم إصدار: يزيل v البادئة وما بعد +، ويتحقق أنه X.Y.Z.
/// يعيد null إن لم يكن رقم إصدار صالحًا.
String? normalizeVersion(String raw) {
  var v = raw.trim();
  if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
  v = v.split('+').first.split('-').first.trim();
  final parts = v.split('.');
  if (parts.isEmpty || parts.length > 3) return null;
  final nums = <int>[];
  for (final part in parts) {
    final n = int.tryParse(part);
    if (n == null || n < 0) return null;
    nums.add(n);
  }
  while (nums.length < 3) {
    nums.add(0);
  }
  return nums.join('.');
}

/// مقارنة إصدارين: موجب إن كان [a] أحدث من [b]، سالب إن أقدم،
/// صفر إن تساويا. المدخلات غير الصالحة تُعامل كـ0.0.0.
int compareVersions(String a, String b) {
  List<int> parse(String v) =>
      (normalizeVersion(v) ?? '0.0.0').split('.').map(int.parse).toList();
  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
  }
  return 0;
}

/// هل يجب إظهار تنبيه هذا الإصدار؟
/// يظهر فقط إن كان أحدث من الحالي، ولم يؤجّله المستخدم من قبل
/// (إلا في الفحص اليدوي الذي يتجاهل التأجيل).
bool shouldPromptUpdate({
  required String currentVersion,
  required String releaseVersion,
  required String? dismissedVersion,
  required bool manual,
}) {
  if (compareVersions(releaseVersion, currentVersion) <= 0) return false;
  if (!manual &&
      dismissedVersion != null &&
      compareVersions(releaseVersion, dismissedVersion) <= 0) {
    return false;
  }
  return true;
}

/// نتيجة فحص التحديثات.
enum UpdateStatus {
  /// يوجد إصدار أحدث يجب عرضه.
  updateAvailable,

  /// التطبيق على أحدث إصدار منشور.
  upToDate,

  /// لا إصدارات منشورة بعد أو تعذّر الفحص (شبكة/حد طلبات).
  unknown,
}

class UpdateResult {
  const UpdateResult(this.status, [this.release]);
  final UpdateStatus status;
  final ReleaseInfo? release;
}

/// جالب HTTP قابل للحقن في الاختبارات: يعيد (رمز الحالة، النص).
typedef ReleaseFetcher = Future<(int, String)> Function(Uri uri);

Future<(int, String)> _defaultFetcher(Uri uri) async {
  final response = await http
      .get(
        uri,
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'adhkar-app-update-check',
        },
      )
      .timeout(const Duration(seconds: 10));
  return (response.statusCode, response.body);
}

/// فاحص التحديثات.
class UpdateChecker {
  UpdateChecker({
    required this.prefs,
    this.currentVersion = appVersion,
    ReleaseFetcher? fetcher,
  }) : _fetcher = fetcher ?? _defaultFetcher;

  final SharedPreferences prefs;
  final String currentVersion;
  final ReleaseFetcher _fetcher;

  /// فحص أحدث إصدار. لا يرمي أبدًا: أي خطأ يعيد [UpdateStatus.unknown].
  Future<UpdateResult> check({bool manual = false}) async {
    try {
      final (statusCode, body) = await _fetcher(Uri.parse(latestReleaseApiUrl));
      if (statusCode != 200) {
        // 404 = لا إصدارات منشورة بعد؛ 403 = حدّ الطلبات؛ غيرهما خطأ.
        return const UpdateResult(UpdateStatus.unknown);
      }
      final release = ReleaseInfo.fromJson(jsonDecode(body));
      if (release == null) return const UpdateResult(UpdateStatus.unknown);
      final prompt = shouldPromptUpdate(
        currentVersion: currentVersion,
        releaseVersion: release.version,
        dismissedVersion: prefs.getString(dismissedVersionKey),
        manual: manual,
      );
      return prompt
          ? UpdateResult(UpdateStatus.updateAvailable, release)
          : const UpdateResult(UpdateStatus.upToDate);
    } catch (_) {
      return const UpdateResult(UpdateStatus.unknown);
    }
  }

  /// تأجيل تنبيه هذا الإصدار (زر «لاحقاً»).
  Future<void> dismiss(String version) =>
      prefs.setString(dismissedVersionKey, version);
}

/// فحص تلقائي عند بدء التطبيق: صامت تمامًا إلا عند وجود تحديث.
/// يُستدعى بعد أول إطار حتى لا يعطّل الإقلاع.
Future<void> maybeCheckForUpdateOnStart(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final result = await UpdateChecker(prefs: prefs).check();
  if (!context.mounted) return;
  if (result.status == UpdateStatus.updateAvailable && result.release != null) {
    await showUpdateDialog(context, result.release!);
  }
}

/// فحص يدوي من الإعدادات: يبلّغ دائمًا بالنتيجة.
Future<void> checkForUpdateManually(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final result = await UpdateChecker(prefs: prefs).check(manual: true);
  if (!context.mounted) return;
  switch (result.status) {
    case UpdateStatus.updateAvailable:
      await showUpdateDialog(context, result.release!);
    case UpdateStatus.upToDate:
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('أنت على أحدث إصدار ✅')));
    case UpdateStatus.unknown:
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذّر التحقق من التحديثات الآن، حاول لاحقًا'),
        ),
      );
  }
}

/// نافذة «يوجد تحديث جديد» بتصميم التطبيق.
Future<void> showUpdateDialog(BuildContext context, ReleaseInfo release) {
  final notes = release.notes.length > 400
      ? '${release.notes.substring(0, 400)}…'
      : release.notes;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      // سطح مسطح هادئ؛ حشوة جانبية آمنة عند عرض 320.
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          const FluentIcon('assets/icons/sparkles.png', size: 36),
          const SizedBox(width: 10),
          const Expanded(child: Text('يوجد تحديث جديد 🎉')),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'الإصدار ${release.version} متاح الآن '
                '(إصدارك الحالي $appVersion).',
                style: Theme.of(dialogContext).textTheme.bodyLarge,
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  notes,
                  style: Theme.of(dialogContext).textTheme.bodyMedium,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () async {
            final prefs = await SharedPreferences.getInstance();
            await UpdateChecker(prefs: prefs).dismiss(release.version);
            if (dialogContext.mounted) Navigator.of(dialogContext).pop();
          },
          child: const Text('لاحقاً'),
        ),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () async {
            final ok = await launchUrl(
              Uri.parse(release.downloadUrl),
              mode: LaunchMode.externalApplication,
            );
            if (dialogContext.mounted) {
              Navigator.of(dialogContext).pop();
              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تعذّر فتح رابط التحميل')),
                );
              }
            }
          },
          icon: const Icon(Icons.download),
          label: const Text('حمّل الآن'),
        ),
      ],
    ),
  );
}
