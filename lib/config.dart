/// إعدادات التطبيق المركزية — عدّل هنا فقط.
///
/// اسم مستخدم بوت الأذكار على تيليجرام: @adhkar_is_bot (أعطاه المستخدم).
/// زر «الدخول بتيليجرام» يفتح هذا البوت برابط عميق `login_<token>`،
/// وزر «فتح بوت الأذكار» في الدعم يفتحه مباشرة.
library;

/// اسم مستخدم بوت الأذكار (دون @).
const String botUsername = 'adhkar_is_bot';

/// هل ضُبط اسم البوت الحقيقي؟
bool get botUsernameConfigured =>
    botUsername.isNotEmpty && botUsername != 'YOUR_ADHKAR_BOT_USERNAME';

/// رابط فتح البوت (أو null إن لم يُضبط الاسم بعد).
String? get botUrl =>
    botUsernameConfigured ? 'https://t.me/$botUsername' : null;

/// رابط الدخول العميق: يفتح البوت مع رمز تسجيل الدخول.
/// البوت يؤكد الهوية ويكتب النتيجة في Firestore `loginCodes/<token>`.
String? telegramLoginUrl(String token) => botUsernameConfigured
    ? 'https://t.me/$botUsername?start=login_$token'
    : null;

/// الدعم والتواصل (معروف من تطبيق Qismi).
const String supportTelegramUsername = 'mounibkhaldi';
const String supportTelegramUrl = 'https://t.me/$supportTelegramUsername';
const String supportEmail = 'khaldimounib1@gmail.com';

/// اسم العرض.
const String appDisplayName = 'Adhkar & Mawaqit — أذكار ومواقيت';

/// يجب أن يطابق version في pubspec.yaml (دون رقم البناء بعد +).
const String appVersion = '2.1.0';
