/// اختيار الموقع بمرحلتين (v5.1.0): الولاية (69، بحث بالاسم) ثم
/// البلدية داخلها (بحث بالاسم)، أو البقاء على عاصمة الولاية.
library;

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../location_data.dart';
import '../notifications.dart';
import '../prayer.dart';
import '../theme.dart';
import '../ui/glass.dart' show FluentIcon;

/// فتح منتقي الموقع؛ عند التغيير يُحدَّث الكاش عند الاتصال وتُعاد
/// جدولة الأذان/التذكيرات بإحداثيات البلدية الجديدة.
Future<void> showLocationPicker(BuildContext context) async {
  final app = AppScope.of(context);
  if (!app.communesLoaded) {
    await app.loadCommuneCatalog();
    if (!context.mounted) return;
  }
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LocationPickerSheet(app: app),
  );
  if (changed == true) {
    await PrayerNotificationService.instance.applySettings(app);
    final updated = await app.refreshPrayerTimes(force: true);
    if (updated) {
      await PrayerNotificationService.instance.applySettings(app);
    }
  }
}

class _LocationPickerSheet extends StatefulWidget {
  const _LocationPickerSheet({required this.app});
  final AppController app;

  @override
  State<_LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<_LocationPickerSheet> {
  Wilaya? _wilaya;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final height = MediaQuery.sizeOf(context).height * 0.82;
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (_wilaya != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    tooltip: 'رجوع إلى الولايات',
                    onPressed: () => setState(() {
                      _wilaya = null;
                      _query = '';
                    }),
                  ),
                Expanded(
                  child: Text(
                    _wilaya == null
                        ? 'اختر الولاية (69 ولاية)'
                        : 'بلديات ${_wilaya!.name}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            Text(
              _wilaya == null
                  ? 'ثم حدّد بلديتك لمواقيت أدق لمكانك'
                  : 'اختر بلديتك، أو ابقَ على عاصمة الولاية',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              key: ValueKey(_wilaya?.code),
              autofocus: false,
              decoration: InputDecoration(
                hintText: _wilaya == null
                    ? 'ابحث باسم الولاية…'
                    : 'ابحث باسم البلدية…',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _wilaya == null
                  ? _wilayaList(app)
                  : _communeList(app, _wilaya!),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wilayaList(AppController app) {
    final results = searchWilayas(_query);
    if (results.isEmpty) return const Center(child: Text('لا نتائج'));
    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, i) {
        final w = results[i];
        final selected = app.wilaya.code == w.code;
        return ListTile(
          leading: CircleAvatar(child: Text('${w.code}')),
          title: Text(w.name),
          subtitle: selected
              ? Text(
                  app.commune == null
                      ? 'الحالية — عاصمة الولاية'
                      : 'الحالية — ${app.commune!.name}',
                )
              : null,
          trailing: const Icon(Icons.chevron_left_rounded),
          selected: selected,
          onTap: () => setState(() {
            _wilaya = w;
            _query = '';
          }),
        );
      },
    );
  }

  Widget _communeList(AppController app, Wilaya wilaya) {
    final results = communesOfWilaya(app.communes, wilaya.code, query: _query);
    return ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.location_city_rounded),
          title: Text('عاصمة الولاية (${wilaya.name})'),
          subtitle: const Text('الافتراضي — إحداثيات العاصمة'),
          trailing: app.wilaya.code == wilaya.code && app.commune == null
              ? Icon(Icons.check_circle, color: context.palette.accentText)
              : null,
          onTap: () async {
            await app.setWilaya(wilaya.code);
            await app.setCommune(null);
            if (mounted) Navigator.of(context).pop(true);
          },
        ),
        const Divider(),
        if (results.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('لا بلديات مطابقة')),
          ),
        for (final commune in results)
          ListTile(
            leading: const Icon(Icons.place_rounded),
            title: Text(commune.name),
            subtitle: Text('${wilaya.code} — ${wilaya.name}'),
            trailing: app.commune == commune
                ? Icon(Icons.check_circle, color: context.palette.accentText)
                : null,
            onTap: () async {
              await app.setCommune(commune);
              if (mounted) Navigator.of(context).pop(true);
            },
          ),
      ],
    );
  }
}

/// صف موقع قابل للضغط يفتح المنتقي (يُستخدم في الإعدادات والمواقيت).
class LocationPickerTile extends StatelessWidget {
  const LocationPickerTile({super.key, this.label = 'الموقع'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => showLocationPicker(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            const FluentIcon('assets/icons/pin.png', size: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    app.commune == null
                        ? '${app.wilaya.code} — ${app.wilaya.name} '
                              '(عاصمة الولاية)'
                        : '${app.commune!.name}، ${app.wilaya.name} '
                              '(${app.wilaya.code})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    app.prayerTimesSourceLabel,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.keyboard_arrow_down_rounded),
          ],
        ),
      ),
    );
  }
}
