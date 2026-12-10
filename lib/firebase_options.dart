/// خيارات Firebase — placeholder واضح، ليست مفاتيح حقيقية.
///
/// التطبيق يعمل كاملًا بوضع الضيف/المحلي قبل ربط Firebase.
/// لتفعيل الدخول بالإيميل وغوغل وجسر تيليجرام:
///   1. أنشئ مشروع Firebase جديدًا خاصًا بهذا التطبيق.
///   2. شغّل `flutterfire configure` (أو ضع google-services.json في
///      android/app/) وسيستبدل هذا الملف بالقيم الحقيقية.
///   3. فعّل Email/Password وGoogle في Firebase Authentication.
///   4. ضع معرّف المشروع ومفتاح API نفسهما في بوت الأذكار
///      (tgcloud/lib/config.js) ثم انشر تحديث البوت.
/// التفاصيل في README.md.
library;

import 'package:firebase_core/firebase_core.dart';

/// هل رُبط Firebase فعليًا؟ يبقى false حتى تستبدل القيم أدناه.
const bool firebaseConfigured = true;

/// معرّف مشروع Firebase (يُستعمل أيضًا في جسر تيليجرام عبر REST).
const String firebaseProjectId = 'adhkar-app-mounib213';

/// مفتاح API العام (يُستعمل في قراءة loginCodes عبر REST).
const String firebaseApiKey = 'AIzaSyBaXLe8CLZFXj2GP2rIcU5pJnQotOIIvPY';

/// خيارات placeholder — لا تُستعمل إلا بعد ضبط [firebaseConfigured].
const FirebaseOptions firebaseOptionsPlaceholder = FirebaseOptions(
  apiKey: 'AIzaSyBaXLe8CLZFXj2GP2rIcU5pJnQotOIIvPY',
  appId: '1:60477481285:android:e2a455cd0b9ed01495de2c',
  messagingSenderId: '60477481285',
  projectId: 'adhkar-app-mounib213',
);
