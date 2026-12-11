/// مزامنة الحساب عبر Firestore (v1.3.0): تقدّم الأذكار، سلسلة
/// الأيام، الإعدادات، وعلامة المصحف.
///
/// ## تصميم الهوية (بصدق)
/// المزامنة متاحة فقط لمستخدمي **Firebase Auth** (إيميل/غوغل):
/// تُحفظ البيانات في `users/{uid}` وقواعد Firestore تسمح بالقراءة/
/// الكتابة فقط إن `request.auth.uid == userId` (انظر firestore.rules).
/// جلسات **تيليجرام** (جسر loginCodes) و**الضيف** لا تحمل Firebase
/// Auth uid، فتبقى محلية بالكامل — لا نكتب بيانات مستخدم قابلة
/// للكتابة من أي أحد باسم معرّف تيليجرام غير مُتحقَّق منه في القواعد.
///
/// ## الدمج
/// - تقدّم الأذكار لكل قسم: التاريخ الأحدث يفوز؛ وفي اليوم نفسه
///   الأقلّ متبقّيًا لكل ذكر (أكبر تقدّم) يفوز.
/// - سلسلة الأيام: اتحاد الأيام المكتملة من الجهازين.
/// - الإعدادات وعلامة المصحف: الأحدث زمنيًا يفوز
///   (settingsUpdatedAt / bookmarkUpdatedAt).
///
/// ## المحفّزات
/// عند تسجيل الدخول/فتح التطبيق بحساب مؤهل (سحب+دمج+دفع)، وعند أي
/// تغيير محلي بعد مهلة قصيرة (debounce)، ويدويًا بزر «مزامنة الآن».
library;

import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'app_state.dart';
import 'firebase_options.dart';

/// لقطة مزامنة مهيكلة فوق خريطة المستند (شكلها في
/// [AppController.syncSnapshot]).
class SyncData {
  SyncData(this.map);

  final Map<String, Object?> map;

  Map<String, Object?> get _progress =>
      _asStringMap(map['progress']) ?? const {};
  Map<String, Object?> get _settings =>
      _asStringMap(map['settings']) ?? const {};
  int get settingsUpdatedAt => (map['settingsUpdatedAt'] as num?)?.toInt() ?? 0;
  int get bookmarkUpdatedAt => (map['bookmarkUpdatedAt'] as num?)?.toInt() ?? 0;

  static Map<String, Object?>? _asStringMap(Object? value) {
    if (value is! Map) return null;
    return {for (final e in value.entries) '${e.key}': _deepConvert(e.value)};
  }

  static Object? _deepConvert(Object? value) {
    if (value is Map) return _asStringMap(value);
    if (value is List) return [for (final v in value) _deepConvert(v)];
    return value;
  }

  /// تطبيع خريطة قادمة من Firestore إلى
  /// الشكل المحلي.
  static SyncData fromRemote(Map<String, dynamic> remote) =>
      SyncData(_asStringMap(remote) ?? const {});

  /// دمج لقطتين — نقي وقابل للاختبار. [remote] قد يكون null
  /// (أول مزامنة: لا مستند بعد).
  static SyncData merge(SyncData local, SyncData? remote) {
    if (remote == null) return SyncData(Map.of(local.map));

    // التقدّم: لكل قسم على حدة.
    final progress = <String, Object?>{};
    final sectionKeys = {...local._progress.keys, ...remote._progress.keys};
    for (final key in sectionKeys) {
      progress[key] = _mergeProgressEntry(
        _asStringMap(local._progress[key]),
        _asStringMap(remote._progress[key]),
      );
    }

    // السلسلة: اتحاد.
    List<String> daysOf(SyncData d) => [
      for (final v in (d.map['streakDays'] as List? ?? const [])) '$v',
    ];
    final streakDays = {...daysOf(local), ...daysOf(remote)}.toList()..sort();

    // الإعدادات والعلامة: الأحدث يفوز (التعادل للمحلي).
    final settingsWinner = remote.settingsUpdatedAt > local.settingsUpdatedAt
        ? remote
        : local;
    final bookmarkWinner = remote.bookmarkUpdatedAt > local.bookmarkUpdatedAt
        ? remote
        : local;

    return SyncData({
      'progress': progress,
      'streakDays': streakDays,
      'settings': Map<String, Object?>.of(settingsWinner._settings),
      'settingsUpdatedAt': settingsWinner.settingsUpdatedAt,
      'bookmark': bookmarkWinner.map['bookmark'],
      'bookmarkUpdatedAt': bookmarkWinner.bookmarkUpdatedAt,
    });
  }

