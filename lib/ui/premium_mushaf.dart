/// مدخل المصحف ومنتقي السور وتقليب الصفحات — تصميم نظيف v4.0.0.
/// أسطح مسطحة زمردية داكنة وذهبية دافئة ورملية كريمية، بلا نجوم
/// أو توهجات أو هالات أو زجاج أو تدرجات. حركة دخول واحدة هادئة
/// قصيرة تحترم تقليل الحركة، وتقليب صفحات سلس دون إفراط.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../quran_data.dart' show normalizeArabic;
import '../theme.dart' show MotionPrefs, MotionTokens;

/// ألوان مسطحة نظيفة للمصحف. أسماء الثوابت القديمة باقية
/// (navy/deep/ivory/gold/teal/ink) بقيم زمردية/كريمية جديدة.
abstract final class MushafPalette {
  /// زمردي داكن — سطح الوضع الداكن وغلاف المصحف.
  static const navy = Color(0xFF0B7A5C);

  /// زمردي أعمق — غلاف المصحف في الوضع الداكن.
  static const deep = Color(0xFF075E4A);

  /// كريمي دافئ — نص على الزمردي.
  static const ivory = Color(0xFFFFEFD6);

  /// ذهبي دافئ.
  static const gold = Color(0xFFFFC93C);

  /// ذهبي غامق مقروء على الأسطح الفاتحة.
  static const goldDeep = Color(0xFF8A6414);

  /// زمردي متوسط — رقائق الأيقونات في الوضع الداكن.
  static const teal = Color(0xFF0EA5A4);

  /// حبر زمردي داكن — نص الوضع الفاتح.
  static const ink = Color(0xFF1C2B25);

  /// سطح فاتح كريمي مائل للنعناع.
  static const cream = Color(0xFFFFF6E3);

  /// بلاطة فاتحة.
  static const creamTile = Color(0xFFFFF1D6);

  /// رملي كريمي — رقائق الأيقونات في الوضع الفاتح.
  static const sand = Color(0xFFFFEFD6);

  /// بلاطة داكنة.
  static const darkTile = Color(0xFF123A2F);

  /// نص ثانوي فاتح/داكن.
  static const softLight = Color(0xFF4C5F57);
  static const softDark = Color(0xFFC9D8CF);

  /// حدود هادئة فاتحة/داكنة.
  static const lineLight = Color(0xFFF0D9AE);
  static const lineDark = Color(0xFF24503F);
}

/// بيانات العرض فقط؛ مرّرها من quran_data.dart ولا تكرر بيانات السور.
class MushafSurahItem {
  const MushafSurahItem({
    required this.number,
    required this.name,
    required this.ayahCount,
    required this.revelation,
  });

  final int number;
  final String name;
  final int ayahCount;
  final String revelation;
}

/// موضع قراءة محفوظ (استكمال/علامة) يعرضه منتقي السور أعلى القائمة.
/// البيانات من التطبيق نفسه، لا مواضع مصطنعة.
class MushafPositionItem {
  const MushafPositionItem({
    required this.label,
    required this.surah,
    required this.ayah,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final int surah;
  final int ayah;
}

/// واجهة قسم المصحف: مدخل مصحف واضح بالضغط يفتح اختيار
/// السورة/الموضع، مع الاستكمال واختيار القارئ.
/// لا تحتوي على آيات أو صوت مصطنع.
class PremiumMushafLanding extends StatefulWidget {
  const PremiumMushafLanding({
    super.key,
    required this.surahs,
    required this.currentReciterName,
    required this.onChooseReciter,
    required this.onOpenSurah,
    this.currentSurah,
    this.onContinueReading,
    this.positions = const [],
    this.onOpenPosition,
    this.reduceMotion,
  });

  final List<MushafSurahItem> surahs;
  final String currentReciterName;
  final int? currentSurah;
  final VoidCallback onChooseReciter;
  final ValueChanged<int> onOpenSurah;
  final VoidCallback? onContinueReading;

  /// مواضع محفوظة (أكمل من حيث توقفت/العلامات) تظهر في منتقي السور.
  final List<MushafPositionItem> positions;
  final void Function(int surah, int ayah)? onOpenPosition;

  /// null = اتبع إعداد تقليل الحركة في التطبيق والنظام.
  final bool? reduceMotion;

  @override
  State<PremiumMushafLanding> createState() => _PremiumMushafLandingState();
}

class _PremiumMushafLandingState extends State<PremiumMushafLanding>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: MotionTokens.enter,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _enter,
    curve: MotionTokens.enterCurve,
  );
  bool _started = false;

