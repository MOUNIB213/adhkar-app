import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../quran_data.dart' show normalizeArabic;
import '../theme.dart' show MotionPrefs;

/// Palette مشتركة مع هوية Midnight Navy & Champagne.
abstract final class MushafPalette {
  static const navy = Color(0xFF172B3B);
  static const deep = Color(0xFF203D55);
  static const ivory = Color(0xFFF3EFE5);
  static const gold = Color(0xFFC7A66A);
  static const teal = Color(0xFF456F70);
  static const ink = Color(0xFF243444);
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

/// واجهة قسم المصحف: غلاف مصحف تفاعلي فوق حامل، مع خيارات الاستكمال
/// واختيار السورة والقارئ. لا تحتوي على آيات أو صوت مصطنع.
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
    with TickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  bool get _reduced => widget.reduceMotion ?? !MotionPrefs.enabled(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduced) {
      _float.stop();
      _glow.stop();
      _float.value = 0;
      _glow.value = 0.5;
    } else {
      if (!_float.isAnimating) _float.repeat(reverse: true);
      if (!_glow.isAnimating) _glow.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _glow.dispose();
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
    final size = MediaQuery.sizeOf(context);
    final canPop = Navigator.of(context).canPop();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: MushafPalette.gold.withValues(alpha: .45)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .28),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF203D55),
                        Color(0xFF101F30),
                        Color(0xFF091521),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -90,
                left: -70,
                child: _GlowOrb(controller: _glow, size: 250),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _StarFieldPainter()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (canPop) ...[
                          _roundIcon(
                            Icons.arrow_forward_ios_rounded,
                            () => Navigator.maybePop(context),
                          ),
                          const SizedBox(width: 12),
                        ],
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'المصحف الشريف',
                                style: TextStyle(
                                  color: MushafPalette.ivory,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                              Text(
                                'رفيق تلاوتك وقراءتك',
                                style: TextStyle(
                                  color: Color(0xFFC8D2DA),
                                  fontSize: 13,
                                  fontFamily: 'Tajawal',
                                ),
                              ),
                            ],
                          ),
                        ),
                        _roundIcon(Icons.tune_rounded, widget.onChooseReciter),
                      ],
                    ),
                    const SizedBox(height: 22),
                    AnimatedBuilder(
                      animation: Listenable.merge([_float, _glow]),
                      builder: (context, child) {
                        final dy = math.sin(_float.value * math.pi) * 8;
                        return Transform.translate(
                          offset: Offset(0, -dy),
                          child: child,
                        );
                      },
                      child: GestureDetector(
                        onTap: _showSurahPicker,
                        behavior: HitTestBehavior.opaque,
                        child: SizedBox(
                          height: math.min(size.width * .82, 330).toDouble(),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                bottom: 20,
                                left: 20,
                                right: 20,
                                child: Container(
                                  height: 30,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(18),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFFB48B4E),
                                        Color(0xFFE5CD91),
                                        Color(0xFF80602F),
                                      ],
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black45,
                                        blurRadius: 20,
                                        offset: Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 44,
                                left: 42,
                                right: 42,
                                child: Container(
                                  height: 17,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF6C5433),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              CustomPaint(
                                size: const Size(280, 280),
                                painter: _MushafCoverPainter(glow: _glow.value),
                              ),
                              const Positioned(
                                bottom: 4,
                                child: Text(
                                  'اضغط لفتح المصحف',
                                  style: TextStyle(
                                    color: MushafPalette.gold,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Tajawal',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.menu_book_rounded,
                            title: 'اختيار السورة',
                            subtitle: '114 سورة',
                            onTap: _showSurahPicker,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.record_voice_over_rounded,
                            title: 'القارئ الحالي',
                            subtitle: widget.currentReciterName,
                            onTap: widget.onChooseReciter,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (widget.currentSurah != null)
                      _ContinueTile(
                        surahName:
                            (widget.surahs
                                .where((s) => s.number == widget.currentSurah)
                                .isEmpty
                            ? 'متابعة القراءة'
                            : widget.surahs
                                  .firstWhere(
                                    (s) => s.number == widget.currentSurah,
                                  )
                                  .name),
                        onTap:
                            widget.onContinueReading ??
                            () => widget.onOpenSurah(widget.currentSurah!),
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'اقرأ بتدبّر، واستمع بخشوع',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFB7C5D1),
                        fontSize: 13,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundIcon(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white.withValues(alpha: .08),
    shape: const CircleBorder(side: BorderSide(color: Color(0x55C7A66A))),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, color: MushafPalette.gold, size: 20),
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF1C3449).withValues(alpha: .88),
    borderRadius: BorderRadius.circular(20),
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: MushafPalette.gold.withValues(alpha: .35)),
        ),
        child: Row(
          children: [
            Icon(icon, color: MushafPalette.gold, size: 25),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: MushafPalette.ivory,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Tajawal',
                    ),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        color: Color(0xFFC1CBD4),
                        fontSize: 11,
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
  );
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile({required this.surahName, required this.onTap});
  final String surahName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x22C7A66A),
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            const Icon(Icons.bookmark_added_rounded, color: MushafPalette.gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'متابعة من حيث توقفت',
                    style: TextStyle(
                      color: MushafPalette.ivory,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Tajawal',
                    ),
                  ),
                  Text(
                    'سورة $surahName',
                    style: const TextStyle(
                      color: Color(0xFFCCD5DC),
                      fontSize: 12,
                      fontFamily: 'Tajawal',
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: MushafPalette.gold),
          ],
        ),
      ),
    ),
  );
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
    final q = normalizeArabic(query);
    final filtered = widget.surahs
        .where(
          (s) =>
              q.isEmpty ||
              normalizeArabic(s.name).contains(q) ||
              s.number.toString() == q,
        )
        .toList();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: MediaQuery.sizeOf(context).height * .78,
        decoration: const BoxDecoration(
          color: MushafPalette.navy,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: MushafPalette.gold, width: 1)),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: MushafPalette.gold.withValues(alpha: .7),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'اختر السورة',
                  style: TextStyle(
                    color: MushafPalette.ivory,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    fontFamily: 'Tajawal',
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: TextField(
                  onChanged: (v) => setState(() => query = v),
                  style: const TextStyle(color: MushafPalette.ivory),
                  decoration: InputDecoration(
                    hintText: 'ابحث عن سورة أو رقمها',
                    hintStyle: const TextStyle(color: Color(0xFF9EADB9)),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: MushafPalette.gold,
                    ),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: .07),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (q.isEmpty && widget.positions.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 2, 18, 6),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'مواضع القراءة',
                      style: TextStyle(
                        color: MushafPalette.gold,
                        fontWeight: FontWeight.w800,
                        fontFamily: 'Tajawal',
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 168),
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    children: [
                      for (final pos in widget.positions)
                        ListTile(
                          dense: true,
                          onTap: () => Navigator.pop(context, (
                            surah: pos.surah,
                            ayah: pos.ayah,
                          )),
                          leading: const Icon(
                            Icons.bookmark_rounded,
                            color: MushafPalette.gold,
                          ),
                          title: Text(
                            pos.label,
                            style: const TextStyle(
                              color: MushafPalette.ivory,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Tajawal',
                            ),
                          ),
                          subtitle: pos.subtitle == null
                              ? null
                              : Text(
                                  pos.subtitle!,
                                  style: const TextStyle(
                                    color: Color(0xFFAFBEC9),
                                    fontFamily: 'Tajawal',
                                  ),
                                ),
                          trailing: const Icon(
                            Icons.chevron_left,
                            color: MushafPalette.gold,
                          ),
                        ),
                    ],
                  ),
                ),
                Divider(
                  color: Colors.white.withValues(alpha: .12),
                  height: 1,
                  indent: 18,
                  endIndent: 18,
                ),
                const SizedBox(height: 6),
              ],
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => Divider(
                    color: Colors.white.withValues(alpha: .08),
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final s = filtered[index];
                    return ListTile(
                      onTap: () =>
                          Navigator.pop(context, (surah: s.number, ayah: null)),
                      leading: CircleAvatar(
                        backgroundColor: MushafPalette.gold.withValues(
                          alpha: .13,
                        ),
                        child: Text(
                          '${s.number}',
                          style: const TextStyle(
                            color: MushafPalette.gold,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        s.name,
                        style: const TextStyle(
                          color: MushafPalette.ivory,
                          fontWeight: FontWeight.w800,
                          fontFamily: 'Amiri',
                          fontSize: 19,
                        ),
                      ),
                      subtitle: Text(
                        '${s.revelation} • ${s.ayahCount} آية',
                        style: const TextStyle(
                          color: Color(0xFFAFBEC9),
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_left,
                        color: MushafPalette.gold,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.controller, required this.size});
  final Animation<double> controller;
  final double size;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (_, _) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            MushafPalette.gold.withValues(alpha: .10 + controller.value * .08),
            MushafPalette.deep.withValues(alpha: 0),
          ],
        ),
      ),
    ),
  );
}

