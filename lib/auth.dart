/// طرق تسجيل الدخول: ضيف (محلي كامل)، إيميل/غوغل عبر Firebase Auth،
/// وتيليجرام عبر البوت @adhkar_is_bot وجسر Firestore.
///
/// بصدق: قبل ربط Firebase (انظر firebase_options.dart وREADME) تعمل
/// كل الميزات كضيف، وتظهر رسالة عربية واضحة عند تجربة الطرق الأخرى
/// بدل الانهيار. لا مفاتيح مخترعة هنا.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import 'app_state.dart';
import 'config.dart';
import 'firebase_options.dart';

class AuthFailure implements Exception {
  AuthFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

const String firebaseNotConfiguredMessage =
    'تسجيل الدخول بالإيميل وغوغل غير مفعّل بعد: يحتاج ربط مشروع '
    'Firebase بهذا التطبيق (الخطوات في README). يمكنك المتابعة كضيف '
    'وكل الميزات تعمل محليًا.';

const String telegramBridgeNotConfiguredMessage =
    'الدخول بتيليجرام عبر @adhkar_is_bot يحتاج ربط Firebase ونشر '
    'تحديث البوت (الخطوات في README). يمكنك المتابعة كضيف الآن.';

/// تهيئة Firebase إن كان مربوطًا فعلًا. ترجع false بهدوء إن لم يكن.
Future<bool> tryInitFirebase() async {
  if (!firebaseConfigured) return false;
  try {
    await Firebase.initializeApp(options: firebaseOptionsPlaceholder);
    // App Check (M-1): تفعيل بوضع المراقبة — لا فرض من الكود؛
    // الفرض قرار Console بعد التحقق على جهاز. فشل التفعيل لا يعطّل
    // الدخول ولا المزامنة ما لم يُفرض في Console.
    try {
      await FirebaseAppCheck.instance.activate(
        androidProvider: kDebugMode
            ? AndroidProvider.debug
            : AndroidProvider.playIntegrity,
      );
    } catch (_) {
      // مراقبة فقط: نتابع دون App Check.
    }
    return true;
  } catch (_) {
    return false;
  }
}

// ---- تحقق نماذج الدخول (نقي، قابل للاختبار) ----

String? validateEmail(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'أدخل الإيميل';
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  return ok ? null : 'صيغة الإيميل غير صحيحة';
}

String? validatePassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return 'أدخل كلمة المرور';
  if (v.length < 6) return 'كلمة المرور 6 أحرف على الأقل';
  return null;
}

String? validateDisplayName(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'أدخل الاسم';
  if (v.length < 2) return 'الاسم قصير جدًا';
  return null;
}

// ---- رمز جسر تيليجرام ----

const String _tokenChars =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-';

/// رمز عشوائي طويل (40 حرفًا افتراضيًا؛ وسيط /start في تيليجرام ≤64
/// حرفًا و«login_» تأخذ 6، فيبقى الرمز ضمن الحد).
String generateLoginToken({int length = 40, math.Random? random}) {
  final rnd = random ?? math.Random.secure();
  return String.fromCharCodes(
    List.generate(
      length,
      (_) => _tokenChars.codeUnitAt(rnd.nextInt(_tokenChars.length)),
    ),
  );
}

/// رمز تحقق بصري قصير (6 أحرف) مشتق من الرمز الطويل، يعرضه التطبيق
/// ويعرضه البوت في رسالة القبول للمطابقة. يجب أن يطابق shortCode في
/// بوت الأذكار (tgcloud/lib/login.js) حرفيًا.
String shortLoginCode(String token) {
  final alnum = token.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  return (alnum.length <= 6 ? alnum : alnum.substring(0, 6)).toUpperCase();
}

/// حالة مستند loginCodes: pending / confirmed / rejected / null.
String? loginDocStatus(Object? json) {
  if (json is! Map) return null;
  final fields = json['fields'];
  if (fields is! Map) return null;
  final f = fields['status'];
  return f is Map ? f['stringValue'] as String? : null;
}

bool isValidLoginToken(String token) =>
    token.length >= 32 &&
    token.length <= 58 &&
    RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(token);

/// تحليل مستند loginCodes من Firestore REST.
/// يرجع جلسة تيليجرام إن كان مؤكدًا، وإلا null.
Session? sessionFromLoginDoc(Object? json) {
  if (json is! Map) return null;
  final fields = json['fields'];
  if (fields is! Map) return null;
  String? str(String key) {
    final f = fields[key];
    return f is Map ? f['stringValue'] as String? : null;
  }

  if (str('status') != 'confirmed') return null;
  final idField = fields['telegramId'];
  int? telegramId;
  if (idField is Map) {
    final raw = idField['integerValue'] ?? idField['stringValue'];
    telegramId = raw is num ? raw.toInt() : int.tryParse('$raw');
  }
  final firstName = str('firstName');
  final username = str('username');
  return Session(
    type: SessionType.telegram,
    displayName: (firstName != null && firstName.isNotEmpty)
        ? firstName
        : (username != null && username.isNotEmpty
              ? '@$username'
              : 'مستخدم تيليجرام'),
    telegramId: telegramId,
    telegramUsername: username,
  );
}

class AuthService {
  AuthService({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  bool get firebaseReady => firebaseConfigured && Firebase.apps.isNotEmpty;

  void _requireFirebase() {
    if (!firebaseReady) throw AuthFailure(firebaseNotConfiguredMessage);
  }

  Session guestSession() =>
      const Session(type: SessionType.guest, displayName: 'ضيف');

  Future<Session> signInWithEmail(String email, String password) async {
    _requireFirebase();
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _sessionFromUser(cred.user, SessionType.email);
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_arabicAuthError(e.code));
    }
  }