  bool get _reduced => widget.reduceMotion ?? !MotionPrefs.enabled(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _enter.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _enter.forward();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumMushafLanding oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_reduced && _enter.value != 1) _enter.value = 1;
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  Future<void> _showSurahPicker() async {
    final selected = await showModalBottomSheet<({int surah, int? ayah})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          _SurahPickerSheet(surahs: widget.surahs, positions: widget.positions),
    );
    if (selected == null) return;
    if (selected.ayah != null && widget.onOpenPosition != null) {
      widget.onOpenPosition!(selected.surah, selected.ayah!);
    } else {
      widget.onOpenSurah(selected.surah);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final canPop = Navigator.of(context).canPop();
    final surface = dark ? MushafPalette.navy : MushafPalette.cream;
    final line = dark ? MushafPalette.lineDark : MushafPalette.lineLight;
    final ink = dark ? MushafPalette.ivory : MushafPalette.ink;
    final soft = dark ? MushafPalette.softDark : MushafPalette.softLight;

    final curved = _curved;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: line),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.maxWidth < 360;
                final pad = narrow ? 16.0 : 20.0;
                return Padding(
                  padding: EdgeInsets.fromLTRB(pad, pad, pad, pad + 4),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              if (canPop) ...[
                                _SquareIconButton(
                                  icon: Icons.arrow_forward_ios_rounded,
                                  tooltip: 'رجوع',
                                  dark: dark,
                                  onTap: () => Navigator.maybePop(context),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'المصحف الشريف',
                                      style: TextStyle(
                                        color: ink,
                                        fontSize: 25,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'Tajawal',
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'رفيق تلاوتك وقراءتك',
                                      style: TextStyle(
                                        color: soft,
                                        fontSize: 13,
                                        fontFamily: 'Tajawal',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              _SquareIconButton(
                                icon: Icons.tune_rounded,
                                tooltip: 'اختيار القارئ',
                                dark: dark,
                                onTap: widget.onChooseReciter,
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _MushafEntry(dark: dark, onTap: _showSurahPicker),
                          const SizedBox(height: 16),
                          if (narrow) ...[
                            _ActionTile(
                              icon: Icons.menu_book_rounded,
                              title: 'اختيار السورة',
                              subtitle: '114 سورة',
                              dark: dark,
                              onTap: _showSurahPicker,
                            ),
                            const SizedBox(height: 12),
                            _ActionTile(
                              icon: Icons.record_voice_over_rounded,
                              title: 'القارئ الحالي',
                              subtitle: widget.currentReciterName,
                              dark: dark,
                              onTap: widget.onChooseReciter,
                            ),
                          ] else
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _ActionTile(
                                    icon: Icons.menu_book_rounded,
                                    title: 'اختيار السورة',
                                    subtitle: '114 سورة',
                                    dark: dark,
                                    onTap: _showSurahPicker,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _ActionTile(
                                    icon: Icons.record_voice_over_rounded,
                                    title: 'القارئ الحالي',
                                    subtitle: widget.currentReciterName,
                                    dark: dark,
                                    onTap: widget.onChooseReciter,
                                  ),
                                ),
                              ],
                            ),
                          if (widget.currentSurah != null) ...[
                            const SizedBox(height: 12),
                            _ContinueTile(
                              surahName:
                                  (widget.surahs
                                      .where(
                                        (s) => s.number == widget.currentSurah,
                                      )
                                      .isEmpty
                                  ? 'متابعة القراءة'
                                  : widget.surahs
                                        .firstWhere(
                                          (s) =>
                                              s.number == widget.currentSurah,
                                        )
                                        .name),
                              dark: dark,
                              onTap:
                                  widget.onContinueReading ??
                                  () =>
                                      widget.onOpenSurah(widget.currentSurah!),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            'اقرأ بتدبّر، واستمع بخشوع',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: soft,
                              fontSize: 13,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// مدخل المصحف: سطح زمردي مسطح واحد واضح، الضغط يفتح المنتقي.
class _MushafEntry extends StatelessWidget {
  const _MushafEntry({required this.dark, required this.onTap});
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'اضغط لفتح المصحف واختيار السورة',
      child: Material(
        color: dark ? MushafPalette.deep : MushafPalette.navy,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final height = (constraints.maxWidth * 0.62).clamp(232.0, 288.0);
              return SizedBox(
                height: height,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        color: MushafPalette.gold,
                        size: 44,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'الْقُرْآنُ الْكَرِيمُ',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: MushafPalette.ivory,
                          fontSize: 30,
                          height: 1.25,
                          fontFamily: 'Amiri',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'اضغط لفتح المصحف',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: MushafPalette.gold,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.dark,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: dark ? MushafPalette.darkTile : MushafPalette.creamTile,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            color: dark ? MushafPalette.gold : MushafPalette.goldDeep,
            size: 21,
          ),
        ),
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.dark,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? MushafPalette.ivory : MushafPalette.ink;
    final soft = dark ? MushafPalette.softDark : MushafPalette.softLight;
    return Material(
      color: dark ? MushafPalette.darkTile : MushafPalette.creamTile,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: dark ? MushafPalette.teal : MushafPalette.sand,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: dark ? MushafPalette.gold : MushafPalette.goldDeep,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      const SizedBox(height: 3),
                      // الاسم كامل دون قص: يصغر عند الحاجة فقط.
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            color: soft,
                            fontSize: 12,
                            fontFamily: 'Tajawal',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile({
    required this.surahName,
    required this.dark,
    required this.onTap,
  });
  final String surahName;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? MushafPalette.ivory : MushafPalette.ink;
    final soft = dark ? MushafPalette.softDark : MushafPalette.softLight;
    final accent = dark ? MushafPalette.gold : MushafPalette.goldDeep;
    return Material(
      color: dark ? MushafPalette.darkTile : MushafPalette.sand,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.bookmark_added_rounded, color: accent, size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'متابعة من حيث توقفت',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'سورة $surahName',
                        style: TextStyle(
                          color: soft,
                          fontSize: 12,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_left, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SurahPickerSheet extends StatefulWidget {
  const _SurahPickerSheet({required this.surahs, this.positions = const []});
  final List<MushafSurahItem> surahs;
  final List<MushafPositionItem> positions;

  @override
  State<_SurahPickerSheet> createState() => _SurahPickerSheetState();
}

class _SurahPickerSheetState extends State<_SurahPickerSheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final surface = dark ? MushafPalette.navy : MushafPalette.cream;
    final tile = dark ? MushafPalette.darkTile : MushafPalette.creamTile;
    final ink = dark ? MushafPalette.ivory : MushafPalette.ink;
    final soft = dark ? MushafPalette.softDark : MushafPalette.softLight;
    final line = dark ? MushafPalette.lineDark : MushafPalette.lineLight;
    final accent = dark ? MushafPalette.gold : MushafPalette.goldDeep;

    final q = normalizeArabic(query);
    final filtered = widget.surahs
        .where(
          (s) =>
              q.isEmpty ||
              normalizeArabic(s.name).contains(q) ||
              s.number.toString() == q,
        )
        .toList();
    final media = MediaQuery.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Container(
              height: media.size.height * .8,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(top: BorderSide(color: line)),
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  top: false,
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: line,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            'اختر السورة',
                            style: TextStyle(
                              color: ink,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                        child: TextField(
                          onChanged: (v) => setState(() => query = v),
                          style: TextStyle(color: ink, fontFamily: 'Tajawal'),
                          decoration: InputDecoration(
                            hintText: 'ابحث عن سورة أو رقمها',
                            hintStyle: TextStyle(
                              color: soft,
                              fontFamily: 'Tajawal',
                            ),
                            prefixIcon: Icon(Icons.search, color: accent),
                            filled: true,
                            fillColor: tile,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: line),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: line),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: accent),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (q.isEmpty && widget.positions.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              'مواضع القراءة',
                              style: TextStyle(
                                color: accent,
                                fontWeight: FontWeight.w800,
                                fontFamily: 'Tajawal',
                              ),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 180),
                          child: ListView(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                            children: [
                              for (final pos in widget.positions)
                                ListTile(
                                  minTileHeight: 56,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  onTap: () => Navigator.pop(context, (
                                    surah: pos.surah,
                                    ayah: pos.ayah,
                                  )),
                                  leading: Icon(
                                    Icons.bookmark_rounded,
                                    color: accent,
                                  ),
                                  title: Text(
                                    pos.label,
                                    style: TextStyle(
                                      color: ink,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Tajawal',
                                    ),
                                  ),
                                  subtitle: pos.subtitle == null
                                      ? null
                                      : Text(
                                          pos.subtitle!,
                                          style: TextStyle(
                                            color: soft,
                                            fontFamily: 'Tajawal',
                                          ),
                                        ),
                                  trailing: Icon(
                                    Icons.chevron_left,
                                    color: accent,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Divider(
                          color: line,
                          height: 1,
                          indent: 20,
                          endIndent: 20,
                        ),
                        const SizedBox(height: 6),
                      ],
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                                child: Text(
                                  'لا توجد سورة مطابقة',
                                  style: TextStyle(
                                    color: soft,
                                    fontFamily: 'Tajawal',
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  4,
                                  12,
                                  20,
                                ),
                                itemCount: filtered.length,
                                separatorBuilder: (_, _) =>
                                    Divider(color: line, height: 1),
                                itemBuilder: (context, index) {
                                  final s = filtered[index];
                                  return ListTile(
                                    minTileHeight: 64,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    onTap: () => Navigator.pop(context, (
                                      surah: s.number,
                                      ayah: null,
                                    )),
                                    leading: Container(
                                      width: 44,
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: dark
                                            ? MushafPalette.teal
                                            : MushafPalette.sand,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '${s.number}',
                                        style: TextStyle(
                                          color: accent,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: 'Tajawal',
                                        ),
                                      ),
                                    ),
                                    title: Text(
                                      s.name,
                                      style: TextStyle(
                                        color: ink,
                                        fontWeight: FontWeight.w800,
                                        fontFamily: 'Amiri',
                                        fontSize: 19,
                                      ),
                                    ),
                                    subtitle: Text(
                                      '${s.revelation} • ${s.ayahCount} آية',
                                      style: TextStyle(
                                        color: soft,
                                        fontFamily: 'Tajawal',
                                      ),
                                    ),
                                    trailing: Icon(
                                      Icons.chevron_left,
                                      color: accent,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// تقليب صفحات سلس وهادئ حول محتوى حقيقي يمرر إليه.
/// يجب تمرير صفحات تحتوي نص المصحف الصحيح من مصدر المشروع، لا نصوصاً تجريبية.
class MushafFlipBook extends StatefulWidget {
  const MushafFlipBook({
    super.key,
    required this.pages,
    this.initialPage = 0,
    this.onPageChanged,
    this.reduceMotion,
    this.controller,
  });

  final List<Widget> pages;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  /// null = اتبع إعداد تقليل الحركة في التطبيق والنظام.
  final bool? reduceMotion;

  /// متحكم خارجي اختياري (مثلاً لمزامنة الصفحة مع آية التلاوة).
  /// ملكيته للمستدعي: لا يُتلف هنا.
  final PageController? controller;

  @override
  State<MushafFlipBook> createState() => _MushafFlipBookState();
}

class _MushafFlipBookState extends State<MushafFlipBook> {
  PageController? _ownController;
  PageController get _controller =>
      widget.controller ??
      (_ownController ??= PageController(
        initialPage: widget.initialPage
            .clamp(0, math.max(0, widget.pages.length - 1))
            .toInt(),
      ));
  double _page = 0;

  bool get _reduced => widget.reduceMotion ?? !MotionPrefs.enabled(context);

  @override
  void initState() {
    super.initState();
    _page = _controller.initialPage.toDouble();
  }

  @override
  void didUpdateWidget(covariant MushafFlipBook oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller &&
        widget.controller != null) {
      _page = widget.controller!.hasClients
          ? (widget.controller!.page ?? widget.controller!.initialPage)
                .toDouble()
          : widget.controller!.initialPage.toDouble();
    }
    // إن تقلّص عدد الصفحات (تغيّر حجم الخط) ابقَ داخل النطاق.
    final maxPage = math.max(0, widget.pages.length - 1);
    if (_page > maxPage) {
      _page = maxPage.toDouble();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToPage(maxPage);
        }
      });
    }
  }

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pages.isEmpty) {
      return const Center(child: Text('لا توجد صفحات متاحة'));
    }
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduced = _reduced;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.pages.length,
            onPageChanged: (index) {
              setState(() => _page = index.toDouble());
              widget.onPageChanged?.call(index);
            },
            itemBuilder: (context, index) {
              if (reduced) return widget.pages[index];
              return AnimatedBuilder(
                animation: _controller,
                child: widget.pages[index],
                builder: (context, child) {
                  final current = _controller.hasClients
                      ? (_controller.page ?? _page)
                      : _page;
                  final delta = (index - current).clamp(-1.0, 1.0);
                  // ميلان منظور خفيف جداً فقط، بلا ظلال أو تدرجات.
                  return Transform(
                    alignment: delta > 0
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0008)
                      ..rotateY(delta * .07),
                    child: child,
                  );
                },
              );
            },
          ),
          Positioned(
            bottom: 12,
            left: 12,
            right: 12,
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: dark
                        ? MushafPalette.darkTile
                        : MushafPalette.creamTile,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: dark
                          ? MushafPalette.lineDark
                          : MushafPalette.lineLight,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Text(
                      '${(_page.round() + 1)} / ${widget.pages.length}',
                      style: TextStyle(
                        color: dark ? MushafPalette.ivory : MushafPalette.ink,
                        fontSize: 12,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
