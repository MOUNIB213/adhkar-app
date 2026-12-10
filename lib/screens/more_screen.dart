/// شاشة «المزيد»: المواقيت، القبلة، الدعم، الإعدادات — بطاقات
/// تنقّل إلى الصفحات المخفية في الهيكل (المؤشرات 5..8).
library;

import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../theme.dart';

/// مؤشرات الصفحات المخفية في MainShell.
abstract final class MorePages {
  static const prayer = 5;
  static const qibla = 6;
  static const support = 7;
  static const settings = 8;
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.onOpenPage});

  /// يُستدعى بمؤشر الصفحة المخفية (انظر [MorePages]).
  final void Function(int page) onOpenPage;

  @override
  Widget build(BuildContext context) {
    final items = <(String, String, String, int)>[
      (
        'assets/icons/clock.png',
        'المواقيت',
        'مواقيت الصلاة واختيار الولاية',
        MorePages.prayer,
      ),
      (
        'assets/icons/mosque.png',
        'القبلة',
        'زاوية اتجاه القبلة من ولايتك',
        MorePages.qibla,
      ),
      (
        'assets/icons/support.png',
        'الدعم',
        'تواصل معنا وافتح بوت الأذكار',
        MorePages.support,
      ),
      (
        'assets/icons/gear.png',
        'الإعدادات',
        'المظهر والتذكيرات والحساب',
        MorePages.settings,
      ),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Row(
          children: [
            const FluentIcon('assets/icons/sparkles.png', size: 44),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'المزيد',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const VerticalJapanese(),
          ],
        ),
        const SizedBox(height: 16),
        for (final (icon, title, subtitle, page) in items) ...[
          WashiCard(
            padding: EdgeInsets.zero,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onOpenPage(page),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    FluentIcon(icon, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, size: 26),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        Center(
          child: Text(
            '$appDisplayName — الإصدار $appVersion',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
