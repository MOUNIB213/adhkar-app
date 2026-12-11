import 'dart:convert';

import 'package:adhkar_app/update_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, Object?> releaseJson({
  String tag = 'v1.2.0',
  bool withApk = true,
}) => {
  'tag_name': tag,
  'name': 'أذكار ومواقيت $tag',
  'body': 'مزايا جديدة',
  'html_url': 'https://github.com/MOUNIB213/adhkar-app/releases/tag/$tag',
  'assets': [
    if (withApk)
      {
        'name': 'app-release.apk',
        'browser_download_url':
            'https://github.com/MOUNIB213/adhkar-app/releases/download/$tag/app-release.apk',
      },
    {
      'name': 'notes.txt',
      'browser_download_url': 'https://example.com/notes.txt',
    },
  ],
};

void main() {
  group('normalizeVersion', () {
    test('strips v prefix and build number', () {
      expect(normalizeVersion('v1.2.3'), '1.2.3');
      expect(normalizeVersion('1.2.3+4'), '1.2.3');
      expect(normalizeVersion('V2.0'), '2.0.0');
    });

    test('rejects invalid versions', () {
      expect(normalizeVersion(''), isNull);
      expect(normalizeVersion('abc'), isNull);
      expect(normalizeVersion('1.2.3.4'), isNull);
      expect(normalizeVersion('1.-2.3'), isNull);
    });
  });

  group('compareVersions', () {
    test('orders versions numerically', () {
      expect(compareVersions('1.2.0', '1.1.9'), greaterThan(0));
      expect(compareVersions('1.1.0', '1.2.0'), lessThan(0));
      expect(compareVersions('v1.1.0', '1.1.0+2'), 0);
      expect(compareVersions('2.0.0', '1.99.99'), greaterThan(0));
    });
  });

  group('ReleaseInfo.fromJson', () {
    test('parses tag, notes and APK asset', () {
      final info = ReleaseInfo.fromJson(releaseJson())!;
      expect(info.version, '1.2.0');
      expect(info.apkUrl, endsWith('app-release.apk'));
      expect(info.downloadUrl, info.apkUrl);
    });

    test('falls back to release page without APK', () {
      final info = ReleaseInfo.fromJson(releaseJson(withApk: false))!;
      expect(info.apkUrl, isNull);
      expect(info.downloadUrl, info.pageUrl);
    });

    test('rejects malformed payloads', () {
      expect(ReleaseInfo.fromJson(null), isNull);
      expect(ReleaseInfo.fromJson({'tag_name': 'nightly'}), isNull);
      expect(ReleaseInfo.fromJson('nope'), isNull);
    });

    test('ignores APK assets on untrusted hosts (M-3)', () {
      final json = releaseJson();
      (json['assets'] as List).first = {
        'name': 'app-release.apk',
        'browser_download_url': 'https://evil.example.com/app-release.apk',
      };
      final info = ReleaseInfo.fromJson(json)!;
      expect(info.apkUrl, isNull);
      expect(info.downloadUrl, info.pageUrl);
    });

    test('falls back when page URL host is untrusted (M-3)', () {
      final json = releaseJson(withApk: false);
      json['html_url'] = 'https://evil.example.com/releases';
      final info = ReleaseInfo.fromJson(json)!;
      expect(info.pageUrl, startsWith('https://github.com/'));
    });
  });

  group('isTrustedUpdateUrl (M-3)', () {
    test('accepts official GitHub HTTPS hosts', () {
      expect(
        isTrustedUpdateUrl('https://github.com/a/b/releases/download/v1/x.apk'),
        isTrue,
      );
      expect(
        isTrustedUpdateUrl('https://objects.githubusercontent.com/x.apk'),
        isTrue,
      );
    });

    test('rejects other hosts, http and garbage', () {
      expect(isTrustedUpdateUrl('https://example.com/x.apk'), isFalse);
      expect(isTrustedUpdateUrl('https://github.com.evil.com/x.apk'), isFalse);
      expect(isTrustedUpdateUrl('http://github.com/x.apk'), isFalse);
      expect(isTrustedUpdateUrl('not a url'), isFalse);
      expect(isTrustedUpdateUrl(''), isFalse);
    });
  });

  group('shouldPromptUpdate (snooze)', () {
    test('prompts only for newer versions', () {
      expect(
        shouldPromptUpdate(
          currentVersion: '1.1.0',
          releaseVersion: '1.2.0',
          dismissedVersion: null,
          manual: false,
        ),
        isTrue,
      );
      expect(
        shouldPromptUpdate(
          currentVersion: '1.1.0',
          releaseVersion: '1.1.0',
          dismissedVersion: null,
          manual: false,
        ),
        isFalse,
      );
    });

    test('dismissed version stays silent until a newer one', () {
      expect(
        shouldPromptUpdate(
          currentVersion: '1.1.0',
          releaseVersion: '1.2.0',
          dismissedVersion: '1.2.0',
          manual: false,
        ),
        isFalse,
      );
      expect(
        shouldPromptUpdate(
          currentVersion: '1.1.0',
          releaseVersion: '1.3.0',
          dismissedVersion: '1.2.0',
          manual: false,
        ),
        isTrue,
      );
    });

    test('manual check ignores snooze', () {
      expect(
        shouldPromptUpdate(
          currentVersion: '1.1.0',
          releaseVersion: '1.2.0',
          dismissedVersion: '1.2.0',
          manual: true,
        ),
        isTrue,
      );
    });
  });

  group('UpdateChecker.check', () {
    Future<UpdateChecker> checker(
      Future<(int, String)> Function(Uri) fetcher, {
      Map<String, Object> prefsValues = const {},
    }) async {
      SharedPreferences.setMockInitialValues(prefsValues);
      final prefs = await SharedPreferences.getInstance();
      return UpdateChecker(
        prefs: prefs,
        currentVersion: '1.1.0',
        fetcher: fetcher,
      );
    }

    test('newer release → updateAvailable', () async {
      final c = await checker((_) async => (200, jsonEncode(releaseJson())));
      final result = await c.check();
      expect(result.status, UpdateStatus.updateAvailable);
      expect(result.release?.version, '1.2.0');
    });

    test('same version → upToDate', () async {
      final c = await checker(
        (_) async => (200, jsonEncode(releaseJson(tag: 'v1.1.0'))),
      );
      expect((await c.check()).status, UpdateStatus.upToDate);
    });

    test('404 (no releases yet) → unknown, silent', () async {
      final c = await checker((_) async => (404, '{"message":"Not Found"}'));
      expect((await c.check()).status, UpdateStatus.unknown);
    });

    test('network error → unknown, never throws', () async {
      final c = await checker((_) async => throw Exception('offline'));
      expect((await c.check()).status, UpdateStatus.unknown);
    });

    test('dismissed version → upToDate on auto check', () async {
      final c = await checker(
        (_) async => (200, jsonEncode(releaseJson())),
        prefsValues: {dismissedVersionKey: '1.2.0'},
      );
      expect((await c.check()).status, UpdateStatus.upToDate);
      expect(
        (await c.check(manual: true)).status,
        UpdateStatus.updateAvailable,
      );
    });
  });
}