class _StarFieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x88F3EFE5);
    const points = <Offset>[
      Offset(.08, .08),
      Offset(.82, .1),
      Offset(.94, .27),
      Offset(.16, .39),
      Offset(.76, .52),
      Offset(.09, .67),
      Offset(.88, .79),
      Offset(.42, .91),
      Offset(.58, .23),
      Offset(.32, .17),
      Offset(.68, .88),
      Offset(.97, .58),
    ];
    for (final p in points) {
      canvas.drawCircle(
        Offset(p.dx * size.width, p.dy * size.height),
        1.1,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MushafCoverPainter extends CustomPainter {
  const _MushafCoverPainter({required this.glow});
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final book = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 188, height: 244),
      const Radius.circular(15),
    );
    canvas.save();
    canvas.translate(8, 7);
    canvas.rotate(-.075);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: .45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
    canvas.drawRRect(book.shift(const Offset(6, 9)), shadow);
    final cover = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF34516A), Color(0xFF172B3B), Color(0xFF0B1724)],
      ).createShader(book.outerRect);
    canvas.drawRRect(book, cover);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = MushafPalette.gold.withValues(alpha: .8);
    canvas.drawRRect(book.deflate(7), edge);
    canvas.drawRRect(
      book.deflate(13),
      edge
        ..strokeWidth = 0.7
        ..color = MushafPalette.gold.withValues(alpha: .48),
    );
    final path = Path()
      ..moveTo(center.dx, center.dy - 68)
      ..lineTo(center.dx + 47, center.dy)
      ..lineTo(center.dx, center.dy + 68)
      ..lineTo(center.dx - 47, center.dy)
      ..close();
    final ornament = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = MushafPalette.gold.withValues(alpha: .8 + glow * .15);
    canvas.drawPath(path, ornament);
    canvas.drawCircle(center, 24, ornament);
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'الْقُرْآنُ\nالْكَرِيمُ',
        style: TextStyle(
          color: MushafPalette.ivory,
          fontSize: 21,
          height: 1.45,
          fontFamily: 'Amiri',
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout(maxWidth: 130);
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2 - 2,
      ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MushafCoverPainter oldDelegate) =>
      oldDelegate.glow != glow;
}

