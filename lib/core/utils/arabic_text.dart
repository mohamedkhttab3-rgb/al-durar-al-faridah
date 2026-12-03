/// أدوات معالجة النص العربي: البحث بدون تشكيل وتحويل الأرقام.
class ArabicText {
  ArabicText._();

  /// الحركات والتنوين والشدة والسكون والمدّ والعلامات القرآنية الصغيرة والتطويل.
  static final RegExp _marks = RegExp(
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640]',
  );
  static final RegExp _invisible = RegExp('[\u200B-\u200F\u202A-\u202E\u2066-\u2069\uFEFF]');
  static final RegExp _punctuation = RegExp(r'''[^\u0621-\u064A\u0660-\u0669\u0671a-zA-Z0-9\s]''');
  static final RegExp _spaces = RegExp(r'\s+');

  /// تطبيع النص للبحث:
  /// • إزالة التشكيل والعلامات القرآنية والتطويل
  /// • توحيد الهمزات (أ إ آ ٱ ← ا) و (ؤ ← و) و (ئ ← ي)
  /// • (ى ← ي) و (ة ← ه)
  /// • إزالة علامات الترقيم وتوحيد المسافات
  static String normalize(String input) {
    if (input.isEmpty) return input;
    var s = input.replaceAll(_invisible, '').replaceAll(_marks, '');
    s = s
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
    s = s.replaceAll(_punctuation, ' ');
    return s.replaceAll(_spaces, ' ').trim();
  }

  static const _arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

  /// 123 ← ١٢٣
  static String digits(Object number) {
    final buffer = StringBuffer();
    for (final ch in number.toString().split('')) {
      final d = int.tryParse(ch);
      buffer.write(d == null ? ch : _arabicDigits[d]);
    }
    return buffer.toString();
  }

  /// صياغة العدد مع المعدود بالعربية: ١ آية واحدة، ٢ آيتان، ٣–١٠ آيات، ١١+ آية.
  static String count(int n, {required String one, required String two, required String few, required String many}) {
    if (n == 1) return one;
    if (n == 2) return two;
    if (n >= 3 && n <= 10) return '${digits(n)} $few';
    return '${digits(n)} $many';
  }

  static String ayahs(int n) => count(n, one: 'آية واحدة', two: 'آيتان', few: 'آيات', many: 'آية');

  /// تبسيط النص اللاتيني للبحث: حروف صغيرة بلا علامات ولا فواصل (Al-Fātiḥah ← alfatihah).
  static String latinKey(String input) {
    const map = {
      'ā': 'a', 'á': 'a', 'à': 'a', 'â': 'a', 'ī': 'i', 'í': 'i', 'ū': 'u', 'ú': 'u',
      'ḥ': 'h', 'ṣ': 's', 'ḍ': 'd', 'ṭ': 't', 'ẓ': 'z', 'ḏ': 'dh', 'ṯ': 'th', 'ġ': 'gh', 'š': 'sh',
      // أسماء مدن بحروف لاتينية موسّعة (تركية، أوروبية، أفريقية…)
      'ş': 's', 'ç': 'c', 'ğ': 'g', 'ı': 'i', 'ö': 'o', 'ü': 'u', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'ñ': 'n', 'ß': 'ss', 'ø': 'o', 'å': 'a', 'ä': 'a', 'ã': 'a', 'ó': 'o', 'ô': 'o', 'ō': 'o', 'ń': 'n',
      'ł': 'l', 'ž': 'z', 'č': 'c', 'ř': 'r', 'ē': 'e', 'ǧ': 'g', 'ḩ': 'h', 'ẖ': 'h',
      'ì': 'i', 'î': 'i', 'ï': 'i', 'ò': 'o', 'ù': 'u', 'û': 'u', 'ý': 'y', 'ć': 'c', 'ś': 's', 'ź': 'z',
    };
    final b = StringBuffer();
    for (final ch in input.toLowerCase().split('')) {
      final m = map[ch];
      if (m != null) {
        b.write(m);
      } else if (RegExp(r'[a-z0-9]').hasMatch(ch)) {
        b.write(ch);
      }
    }
    return b.toString();
  }

  /// يحوّل الأرقام الهندية (٠-٩) إلى لاتينية: ٣٠٫٥ ← 30.5
  static String latinDigits(String input) {
    final b = StringBuffer();
    for (final ch in input.split('')) {
      final i = _arabicDigits.indexOf(ch);
      b.write(i >= 0 ? '$i' : (ch == '٫' ? '.' : ch));
    }
    return b.toString();
  }

  /// إزالة رقم الآية من آخر النص العثماني (يُستخدم لعرض البسملة كترويسة).
  static String stripTrailingAyahNumber(String text) =>
      text.replaceFirst(RegExp(r'\s*[٠-٩]+\s*$'), '');
}
