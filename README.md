# أذكار ومواقيت — تطبيق أندرويد 🕌

تطبيق Flutter عربي (RTL كامل) خاص ببوت الأذكار **[@adhkar_is_bot](https://t.me/adhkar_is_bot)**،
بتصميم ياباني مغاير عن Qismi (واشي، نيلي آي-إيرو، قرمزي شو-إيرو، إنسو،
أمواج سيغايها، بتلات ساكورا، ختم هانكو «ذكر») وبنفس نمط أيقونات
Fluent 3D الملوّنة. الحزمة `com.adhkar.app`، الإصدار 1.0.0+1.

## ما يعمل فورًا (دون أي إعداد)

كل الميزات تعمل كاملة بوضع **الضيف/المحلي** قبل ربط أي خادم:

- **الرئيسية:** التاريخ الهجري، الصلاة القادمة بعدّاد داخل دائرة إنسو،
  مواقيت اليوم الستة، اختصارات وتقدّم أذكار اليوم.
- **المواقيت:** حساب فلكي دون إنترنت لـ58 ولاية جزائرية (منقول بأمانة
  من `prayer.js` في البوت)، 6 طرق حساب، مذهب العصر.
- **الأذكار:** الصباح/المساء/بعد الصلاة/النوم/الاستيقاظ (بيانات الـMini
  App نفسها) بعدّادات لمس وتقدّم يومي محفوظ محليًا يُصفَّر كل يوم.
- **المسبحة:** 33/33/33 مع المجاميع والدورات.
- **المصحف:** 114 سورة بالنص العثماني عبر AlQuran Cloud API المجاني
  عند أول فتح ثم تخزين محلي، بحث بالاسم/الرقم، حجم خط،
  «أكمل من حيث توقفت». (التلاوة الصوتية موجودة في بوت تيليجرام،
  ومؤجلة في التطبيق إلى نسخة لاحقة.)
- **الدعم والتواصل:** تيليجرام [@mounibkhaldi](https://t.me/mounibkhaldi)،
  إيميل khaldimounib1@gmail.com، فتح بوت الأذكار، أسئلة شائعة.
- **الإعدادات:** الولاية، الطريقة، المذهب، المظهر الليلي/النهاري،
  التذكيرات (محفوظة — الفعّالة حاليًا تذكيرات البوت)، الحساب/الخروج.
- **شاشة دخول بأنيميشن 3D:** بطاقة تميل بمنظور يتبع اللمس، أيقونات
  عائمة parallax، إنسو دوّار، بتلات ساكورا، قلب flip بين الدخول
  وإنشاء الحساب، وأنيميشن نجاح.

## طرق الدخول وحالتها الصادقة

| الطريقة | الحالة |
|---|---|
| ضيف | ✅ تعمل فورًا، كل الميزات محلية |
| تيليجرام (@adhkar_is_bot) | ⚠️ تحتاج ربط Firebase + نشر تحديث البوت (أدناه) |
| إيميل/كلمة مرور | ⚠️ تحتاج ربط Firebase |
| غوغل | ⚠️ تحتاج ربط Firebase + تسجيل SHA-1 |

قبل الربط تظهر رسالة عربية صادقة عند تجربة الطرق غير المفعّلة —
لا انهيار ولا مفاتيح مخترعة.

### كيف يظهر دخول تيليجرام للمستخدم؟

التدفق مرئي وصريح، لا تأكيد صامت:

1. في التطبيق تضغط «الدخول بتيليجرام» فيولّد رمزًا طويلًا عشوائيًا
   (40 حرفًا) ويعرض **شاشة انتظار** (إنسو دوّار + بتلات) فيها
   **رمز تحقق قصير من 6 أحرف** وزر «افتح @adhkar_is_bot للتأكيد»
   وحالة «بانتظار تأكيدك في تيليجرام…» مع إلغاء ومهلة 5 دقائق.
2. الزر يفتح البوت برابط عميق `t.me/adhkar_is_bot?start=login_<token>`،
   فيرسل البوت رسالة «🔐 طلب دخول إلى تطبيق أذكار ومواقيت» فيها
   **رمز التحقق القصير نفسه** للمطابقة وزرّا Inline:
   «✅ تأكيد الدخول» و«❌ رفض». **لا يُكتب أي تأكيد قبل ضغط التأكيد.**
3. عند التأكيد يعدّل البوت الرسالة إلى «تم تأكيد الدخول، عد إلى
   التطبيق» ويكتب النتيجة في Firestore، فيدخل التطبيق تلقائيًا
   بأنيميشن النجاح. عند الرفض يعرض التطبيق رسالة واضحة.

> **تنبيه مهم:** تعديل البوت ضروري لهذا كله. دون نشر تحديث البوت
> (v3) لا يعرف البوت رمز الدخول أصلًا ولن تظهر أي واجهة قبول أو
> رمز — سيعرض رسالة `/start` العادية فقط. ولا توجد طريقة آمنة
> للتحقق من هوية تيليجرام من تطبيق خارجي دون تعاون البوت نفسه.

## خطوات التفعيل الكامل

### 1) إنشاء مشروع Firebase وربطه بالتطبيق

1. أنشئ مشروعًا جديدًا في [Firebase Console](https://console.firebase.google.com)
   خاصًا بهذا التطبيق (الخطة المجانية Spark تكفي).
2. أضف تطبيق أندرويد بالحزمة `com.adhkar.app`، أو شغّل من مجلد المشروع:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   سيستبدل `lib/firebase_options.dart` بالقيم الحقيقية — بعدها ضع
   `firebaseConfigured = true` واملأ `firebaseProjectId` و`firebaseApiKey`
   في الملف نفسه (القيم من إعدادات المشروع؛ مفتاح API العام ليس سرًا).
3. في **Authentication ← Sign-in method** فعّل **Email/Password** و**Google**.
4. لدخول غوغل: سجّل بصمة **SHA-1** لمفتاح التوقيع في إعدادات المشروع
   ← تطبيق الأندرويد ← Add fingerprint. سير عمل CI يطبع SHA-1 في
   السجل ويحفظ debug keystore في الكاش ليبقى ثابتًا. قبل التوزيع
   العام أنشئ release keystore وسجّل SHA-1/SHA-256 الخاصين به.
5. أنشئ قاعدة **Firestore** (وضع الإنتاج) والصق القواعد أدناه.

### 2) تفعيل جسر تيليجرام في البوت

1. في مشروع البوت `adhkar-serverless` املأ في `tgcloud/lib/config.js`:
   `FIREBASE_PROJECT_ID` و`FIREBASE_API_KEY` بقيم مشروع Firebase نفسه.
2. انشر من Termux: `cd ~/adhkar-serverless && npx tgcloud push`
   (لا حاجة لـ`migrate` — لا جداول جديدة).
3. اسم البوت مضبوط فعليًا في `lib/config.dart`
   (`botUsername = 'adhkar_is_bot'`) — لا توكن مطلوب في أي مكان.

### 3) قواعد Firestore المقترحة لمجموعة `loginCodes`

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /loginCodes/{token} {
      // قراءة بمعرّف دقيق فقط لمن يعرف الرمز الطويل، وضمن الصلاحية.
      allow get: if resource.data.expiresAt > request.time;
      allow list: if false;
      // إنشاء pending فقط، بالحقول الثلاثة، وعمر ≤ 15 دقيقة.
      allow create: if token.size() >= 32
        && request.resource.data.keys().hasOnly(['status','createdAt','expiresAt'])
        && request.resource.data.status == 'pending'
        && request.resource.data.expiresAt > request.time
        && request.resource.data.expiresAt < request.time + duration.value(15, 'm');
      // انتقال واحد pending ← confirmed/rejected من البوت، بحقول مقيدة.
      allow update: if resource.data.status == 'pending'
        && request.resource.data.status in ['confirmed', 'rejected']
        && request.resource.data.diff(resource.data).affectedKeys()
             .hasOnly(['status','telegramId','firstName','username','confirmedAt','expiresAt']);
      // التطبيق يحذف المستند فور استلام النتيجة.
      allow delete: if resource.data.status in ['confirmed', 'rejected']
        || resource.data.expiresAt <= request.time;
    }
  }
}
```

فعّل أيضًا سياسة **TTL** على حقل `expiresAt` في مجموعة `loginCodes`
من وحدة تحكم Firestore لحذف المستندات المنتهية تلقائيًا.

> **حدود أمان الجسر بصدق:** الرمز الطويل سرّ حامل قصير العمر (5 دقائق)
> — من يعرفه قبل انتهائه يستطيع قراءة/تأكيد ذلك الدخول، لذلك رمز
> التحقق القصير للمطابقة البصرية وزر التأكيد الصريح في البوت
> أساسيان. هذا الجسر ليس بديلًا عن مصادقة كاملة (لا يُصدر Firebase
> Auth token)؛ الجلسة المحلية تحمل اسم/معرّف تيليجرام فقط. الإنشاء
> غير المُصادَق قد يتعرض لإزعاج كتابات — تقييد الشكل وTTL يخففانه،
> ويمكن إضافة App Check لاحقًا عند الحاجة.

## البناء والاختبار

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build apk --release   # موقّع بمفتاح debug حاليًا
```

سير عمل GitHub Actions في `.github/workflows/build-apk.yml` يبني APK
عند كل push إلى `main` (حارس أسرار + format + analyze + test + بناء).

## بنية المشروع

```
lib/
├─ main.dart            الهيكل والتنقل (7 تبويبات Fluent 3D)
├─ config.dart          اسم البوت @adhkar_is_bot + الدعم
├─ firebase_options.dart placeholder واضح حتى الربط
├─ theme.dart           التصميم الياباني + رسامو إنسو/سيغايها/ساكورا/هانكو
├─ prayer.dart          حساب المواقيت + 58 ولاية + هجري (من prayer.js)
├─ adhkar_data.dart     بيانات الأذكار (من Mini App)
├─ quran_data.dart      114 سورة + بحث
├─ app_state.dart       إعدادات/جلسة/تقدّم/مسبحة/علامة (محلي)
├─ auth.dart            ضيف/إيميل/غوغل/جسر تيليجرام
└─ screens/             دخول 3D، رئيسية، مواقيت، أذكار، مسبحة، مصحف، إعدادات، دعم
```