/// قلب صفحات منظورياً مع ظلّ الورقة وحافتها.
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
            itemBuilder: (context, index) => AnimatedBuilder(
              animation: _controller,
              child: widget.pages[index],
              builder: (context, child) {
                final current = _controller.hasClients
                    ? (_controller.page ?? _page)
                    : _page;
                final delta = (index - current).clamp(-1.0, 1.0);
                final angle = _reduced ? 0.0 : delta * .16;
                return Transform(
                  alignment: delta > 0
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .0012)
                    ..rotateY(angle),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      child!,
                      if (!_reduced && delta.abs() > .02)
                        IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: delta > 0
                                    ? Alignment.centerLeft
                                    : Alignment.centerRight,
                                end: delta > 0
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                colors: [
                                  Colors.black.withValues(
                                    alpha: .20 * delta.abs(),
                                  ),
                                  Colors.transparent,
                                  Colors.white.withValues(
                                    alpha: .12 * delta.abs(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Positioned(
            bottom: 10,
            left: 12,
            right: 12,
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: MushafPalette.navy.withValues(alpha: .82),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: MushafPalette.gold.withValues(alpha: .5),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    child: Text(
                      '${(_page.round() + 1)} / ${widget.pages.length}',
                      style: const TextStyle(
                        color: MushafPalette.ivory,
                        fontSize: 12,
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
