// بيانات السور الـ114 منقولة من Mini App بوت الأذكار (SURAHS).

class SurahMeta {
  const SurahMeta(this.number, this.name, this.ayahCount, this.revelation);
  final int number;
  final String name;
  final int ayahCount;
  final String revelation; // مكية / مدنية
}

const List<SurahMeta> surahs = [
  SurahMeta(1, 'الفاتحة', 7, 'مكية'),
  SurahMeta(2, 'البقرة', 286, 'مدنية'),
  SurahMeta(3, 'آل عمران', 200, 'مدنية'),
  SurahMeta(4, 'النساء', 176, 'مدنية'),
  SurahMeta(5, 'المائدة', 120, 'مدنية'),
  SurahMeta(6, 'الأنعام', 165, 'مكية'),
  SurahMeta(7, 'الأعراف', 206, 'مكية'),
  SurahMeta(8, 'الأنفال', 75, 'مدنية'),
  SurahMeta(9, 'التوبة', 129, 'مدنية'),
  SurahMeta(10, 'يونس', 109, 'مكية'),
  SurahMeta(11, 'هود', 123, 'مكية'),
  SurahMeta(12, 'يوسف', 111, 'مكية'),
  SurahMeta(13, 'الرعد', 43, 'مدنية'),
  SurahMeta(14, 'إبراهيم', 52, 'مكية'),
  SurahMeta(15, 'الحجر', 99, 'مكية'),
  SurahMeta(16, 'النحل', 128, 'مكية'),
  SurahMeta(17, 'الإسراء', 111, 'مكية'),
  SurahMeta(18, 'الكهف', 110, 'مكية'),
  SurahMeta(19, 'مريم', 98, 'مكية'),
  SurahMeta(20, 'طه', 135, 'مكية'),
  SurahMeta(21, 'الأنبياء', 112, 'مكية'),
  SurahMeta(22, 'الحج', 78, 'مدنية'),
  SurahMeta(23, 'المؤمنون', 118, 'مكية'),
  SurahMeta(24, 'النور', 64, 'مدنية'),
  SurahMeta(25, 'الفرقان', 77, 'مكية'),
  SurahMeta(26, 'الشعراء', 227, 'مكية'),
  SurahMeta(27, 'النمل', 93, 'مكية'),
  SurahMeta(28, 'القصص', 88, 'مكية'),
  SurahMeta(29, 'العنكبوت', 69, 'مكية'),
  SurahMeta(30, 'الروم', 60, 'مكية'),
  SurahMeta(31, 'لقمان', 34, 'مكية'),
  SurahMeta(32, 'السجدة', 30, 'مكية'),
  SurahMeta(33, 'الأحزاب', 73, 'مدنية'),
  SurahMeta(34, 'سبأ', 54, 'مكية'),
  SurahMeta(35, 'فاطر', 45, 'مكية'),
  SurahMeta(36, 'يس', 83, 'مكية'),
  SurahMeta(37, 'الصافات', 182, 'مكية'),
  SurahMeta(38, 'ص', 88, 'مكية'),
  SurahMeta(39, 'الزمر', 75, 'مكية'),
  SurahMeta(40, 'غافر', 85, 'مكية'),
  SurahMeta(41, 'فصلت', 54, 'مكية'),
  SurahMeta(42, 'الشورى', 53, 'مكية'),
  SurahMeta(43, 'الزخرف', 89, 'مكية'),
  SurahMeta(44, 'الدخان', 59, 'مكية'),
  SurahMeta(45, 'الجاثية', 37, 'مكية'),
  SurahMeta(46, 'الأحقاف', 35, 'مكية'),
  SurahMeta(47, 'محمد', 38, 'مدنية'),
  SurahMeta(48, 'الفتح', 29, 'مدنية'),
  SurahMeta(49, 'الحجرات', 18, 'مدنية'),
  SurahMeta(50, 'ق', 45, 'مكية'),
  SurahMeta(51, 'الذاريات', 60, 'مكية'),
  SurahMeta(52, 'الطور', 49, 'مكية'),
  SurahMeta(53, 'النجم', 62, 'مكية'),
  SurahMeta(54, 'القمر', 55, 'مكية'),
  SurahMeta(55, 'الرحمن', 78, 'مدنية'),
  SurahMeta(56, 'الواقعة', 96, 'مكية'),
  SurahMeta(57, 'الحديد', 29, 'مدنية'),
  SurahMeta(58, 'المجادلة', 22, 'مدنية'),
  SurahMeta(59, 'الحشر', 24, 'مدنية'),
  SurahMeta(60, 'الممتحنة', 13, 'مدنية'),
  SurahMeta(61, 'الصف', 14, 'مدنية'),
  SurahMeta(62, 'الجمعة', 11, 'مدنية'),
  SurahMeta(63, 'المنافقون', 11, 'مدنية'),
  SurahMeta(64, 'التغابن', 18, 'مدنية'),
  SurahMeta(65, 'الطلاق', 12, 'مدنية'),
  SurahMeta(66, 'التحريم', 12, 'مدنية'),
  SurahMeta(67, 'الملك', 30, 'مكية'),
  SurahMeta(68, 'القلم', 52, 'مكية'),
  SurahMeta(69, 'الحاقة', 52, 'مكية'),
  SurahMeta(70, 'المعارج', 44, 'مكية'),
  SurahMeta(71, 'نوح', 28, 'مكية'),
  SurahMeta(72, 'الجن', 28, 'مكية'),
  SurahMeta(73, 'المزمل', 20, 'مكية'),
  SurahMeta(74, 'المدثر', 56, 'مكية'),
  SurahMeta(75, 'القيامة', 40, 'مكية'),
  SurahMeta(76, 'الإنسان', 31, 'مدنية'),
  SurahMeta(77, 'المرسلات', 50, 'مكية'),
  SurahMeta(78, 'النبأ', 40, 'مكية'),
  SurahMeta(79, 'النازعات', 46, 'مكية'),
  SurahMeta(80, 'عبس', 42, 'مكية'),
  SurahMeta(81, 'التكوير', 29, 'مكية'),
  SurahMeta(82, 'الانفطار', 19, 'مكية'),
  SurahMeta(83, 'المطففين', 36, 'مكية'),
  SurahMeta(84, 'الانشقاق', 25, 'مكية'),
  SurahMeta(85, 'البروج', 22, 'مكية'),
  SurahMeta(86, 'الطارق', 17, 'مكية'),
  SurahMeta(87, 'الأعلى', 19, 'مكية'),
  SurahMeta(88, 'الغاشية', 26, 'مكية'),
  SurahMeta(89, 'الفجر', 30, 'مكية'),
  SurahMeta(90, 'البلد', 20, 'مكية'),
  SurahMeta(91, 'الشمس', 15, 'مكية'),
  SurahMeta(92, 'الليل', 21, 'مكية'),
  SurahMeta(93, 'الضحى', 11, 'مكية'),
  SurahMeta(94, 'الشرح', 8, 'مكية'),
  SurahMeta(95, 'التين', 8, 'مكية'),
  SurahMeta(96, 'العلق', 19, 'مكية'),
  SurahMeta(97, 'القدر', 5, 'مكية'),
  SurahMeta(98, 'البينة', 8, 'مدنية'),
  SurahMeta(99, 'الزلزلة', 8, 'مدنية'),
  SurahMeta(100, 'العاديات', 11, 'مكية'),
  SurahMeta(101, 'القارعة', 11, 'مكية'),
  SurahMeta(102, 'التكاثر', 8, 'مكية'),
  SurahMeta(103, 'العصر', 3, 'مكية'),
  SurahMeta(104, 'الهمزة', 9, 'مكية'),
  SurahMeta(105, 'الفيل', 5, 'مكية'),
  SurahMeta(106, 'قريش', 4, 'مكية'),
  SurahMeta(107, 'الماعون', 7, 'مكية'),
  SurahMeta(108, 'الكوثر', 3, 'مكية'),
  SurahMeta(109, 'الكافرون', 6, 'مكية'),
  SurahMeta(110, 'النصر', 3, 'مدنية'),
  SurahMeta(111, 'المسد', 5, 'مكية'),
  SurahMeta(112, 'الإخلاص', 4, 'مكية'),
  SurahMeta(113, 'الفلق', 5, 'مكية'),
  SurahMeta(114, 'الناس', 6, 'مكية'),
];

/// تطبيع عربي للبحث (منقول من normalizeArabic في الـMini App).
String normalizeArabic(String input) {
  var s = input.toLowerCase();
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  s = s.replaceAllMapped(
    RegExp(r'[٠-٩]'),
    (m) => '${arabicDigits.indexOf(m.group(0)!)}',
  );
  s = s.replaceAll(RegExp(r'[ً-ٰٟـۖ-ۭ]'), '');
  s = s.replaceAll(RegExp(r'[إأآٱ]'), 'ا');
  s = s.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
  s = s.replaceAll('ؤ', 'و').replaceAll('ئ', 'ي');
  return s.trim();
}

List<SurahMeta> searchSurahs(String query) {
  final q = normalizeArabic(query);
  if (q.isEmpty) return surahs;
  return surahs
      .where(
        (s) => normalizeArabic(s.name).contains(q) || s.number.toString() == q,
      )
      .toList();
}
