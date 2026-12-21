/// الإعدادات (ولاية/طريقة/مذهب/مظهر/تذكيرات/حساب) والدعم والتواصل
/// v4.0.0 نظيفة: أسطح مسطحة وأيقونات Fluent وروابط url_launcher.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../auth.dart';
import '../config.dart';
import '../downloads.dart';
import '../notifications.dart';
import '../sync.dart';
import '../prayer.dart';
import '../theme.dart';
import '../ui/glass.dart';
import '../update_check.dart';
import '../v2_logic.dart';
import 'location_picker.dart';
import 'quran_screen.dart' show SurahReaderScreen;
import 'recitation_ui.dart';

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

    final width = MediaQuery.sizeOf(context).width;
    final side = width > 796 ? (width - 760) / 2 : Space.page;
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 8, side, 24),
      children: [
        const GlassHeader(
          title: 'الإعدادات',
          subtitle: 'الحساب والمظهر والتذكيرات',
          iconAsset: 'assets/icons/gear.png',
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
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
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
        // مزامنة الحساب (v1.3.0)
        _SyncCard(app: app),
        const SizedBox(height: 14),
        // الولاية والطريقة والمذهب
        WashiCard(
          child: Column(
            children: [
              const LocationPickerTile(label: 'الولاية ثم البلدية'),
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
                onChanged: (v) async {
                  if (v == null) return;
                  await app.setMethod(v);
                  await PrayerNotificationService.instance.applySettings(app);
                  if (await app.refreshPrayerTimes()) {
                    await PrayerNotificationService.instance.applySettings(app);
                  }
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
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('الجمهور (×1)')),
                    ButtonSegment(value: 2, label: Text('الحنفية (×2)')),
                  ],
                  selected: {app.asrFactor},
                  onSelectionChanged: (s) async {
                    await app.setAsrFactor(s.first);
                    await PrayerNotificationService.instance.applySettings(app);
                    if (await app.refreshPrayerTimes(force: true)) {
                      await PrayerNotificationService.instance.applySettings(
                        app,
                      );
                    }
                  },
                ),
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
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('النظام'),
                    ),
                    ButtonSegment(value: ThemeMode.light, label: Text('نهاري')),
                    ButtonSegment(value: ThemeMode.dark, label: Text('ليلي')),
                  ],
                  selected: {app.themeMode},
                  onSelectionChanged: (s) => app.setThemeMode(s.first),
                ),
              ),
              const Divider(height: 26),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.motion_photos_off_outlined,
                  color: context.palette.accentText,
                ),
                title: const Text('تعطيل الحركة والأنيميشن'),
                subtitle: const Text(
                  'يوقف الانتقالات والحركات داخل التطبيق '
                  '(ويُحترم إعداد تقليل الحركة في النظام أيضًا)',
                ),
                value: app.reduceMotion,
                onChanged: app.setReduceMotion,
              ),
              const Divider(height: 26),
              Row(
                children: [
                  Icon(Icons.text_fields, color: context.palette.accentText),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'حجم خط المصحف',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    '${app.quranFontSize.round()}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              Slider(
                value: app.quranFontSize,
                min: 20,
                max: 40,
                divisions: 10,
                label: '${app.quranFontSize.round()}',
                onChanged: app.setQuranFontSize,
              ),
              Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontWeight: FontWeight.w700,
                  fontSize: app.quranFontSize,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // التلاوة والقارئ (v2.1)
        RecitationSettingsCard(
          app: app,
          onResumeLast: (surah, ayah) => Navigator.of(context).push(
            premiumRoute(
              (_) => SurahReaderScreen(surah: surah, gotoAyah: ayah),
            ),
          ),
        ),
        const SizedBox(height: 14),
        // التذكيرات (تنبيهات محلية v1.2.0)
        _ReminderCard(app: app),
        const SizedBox(height: 14),
        _V2PrayerCard(app: app),
        const SizedBox(height: 14),
        _V2DataCard(app: app),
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
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => checkForUpdateManually(context),
                icon: const Icon(Icons.system_update),
                label: const Text('التحقق من التحديثات'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        WashiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const FluentIcon('assets/icons/book.png', size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'حول ${AppBrand.name}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${AppBrand.name} • ${AppBrand.subtitle} • الإصدار $appVersion',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'مواقيت صلاة 69 ولاية وبلدياتها تُحسب داخل الجهاز '
                'وتُحدَّث عند الاتصال، أذكار '
                'ومسبحة وقبلة، ومصحف بالنص العثماني وتلاوة آيةً آية '
                'باختيارك من 20 قارئًا. دون إعلانات ولا تتبّع، '
                'وبياناتك على جهازك ومزامنتك اختيارية.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            '${AppBrand.name} • ${AppBrand.subtitle} • الإصدار $appVersion',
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

/// بطاقة تذكيرات الصلاة: مفتاح رئيسي + «قبل» (مع الدقائق) + «عند».
/// أي تغيير يعيد جدولة التنبيهات المحلية فورًا عبر
/// [PrayerNotificationService.applySettings]، ويطلب إذن الإشعارات
/// عند التفعيل فقط.
class _ReminderCard extends StatefulWidget {
  const _ReminderCard({required this.app});
  final AppController app;

  @override
  State<_ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<_ReminderCard> {
  PrayerNotificationService get _service => PrayerNotificationService.instance;
  AdhanPermissionStatus? _adhanStatus;

  @override
  void initState() {
    super.initState();
    _refreshAdhanStatus();
  }

  Future<void> _refreshAdhanStatus() async {
    final status = await _service.adhanPermissionStatus();
    if (mounted) setState(() => _adhanStatus = status);
  }

  /// اختبار/معاينة مع نتيجة ظاهرة (v4.1.1): لا صمت بلا تفسير.
  Future<void> _testAdhanWithFeedback(AdhanSound sound) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('جارٍ اختبار الأذان…'),
        duration: Duration(seconds: 2),
      ),
    );
    final result = await _service.testAdhan(sound);
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.message),
        duration: Duration(seconds: result.ok ? 4 : 7),
      ),
    );
  }

  Future<void> _apply({bool requestPermission = false}) async {
    await _service.applySettings(
      widget.app,
      requestPermission: requestPermission,
    );
    await _refreshAdhanStatus();
    if (mounted) setState(() {});
  }

  Widget _permissionRow(String label, bool ok, VoidCallback onGrant) {
    return Row(
      children: [
        Expanded(child: Text('$label: ${ok ? 'مفعّل' : 'غير مفعّل'}')),
        if (!ok)
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: onGrant,
            child: const Text('تفعيل'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final notifyBefore = _service.notifyBefore(app.prefs);
    final notifyAt = _service.notifyAt(app.prefs);
    final master = app.remindersEnabled;

    return WashiCard(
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
                value: master,
                onChanged: (v) async {
                  await app.setRemindersEnabled(v);
                  await _apply(requestPermission: v);
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تنبيه قبل الصلاة'),
            value: notifyBefore,
            onChanged: master
                ? (v) async {
                    // «قبل بـ0» لا معنى له مع مفتاح مستقل: نرجع لـ10.
                    if (v && app.remindBefore == 0) {
                      await app.setRemindBefore(10);
                    }
                    await _service.setNotifyBefore(app.prefs, v);
                    await _apply(requestPermission: v);
                  }
                : null,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final minutes in [5, 10, 15, 30])
                ChoiceChip(
                  label: Text('قبلها بـ$minutes د'),
                  selected: app.remindBefore == minutes,
                  onSelected: master && notifyBefore
                      ? (_) async {
                          await app.setRemindBefore(minutes);
                          await _apply();
                        }
                      : null,
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تنبيه عند دخول الوقت'),
            value: notifyAt,
            onChanged: master
                ? (v) async {
                    await _service.setNotifyAt(app.prefs, v);
                    await _apply(requestPermission: v);
                  }
                : null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('الآذان عند دخول الوقت'),
            subtitle: const Text(
              'يُسمَع الآذان كاملًا حتى والتطبيق مغلق ودون إنترنت '
              '(الأصوات داخل التطبيق)، مستقلًا عن تنبيه «عند دخول الوقت».',
            ),
            value: _service.adhanAtTime(app.prefs),
            onChanged: (v) async {
              await _service.setAdhanAtTime(app.prefs, v);
              await _apply(requestPermission: v);
            },
          ),
          if (_service.adhanAtTime(app.prefs)) ...[
            const Text(
              'الصلوات التي يُرفع فيها الأذان',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            for (final prayer in prayers.where((e) => e.isPrayer))
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text('أذان ${prayer.name}'),
                value: _service.adhanForPrayer(app.prefs, prayer.key),
                onChanged: (v) async {
                  await _service.setAdhanForPrayer(app.prefs, prayer.key, v);
                  await _apply(requestPermission: v);
                },
              ),
            const SizedBox(height: 8),
            const Text(
              'صوت الأذان',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            for (final sound in allAdhanSounds)
              RadioListTile<String>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(sound.name),
                subtitle: Text(sound.description),
                value: sound.id,
                // ignore: deprecated_member_use
                groupValue: _service.adhanSound(app.prefs).id,
                // ignore: deprecated_member_use
                onChanged: (id) async {
                  if (id == null) return;
                  final selected = adhanSoundById(id);
                  await _service.setAdhanSound(app.prefs, selected);
                  await _apply(requestPermission: !selected.isSilent);
                  if (!selected.isSilent) {
                    await _testAdhanWithFeedback(selected);
                  }
                },
              ),
            const SizedBox(height: 10),
            const Text(
              'تحميل أصوات أذان أخرى من الإنترنت',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const Text(
              'أصوات حرة الترخيص من Wikimedia Commons؛ تُنزَّل مرة '
              'واحدة ثم تعمل دون إنترنت كالأصوات المدمجة.',
            ),
            for (final catalog in adhanDownloadCatalog)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(catalog.name),
                subtitle: Text(catalog.description),
                trailing: downloadedAdhanSounds.any((s) => s.id == catalog.id)
                    ? const Icon(Icons.check_circle_rounded)
                    : IconButton(
                        tooltip: 'تحميل',
                        icon: const Icon(Icons.download_rounded),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('جارٍ تحميل ${catalog.name}…'),
                            ),
                          );
                          try {
                            final downloaded = await downloadAdhanSound(
                              catalog,
                            );
                            await saveDownloadedAdhanSounds(app.prefs, [
                              ...downloadedAdhanSounds,
                              downloaded,
                            ]);
                            await _service.setAdhanSound(app.prefs, downloaded);
                            await _apply(requestPermission: true);
                            if (!mounted) return;
                            messenger.hideCurrentSnackBar();
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'نُزّل ${catalog.name} واختير صوتًا للأذان',
                                ),
                              ),
                            );
                            await _testAdhanWithFeedback(downloaded);
                          } catch (_) {
                            if (!mounted) return;
                            messenger.hideCurrentSnackBar();
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'تعذّر التحميل: تحقق من الإنترنت وحاول مجددًا',
                                ),
                              ),
                            );
                          }
                        },
                      ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _service.adhanSound(app.prefs).isSilent
                      ? null
                      : () async {
                          await _service.requestPermission();
                          await _testAdhanWithFeedback(
                            _service.adhanSound(app.prefs),
                          );
                        },
                  icon: const FluentIcon('assets/icons/bell.png', size: 24),
                  label: const Text('اختبار الأذان الآن'),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await _service.stopAdhan();
                    if (!mounted) return;
                    messenger.hideCurrentSnackBar();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('أُوقف الأذان'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  },
                  child: const Text('إيقاف'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_adhanStatus != null) ...[
              _permissionRow(
                'إذن الإشعارات',
                _adhanStatus!.notifications,
                () async {
                  await _service.requestPermission();
                  await _apply();
                },
              ),
              _permissionRow(
                'المنبّهات الدقيقة (الأذان في وقته)',
                _adhanStatus!.exactAlarms,
                () async {
                  await _service.requestExactAlarmsPermission();
                  await _apply();
                },
              ),
              _permissionRow(
                'استثناء توفير البطارية',
                _adhanStatus!.batteryUnrestricted,
                () async {
                  await _service.requestBatteryUnrestricted();
                  await _refreshAdhanStatus();
                },
              ),
              const Text(
                'إن بقي إذن ناقصًا فقد يتأخر الأذان أو لا يظهر إشعاره. '
                'فعّل الثلاثة، ولا تقيّد التطبيق من إعدادات البطارية.',
              ),
            ],
          ],
          const Divider(height: 26),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تذكير سورة الكهف — الجمعة 09:00'),
            subtitle: const Text('النقر يفتح سورة الكهف في المصحف'),
            value: _service.kahfReminder(app.prefs),
            onChanged: (v) async {
              await _service.setKahfReminder(app.prefs, v);
              await _apply(requestPermission: v);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تذكير أذكار الصباح'),
            subtitle: const Text('بعد الفجر بـ30 دقيقة'),
            value: _service.adhkarMorningReminder(app.prefs),
            onChanged: (v) async {
              await _service.setAdhkarMorningReminder(app.prefs, v);
              await _apply(requestPermission: v);
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('تذكير أذكار المساء'),
            subtitle: const Text('بعد العصر بـ30 دقيقة'),
            value: _service.adhkarEveningReminder(app.prefs),
            onChanged: (v) async {
              await _service.setAdhkarEveningReminder(app.prefs, v);
              await _apply(requestPermission: v);
            },
          ),
          Text(
            'التنبيهات تصل من التطبيق نفسه دون إنترنت، وتُجدَّد كلما '
            'فتحت التطبيق. قد تتأخر دقائق قليلة في وضع توفير الطاقة. '
            'وتبقى تذكيرات بوت تيليجرام @$botUsername متاحة أيضًا '
            'بأمر /reminders.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => openExternal(context, botUrl!),
            icon: const FluentIcon('assets/icons/bell.png', size: 24),
            label: const Text('فتح بوت الأذكار @$botUsername'),
          ),
        ],
      ),
    );
  }
}