  static Map<String, Object?>? _mergeProgressEntry(
    Map<String, Object?>? local,
    Map<String, Object?>? remote,
  ) {
    if (local == null) return remote;
    if (remote == null) return local;
    final localDate = '${local['date']}';
    final remoteDate = '${remote['date']}';
    if (localDate != remoteDate) {
      // yyyy-mm-dd يقارن معجميًا كزمنيًا.
      return localDate.compareTo(remoteDate) > 0 ? local : remote;
    }
    final a = (local['remaining'] as List? ?? const [])
        .map((v) => (v as num).toInt())
        .toList();
    final b = (remote['remaining'] as List? ?? const [])
        .map((v) => (v as num).toInt())
        .toList();
    if (a.length != b.length) {
      // اختلاف بنية الأقسام بين إصدارين: الأكبر تقدّمًا (مجموع أقل).
      final sumA = a.fold(0, (s, v) => s + v);
      final sumB = b.fold(0, (s, v) => s + v);
      return sumA <= sumB ? local : remote;
    }
    return {
      'date': localDate,
      'remaining': [
        for (var i = 0; i < a.length; i++) a[i] < b[i] ? a[i] : b[i],
      ],
    };
  }
}

/// مخزن مستند المستخدم — واجهة للاختبار بوهمي.
abstract interface class SyncStore {
  Future<Map<String, dynamic>?> read(String uid);
  Future<void> write(String uid, Map<String, Object?> data);
}

/// تنفيذ Firestore: `users/{uid}` (القواعد تقيّده بصاحبه).
class FirestoreSyncStore implements SyncStore {
  @override
  Future<Map<String, dynamic>?> read(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return doc.data();
  }

  @override
  Future<void> write(String uid, Map<String, Object?> data) =>
      FirebaseFirestore.instance.collection('users').doc(uid).set(data);
}

enum SyncOutcome { synced, notEligible, failed }

/// خدمة المزامنة: أهلية، سحب+دمج+دفع، دفع مؤجّل عند التغييرات.
class AccountSyncService extends ChangeNotifier {
  AccountSyncService({SyncStore? store, this._uidProvider})
    : _store = store ?? FirestoreSyncStore();

  static final AccountSyncService instance = AccountSyncService();

  final SyncStore _store;
  final String? Function()? _uidProvider;

  AppController? _attached;
  Timer? _debounce;
  bool _syncing = false;
  String? _lastSnapshotJson;
  String? _lastError;

  bool get isSyncing => _syncing;
  String? get lastError => _lastError;

  /// uid Firebase Auth الحالي إن وُجد (لا نثق بuid محفوظ محليًا).
  String? get currentUid {
    if (_uidProvider != null) return _uidProvider();
    if (!firebaseConfigured || Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  /// هل جلسة [app] مؤهلة للمزامنة؟ (إيميل/غوغل + Firebase Auth حيّ)
  bool isEligible(AppController app) {
    final type = app.session?.type;
    if (type != SessionType.email && type != SessionType.google) {
      return false;
    }
    return currentUid != null;
  }

  DateTime? lastSyncAt(AppController app) {
    final ms = app.prefs.getInt(syncLastAtKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// ربط دفع مؤجّل بتغييرات المتحكم (مرة واحدة لكل متحكم).
  /// لا يفعل شيئًا لغير المؤهلين — فلا مؤقّتات في وضع الضيف/تيليجرام.
  void attach(AppController app) {
    if (identical(_attached, app)) return;
    detach();
    if (!isEligible(app)) return;
    _attached = app;
    app.addListener(_onLocalChange);
  }

  void detach() {
    _attached?.removeListener(_onLocalChange);
    _attached = null;
    _debounce?.cancel();
    _debounce = null;
  }

  void _onLocalChange() {
    final app = _attached;
    if (app == null) return;
    // تجاهل الإشعار الناتج عن تطبيقنا نحن للقطة المدموجة.
    if (jsonEncode(app.syncSnapshot()) == _lastSnapshotJson) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 3), () {
      unawaited(syncNow(app));
    });
  }

  /// عند تسجيل الدخول: ربط + سحب/دمج/دفع فوري.
  Future<SyncOutcome> onSignedIn(AppController app) async {
    attach(app);
    return syncNow(app);
  }

  /// مزامنة كاملة: سحب البعيد، دمج، تطبيق محلي، دفع المدموج.
  Future<SyncOutcome> syncNow(AppController app) async {
    final uid = currentUid;
    if (!isEligible(app) || uid == null) return SyncOutcome.notEligible;
    if (_syncing) return SyncOutcome.failed;
    _syncing = true;
    _lastError = null;
    notifyListeners();
    try {
      final local = SyncData(app.syncSnapshot());
      final remoteMap = await _store.read(uid);
      final merged = SyncData.merge(
        local,
        remoteMap == null ? null : SyncData.fromRemote(remoteMap),
      );
      await app.applySyncSnapshot(merged.map);
      _lastSnapshotJson = jsonEncode(app.syncSnapshot());
      await _store.write(uid, {
        ...merged.map,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      await app.prefs.setInt(
        syncLastAtKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      return SyncOutcome.synced;
    } catch (e) {
      debugPrint('AccountSyncService.syncNow: $e');
      _lastError =
          'تعذّرت المزامنة الآن (تحقق من الاتصال وقواعد Firestore). '
          'بياناتك المحلية محفوظة وستُزامَن عند المحاولة التالية.';
      return SyncOutcome.failed;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }
}
