/// شاشة «المزيد» v5.0 Gamification: بطاقات ملوّنة بحواف لعب — العبادة اليومية
/// (مواقيت/قبلة/مسبحة)، اكتشف (تقويم/رمضان/جمعة/بحث)،
/// مكتبتي (مفضلة/إحصائيات)، التطبيق (دعم/إعدادات).
///
/// الصفحات القائمة تُفتح بمؤشرات الهيكل المخفية كما قبل
/// ([MorePages])، وشاشات v2 الجديدة تُدفع بالتنقّل.
library;

import 'package:material_ui/material_ui.dart';

import '../config.dart';
import '../theme.dart';
import '../ui/game.dart';
import '../ui/glass.dart';
import 'prophets_screen.dart';
import 'quran_screen.dart';
import 'v2_screens.dart';

/// مؤشرات الصفحات في MainShell (التبويبات 0..4 والمخفية 5..8).
abstract final class MorePages {
  static const tasbih = 3;
  static const prayer = 5;
  static const qibla = 6;
  static const support = 7;
  static const settings = 8;
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.onOpenPage});

  /// يُستدعى بمؤشر صفحة الهيكل (انظر [MorePages]).
  final void Function(int page) onOpenPage;

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(premiumRoute<void>((_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final side = width > 796 ? (width - 760) / 2 : 18.0;
    return ListView(
      scrollCacheExtent: ScrollCacheExtent.pixels(3000),
      padding: EdgeInsets.fromLTRB(side, 8, side, 28),
      children: [
        const GlassHeader(
          title: 'المزيد',
          subtitle: 'كل أدواتك في مكان واحد',
          iconAsset: 'assets/icons/sparkles.png',
        ),
        const V2SectionTitle('العبادة اليومية'),
        _item(
          context,
          icon: Icons.schedule_rounded,
          title: 'المواقيت',
          subtitle: 'مواقيت الصلاة واختيار الولاية',
          onTap: () => onOpenPage(MorePages.prayer),
        ),
        _item(
          context,
          icon: Icons.explore_rounded,
          title: 'القبلة',
          subtitle: 'بوصلة حية وزاوية اتجاه القبلة من ولايتك',
          onTap: () => onOpenPage(MorePages.qibla),
        ),
        _item(
          context,
          icon: Icons.circle_outlined,
          title: 'المسبحة',
          subtitle: 'تسبيح 33/33/33 مع الدورات والمجموع',
          onTap: () => onOpenPage(MorePages.tasbih),
        ),
        const V2SectionTitle('اكتشف'),
        _item(
          context,
          icon: Icons.calendar_month_rounded,
          title: 'التقويم الهجري',
          subtitle: 'الأشهر والمناسبات والأيام البيض',
          onTap: () => _push(context, const IslamicCalendarScreen()),
        ),
        _item(
          context,
          icon: Icons.nights_stay_rounded,
          title: 'رمضان',
          subtitle: 'الإمساك والإفطار بعدّادات حية وتقدّم الختمة',
          onTap: () => _push(context, const RamadanScreen()),
        ),
        _item(
          context,
          icon: Icons.mosque_rounded,
          title: 'يوم الجمعة',
          subtitle: 'سورة الكهف والصلاة على النبي ﷺ وسنن اليوم',
          onTap: () => _push(
            context,
            FridayScreen(
              onOpenKahf: () =>
                  _push(context, const SurahReaderScreen(surah: 18)),
            ),
          ),
        ),
        _item(
          context,
          icon: Icons.menu_book_rounded,
          title: 'قصص الأنبياء',
          subtitle: 'خمسة وعشرون نبيًا — قصة وعبرة ومرجع من القرآن',
          onTap: () => _push(context, const ProphetsScreen()),
        ),
        _item(
          context,
          icon: Icons.search_rounded,
          title: 'البحث',
          subtitle: 'ابحث في الأذكار والسور والفوائد',
          onTap: () => _push(context, const SearchScreen()),
        ),
        const V2SectionTitle('مكتبتي'),
        _item(
          context,
          icon: Icons.favorite_rounded,
          title: 'المفضلة',
          subtitle: 'أذكارك وسورك المحفوظة',
          onTap: () => _push(context, const FavoritesScreen()),
        ),
        _item(
          context,
          icon: Icons.insights_rounded,
          title: 'الإحصائيات',
          subtitle: 'السلسلة والأذكار والمسبحة والختمة',
          onTap: () => _push(context, const StatsScreen()),
        ),
        const V2SectionTitle('التطبيق'),
        _item(
          context,
          icon: Icons.support_agent_rounded,
          title: 'الدعم',
          subtitle: 'تواصل معنا وافتح بوت الأذكار',
          onTap: () => onOpenPage(MorePages.support),
        ),
        _item(
          context,
          icon: Icons.settings_rounded,
          title: 'الإعدادات',
          subtitle: 'المظهر والتذكيرات والحساب',
          onTap: () => onOpenPage(MorePages.settings),
        ),
        const SizedBox(height: 14),
        Divider(height: 1, color: context.palette.line),
        const SizedBox(height: 12),
        Center(
          child: Text(
            '$appDisplayName — ${AppBrand.tagline} • الإصدار $appVersion',
            textAlign: TextAlign.center,
            style: v2Soft(context, size: 12.5),
          ),
        ),
      ],
    );
  }

  Widget _item(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: V2Card(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: GameColors
                    .cycle[title.hashCode.abs() % GameColors.cycle.length],
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color:
                        GameColors.cycleEdge[title.hashCode.abs() %
                            GameColors.cycleEdge.length],
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: GameColors.cycleForeground(
                  title.hashCode.abs() % GameColors.cycle.length,
                ),
                size: 28,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: v2IsDark(context)
                          ? V2Colors.nightText
                          : V2Colors.ink,
                    ),
                  ),
                  Text(subtitle, style: v2Soft(context, size: 12.5)),
                ],
              ),
            ),
            Icon(
              Icons.chevron_left_rounded,
              color: context.palette.soft,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}