/// بطاقة مزامنة الحساب (v1.3.0): للإيميل/غوغل فقط (Firebase Auth)،
/// وتيليجرام/الضيف محليان — انظر تصميم الهوية في sync.dart.
class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.app});
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final service = AccountSyncService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final eligible = service.isEligible(app);
        final lastSync = service.lastSyncAt(app);
        return WashiCard(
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
                          'مزامنة الحساب',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          eligible
                              ? 'تقدّم الأذكار والسلسلة والإعدادات وعلامة '
                                    'المصحف تُزامَن مع حسابك'
                              : 'سجّل الدخول بالإيميل أو غوغل لتفعيل '
                                    'المزامنة بين أجهزتك. الدخول بتيليجرام '
                                    'ووضع الضيف يبقيان محليين على هذا '
                                    'الجهاز فقط.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (eligible) ...[
                const SizedBox(height: 10),
                Text(
                  service.isSyncing
                      ? 'جارٍ المزامنة…'
                      : lastSync == null
                      ? 'لم تُزامَن بعد'
                      : 'آخر مزامنة: '
                            '${lastSync.day}/${lastSync.month} '
                            '${lastSync.hour.toString().padLeft(2, '0')}:'
                            '${lastSync.minute.toString().padLeft(2, '0')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (service.lastError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    service.lastError!,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: service.isSyncing
                      ? null
                      : () async {
                          final outcome = await service.syncNow(app);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                outcome == SyncOutcome.synced
                                    ? 'تمت المزامنة بنجاح'
                                    : 'تعذّرت المزامنة الآن',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.sync),
                  label: const Text('مزامنة الآن'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// الدعم والتواصل.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 796 ? (width - 760) / 2 : Space.page;
    return ListView(
      padding: EdgeInsets.fromLTRB(side, 8, side, 24),
      children: [
        const GlassHeader(
          title: 'الدعم والتواصل',
          subtitle: 'يسعدنا سماع ملاحظاتك واقتراحاتك',
          iconAsset: 'assets/icons/support.png',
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
        const SectionTitle('أسئلة شائعة'),
        const SizedBox(height: 10),
        const _Faq(
          question: 'هل يعمل التطبيق دون إنترنت؟',
          answer:
              'نعم: المواقيت تُحسب فلكيًا داخل الجهاز لـ69 ولاية '
              'وبلدياتها، وتُحدَّث من AlAdhan عند الاتصال بالإنترنت، '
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
              'من الإعدادات ← تذكيرات الصلاة: فعّل «تنبيه قبل الصلاة» '
              'و/أو «تنبيه عند دخول الوقت» وسيصلك تنبيه من التطبيق '
              'نفسه دون إنترنت (قد يتأخر دقائق في وضع توفير الطاقة). '
              'ويمكنك أيضًا تفعيل تذكيرات بوت تيليجرام @$botUsername '
              'بأمر /reminders لتصلك رسالة عند كل صلاة وقبلها.',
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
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

/// v2: تعديل دقائق كل صلاة، تنبيه لكل صلاة، مدن محفوظة/سفر.
class _V2PrayerCard extends StatelessWidget {
  const _V2PrayerCard({required this.app});
  final AppController app;

  Future<void> _reschedule() =>
      PrayerNotificationService.instance.applySettings(app);

  @override
  Widget build(BuildContext context) {
    final offsets = app.prayerOffsets;
    final disabled = app.disabledPrayerNotify;
    return WashiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تخصيص المواقيت والتنبيهات',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'عدّل دقائق كل صلاة (±) أو أوقف تنبيه صلاة بعينها',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          for (final p in prayers.where((e) => e.isPrayer))
            Row(
              children: [
                Expanded(child: Text(p.name)),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () async {
                    await app.setPrayerOffset(p.key, (offsets[p.key] ?? 0) - 1);
                    await _reschedule();
                  },
                ),
                SizedBox(
                  width: 44,
                  child: Text(
                    '${(offsets[p.key] ?? 0) >= 0 ? '+' : ''}${offsets[p.key] ?? 0} د',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () async {
                    await app.setPrayerOffset(p.key, (offsets[p.key] ?? 0) + 1);
                    await _reschedule();
                  },
                ),
                Switch(
                  value: !disabled.contains(p.key),
                  onChanged: (v) async {
                    await app.setPrayerNotifyEnabled(p.key, v);
                    await _reschedule();
                  },
                ),
              ],
            ),
          const Divider(height: 24),
          Text(
            'مدن محفوظة — وضع السفر',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'احفظ ولايات تزورها وبدّل بينها بنقرة',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final code in app.savedCities)
                InputChip(
                  label: Text(wilayaByCode(code).name),
                  selected: app.wilaya.code == code,
                  onPressed: () async {
                    await app.setWilaya(code);
                    await _reschedule();
                  },
                  onDeleted: () => app.toggleSavedCity(code),
                ),
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text('حفظ ${app.wilaya.name}'),
                onPressed: () => app.toggleSavedCity(app.wilaya.code),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// v2: تصدير/استعادة/حذف البيانات محلياً (JSON عبر الحافظة).
class _V2DataCard extends StatelessWidget {
  const _V2DataCard({required this.app});
  final AppController app;

  Map<String, Object?> _exportMap() {
    final out = <String, Object?>{};
    for (final key in app.prefs.getKeys()) {
      if (!key.startsWith('adhkar:')) continue;
      if (key == 'adhkar:session') continue;
      out[key] = app.prefs.get(key);
    }
    return {'app': 'adhkar-mawaqit', 'version': 2, 'data': out};
  }

  @override
  Widget build(BuildContext context) {
    return WashiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'بياناتي والخصوصية',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'اللغة: العربية (الإنجليزية مرحلة قادمة) • لا إعلانات ولا تتبّع، '
            'وبياناتك على جهازك ومزامنتك اختيارية',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.upload),
                label: const Text('تصدير بياناتي'),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: jsonEncode(_exportMap())),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('نُسخ JSON بياناتك إلى الحافظة'),
                      ),
                    );
                  }
                },
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.download),
                label: const Text('استعادة من الحافظة'),
                onPressed: () async {
                  final data = await Clipboard.getData('text/plain');
                  try {
                    final decoded =
                        jsonDecode(data?.text ?? '') as Map<String, dynamic>;
                    final map = decoded['data'] as Map<String, dynamic>;
                    for (final e in map.entries) {
                      // L-4: مفاتيح معروفة بأنواعها فقط؛ الجلسة
                      // والمفاتيح المجهولة/خاطئة النوع تُتجاهل.
                      if (!ExportData.isRestorableEntry(e.key, e.value)) {
                        continue;
                      }
                      final v = e.value;
                      if (v is bool) await app.prefs.setBool(e.key, v);
                      if (v is num && ExportData.isDoubleKey(e.key)) {
                        await app.prefs.setDouble(e.key, v.toDouble());
                      } else if (v is int) {
                        await app.prefs.setInt(e.key, v);
                      } else if (v is double) {
                        await app.prefs.setDouble(e.key, v);
                      }
                      if (v is String) await app.prefs.setString(e.key, v);
                      if (v is List) {
                        await app.prefs.setStringList(
                          e.key,
                          v.map((x) => '$x').toList(),
                        );
                      }
                    }
                    await PrayerNotificationService.instance.applySettings(app);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تمت الاستعادة ✅')),
                      );
                    }
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('لا JSON صالح في الحافظة'),
                        ),
                      );
                    }
                  }
                },
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.delete_outline),
                label: const Text('حذف بياناتي المحلية'),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('حذف البيانات المحلية؟'),
                      content: const Text(
                        'سيُحذف التقدم والإعدادات من هذا الجهاز. '
                        'بيانات الحساب السحابية لا تُمسّ هنا.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('إلغاء'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('حذف'),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  for (final key in app.prefs.getKeys().toList()) {
                    if (key.startsWith('adhkar:') && key != 'adhkar:session') {
                      await app.prefs.remove(key);
                    }
                  }
                  await PrayerNotificationService.instance.applySettings(app);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('حُذفت البيانات المحلية')),
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