  Future<Session> signUpWithEmail(
    String name,
    String email,
    String password,
  ) async {
    _requireFirebase();
    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(name.trim());
      return Session(
        type: SessionType.email,
        displayName: name.trim(),
        email: email.trim(),
        uid: cred.user?.uid,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_arabicAuthError(e.code));
    }
  }

  Future<Session> signInWithGoogle() async {
    _requireFirebase();
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        throw AuthFailure('أُلغي تسجيل الدخول بغوغل');
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final cred = await FirebaseAuth.instance.signInWithCredential(credential);
      return _sessionFromUser(cred.user, SessionType.google);
    } on AuthFailure {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_arabicAuthError(e.code));
    } catch (_) {
      throw AuthFailure('تعذّر تسجيل الدخول بغوغل، حاول مجددًا');
    }
  }

  Session _sessionFromUser(User? user, SessionType type) {
    return Session(
      type: type,
      displayName: user?.displayName ?? user?.email ?? 'مستخدم',
      email: user?.email,
      uid: user?.uid,
    );
  }

  String _arabicAuthError(String code) => switch (code) {
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'الإيميل أو كلمة المرور غير صحيحة',
    'email-already-in-use' => 'هذا الإيميل مسجّل من قبل، جرّب تسجيل الدخول',
    'weak-password' => 'كلمة المرور ضعيفة، اختر أطول منها',
    'invalid-email' => 'صيغة الإيميل غير صحيحة',
    'network-request-failed' => 'لا اتصال بالإنترنت',
    'too-many-requests' => 'محاولات كثيرة، انتظر قليلًا ثم حاول',
    _ => 'تعذّر تسجيل الدخول ($code)، حاول مجددًا',
  };

  Future<void> signOut() async {
    if (firebaseReady) {
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
  }

  // ---- جسر تيليجرام عبر Firestore REST ----
  //
  // التدفق: التطبيق ينشئ loginCodes/<token> بحالة pending وصلاحية
  // 5 دقائق، يفتح t.me/adhkar_is_bot?start=login_<token>، البوت يؤكد
  // الهوية ويحدّث المستند إلى confirmed، والتطبيق يراقب ثم يحذف
  // المستند فور استلام التأكيد. حدود أمان الجسر موثقة في README.

  String _docUrl(String token) {
    final base =
        'https://firestore.googleapis.com/v1/projects/$firebaseProjectId'
        '/databases/(default)/documents/loginCodes/$token';
    return firebaseApiKey.isEmpty ? base : '$base?key=$firebaseApiKey';
  }

  bool get telegramBridgeReady =>
      botUsernameConfigured &&
      firebaseConfigured &&
      firebaseProjectId.isNotEmpty;

  /// ينشئ مستند الانتظار ويرجع رابط البوت العميق لفتحه.
  Future<String> beginTelegramLogin(String token) async {
    if (!botUsernameConfigured) {
      throw AuthFailure('اسم بوت الأذكار غير مضبوط في config.dart');
    }
    if (!telegramBridgeReady) {
      throw AuthFailure(telegramBridgeNotConfiguredMessage);
    }
    final now = DateTime.now().toUtc();
    final expires = now.add(const Duration(minutes: 5));
    final body = jsonEncode({
      'fields': {
        'status': {'stringValue': 'pending'},
        'createdAt': {'timestampValue': now.toIso8601String()},
        'expiresAt': {'timestampValue': expires.toIso8601String()},
      },
    });
    final res = await _http
        .patch(
          Uri.parse(_docUrl(token)),
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AuthFailure('تعذّر بدء الدخول بتيليجرام (${res.statusCode})');
    }
    return telegramLoginUrl(token)!;
  }

  /// يراقب المستند حتى التأكيد أو انتهاء المهلة (5 دقائق).
  Future<Session> waitForTelegramLogin(
    String token, {
    Duration timeout = const Duration(minutes: 5),
    Duration pollEvery = const Duration(seconds: 3),
    bool Function()? isCancelled,
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (isCancelled?.call() ?? false) {
        await _deleteLoginDoc(token);
        throw AuthFailure('أُلغي طلب الدخول بتيليجرام');
      }
      try {
        final res = await _http
            .get(Uri.parse(_docUrl(token)))
            .timeout(const Duration(seconds: 10));
        if (res.statusCode == 200) {
          final doc = jsonDecode(res.body);
          if (loginDocStatus(doc) == 'rejected') {
            await _deleteLoginDoc(token);
            throw AuthFailure(
              'رفضتَ طلب الدخول من تيليجرام. إن لم تكن أنت، '
              'فلا تشارك رمز التحقق مع أحد.',
            );
          }
          final session = sessionFromLoginDoc(doc);
          if (session != null) {
            await _deleteLoginDoc(token);
            return session;
          }
        }
      } on AuthFailure {
        rethrow;
      } catch (_) {
        // انقطاع مؤقت: نواصل المراقبة حتى المهلة.
      }
      await Future<void>.delayed(pollEvery);
    }
    await _deleteLoginDoc(token);
    throw AuthFailure(
      'انتهت مهلة تأكيد تيليجرام (5 دقائق). حاول مجددًا وأكّد في البوت.',
    );
  }

  Future<void> _deleteLoginDoc(String token) async {
    try {
      await _http
          .delete(Uri.parse(_docUrl(token)))
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // الحذف تنظيف؛ انتهاء الصلاحية وTTL في Firestore يكفيان احتياطًا.
    }
  }
}
