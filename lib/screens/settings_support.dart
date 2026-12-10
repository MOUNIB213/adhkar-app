/// الإعدادات (ولاية/طريقة/مذهب/مظهر/تذكيرات/حساب) والدعم والتواصل
/// بأيقونات Fluent 3D وروابط url_launcher.
library;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../auth.dart';
import '../config.dart';
import '../prayer.dart';
import '../theme.dart';
import '../update_check.dart';

Future<void> openExternal(BuildContext context, String url) async {
  final ok = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  );
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تعذّر فتح الرابط')));
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.onSignedOut});
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final session = app.session;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/gear.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'الإعدادات',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // الحساب
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FluentIcon('assets/icons/username.png', size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session?.displayName ?? 'ضيف',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          session == null
                              ? 'وضع الضيف'
                              : 'الدخول عبر: ${session.typeLabel}'
                                    '${session.email != null ? ' • ${session.email}' : ''}'
                                    '${session.telegramUsername != null ? ' • @${session.telegramUsername}' : ''}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  await AuthService().signOut();
                  await app.setSession(null);
                  onSignedOut();
                },
                icon: const Icon(Icons.logout),
                label: const Text('تسجيل الخروج'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // الولاية والطريقة والمذهب
        WashiCard(
          child: Column(
            children: [
              _dropdownRow(
                context,
                icon: 'assets/icons/pin.png',
                label: 'الولاية',
                value: app.wilaya.code,
                items: [
                  for (final w in wilayas)
                    DropdownMenuItem(
                      value: w.code,
                      child: Text('${w.code} — ${w.name}'),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) app.setWilaya(v);
                },
              ),
              const Divider(height: 26),
              _dropdownRow(
                context,
                icon: 'assets/icons/clock.png',
                label: 'طريقة الحساب',
                value: app.method,
                items: [
                  for (final m in calcMethods)
                    DropdownMenuItem(value: m.key, child: Text(m.name)),
                ],
                onChanged: (v) {
                  if (v != null) app.setMethod(v);
                },
              ),
              const Divider(height: 26),
              Row(
                children: [
                  const FluentIcon('assets/icons/sun.png', size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'مذهب العصر',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 1, label: Text('الجمهور (×1)')),
                  ButtonSegment(value: 2, label: Text('الحنفية (×2)')),
                ],
                selected: {app.asrFactor},
                onSelectionChanged: (s) => app.setAsrFactor(s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // المظهر
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FluentIcon('assets/icons/moon.png', size: 36),
                  const SizedBox(width: 10),
                  Text(
                    'المظهر',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<ThemeMode>(
                segments: const [
                  ButtonSegment(value: ThemeMode.system, label: Text('النظام')),
                  ButtonSegment(value: ThemeMode.light, label: Text('نهاري')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('ليلي')),
                ],
                selected: {app.themeMode},
                onSelectionChanged: (s) => app.setThemeMode(s.first),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // التذكيرات
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FluentIcon('assets/icons/notifications.png', size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'تذكيرات الصلاة',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Switch(
                    value: app.remindersEnabled,
                    onChanged: app.setRemindersEnabled,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final minutes in [0, 5, 10, 15, 30])
                    ChoiceChip(
                      label: Text(
                        minutes == 0 ? 'عند الوقت فقط' : 'قبلها بـ$minutes د',
                      ),
                      selected: app.remindBefore == minutes,
                      onSelected: app.remindersEnabled
                          ? (_) => app.setRemindBefore(minutes)
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'بصدق: هذه الإعدادات محفوظة في التطبيق، لكن التذكيرات '
                'الفعّالة حاليًا هي تذكيرات بوت تيليجرام @$botUsername '
                '(رسالة عند الصلاة وقبلها). فعّلها من البوت بأمر '
                '/reminders. تذكيرات داخل التطبيق تأتي في نسخة لاحقة.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => openExternal(context, botUrl!),
                icon: const FluentIcon('assets/icons/bell.png', size: 24),
                label: const Text('فتح بوت الأذكار @$botUsername'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // التحديثات
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FluentIcon('assets/icons/sparkles.png', size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'التحديثات',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'إصدارك الحالي $appVersion — يتحقق التطبيق '
                          'تلقائيًا عند كل فتح',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => checkForUpdateManually(context),
                icon: const Icon(Icons.system_update),
                label: const Text('التحقق من التحديثات'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            '$appDisplayName • الإصدار $appVersion',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _dropdownRow<T>(
    BuildContext context, {
    required String icon,
    required String label,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Row(
      children: [
        FluentIcon(icon, size: 36),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: label,
              border: InputBorder.none,
              filled: false,
            ),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// الدعم والتواصل.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/support.png', size: 46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'الدعم والتواصل',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    'يسعدنا سماع ملاحظاتك واقتراحاتك',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const HankoSeal(size: 38),
          ],
        ),
        const SizedBox(height: 18),
        _supportTile(
          context,
          icon: 'assets/icons/chat.png',
          title: 'تيليجرام المطوّر',
          subtitle: '@$supportTelegramUsername',
          onTap: () => openExternal(context, supportTelegramUrl),
        ),
        _supportTile(
          context,
          icon: 'assets/icons/email.png',
          title: 'البريد الإلكتروني',
          subtitle: supportEmail,
          onTap: () => openExternal(
            context,
            'mailto:$supportEmail?subject=${Uri.encodeComponent('دعم تطبيق أذكار ومواقيت')}',
          ),
        ),
        _supportTile(
          context,
          icon: 'assets/icons/mosque.png',
          title: 'بوت الأذكار على تيليجرام',
          subtitle: '@$botUsername — مواقيت وتذكيرات ومصحف بتلاوة',
          onTap: () => openExternal(context, botUrl!),
        ),
        const SizedBox(height: 10),
        Text('أسئلة شائعة', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 10),
        const _Faq(
          question: 'هل يعمل التطبيق دون إنترنت؟',
          answer:
              'نعم: المواقيت تُحسب فلكيًا داخل الجهاز لـ58 ولاية، '
              'والأذكار والمسبحة محلية بالكامل. المصحف يحتاج إنترنت '
              'عند أول فتح لكل سورة ثم يُحفظ محليًا.',
        ),
        const _Faq(
          question: 'لماذا تختلف المواقيت عن مسجدي بدقيقة أو دقيقتين؟',
          answer:
              'الحساب الفلكي دقيق، لكن كثيرًا من التقاويم المحلية تضيف '
              'دقائق احتياطية. جرّب تغيير طريقة الحساب من الإعدادات.',
        ),
        const _Faq(
          question: 'كيف أفعّل تذكيرات الصلاة؟',
          answer:
              'حاليًا عبر بوت تيليجرام @$botUsername: افتحه وأرسل '
              '/reminders واختر ولايتك من التطبيق المصغّر، وستصلك '
              'رسالة عند كل صلاة وقبلها.',
        ),
        const _Faq(
          question: 'كيف يعمل الدخول بتيليجرام؟',
          answer:
              'يولّد التطبيق رمزًا طويلًا ويعرض رمز تحقق قصيرًا من 6 '
              'أحرف، ثم يفتح بوت @$botUsername حيث تصلك رسالة طلب '
              'دخول بالرمز نفسه وزرّا «تأكيد الدخول» و«رفض». لا يتم '
              'الدخول إلا بعد ضغطك التأكيد في البوت. يتطلب تفعيله '
              'ربط Firebase ونشر تحديث البوت (README).',
        ),
        const _Faq(
          question: 'هل بياناتي محفوظة؟',
          answer:
              'تقدّم الأذكار والمسبحة وعلامة المصحف وإعداداتك محفوظة '
              'محليًا على جهازك. وضع الضيف لا يرسل أي بيانات.',
        ),
      ],
    );
  }

  Widget _supportTile(
    BuildContext context, {
    required String icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: WashiCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: FluentIcon(icon, size: 44),
          title: Text(title, style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text(subtitle),
          trailing: const Icon(Icons.arrow_back_ios_new, size: 18),
          onTap: onTap,
        ),
      ),
    );
  }
}

class _Faq extends StatelessWidget {
  const _Faq({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: WashiCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          leading: const FluentIcon('assets/icons/help.png', size: 32),
          title: Text(question, style: Theme.of(context).textTheme.titleMedium),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [Text(answer)],
        ),
      ),
    );
  }
}
