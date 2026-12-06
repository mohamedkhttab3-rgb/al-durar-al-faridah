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

  // ───────────── مطابقة الأسماء بالنطق (عربي ↔ لاتيني) ─────────────
  // لأسماء المدن المكتوبة بالإنجليزية فقط: «الخرج» تطابق «Al Kharj» و«الرياض» تطابق «Riyadh».
  // كل اسم يُحوَّل إلى هيكل من مجموعات الحروف الساكنة (دون حروف العلة وأداة التعريف).

  static const _arSkel = {
    'ب': 'B', 'ت': 'T', 'ط': 'T', 'ث': 'T', 'ج': 'J', 'ح': 'H', 'ه': 'H', 'خ': 'K', 'ق': 'K', 'ك': 'K',
    'د': 'D', 'ض': 'D', 'ذ': 'D', 'ز': 'D', 'ظ': 'D', 'ر': 'R', 'س': 'S', 'ص': 'S', 'ش': 'X', 'غ': 'G',
    'ف': 'F', 'ل': 'L', 'م': 'M', 'ن': 'N',
  };

  static String _collapse(String k) {
    final b = StringBuffer();
    for (var i = 0; i < k.length; i++) {
      if (i == 0 || k[i] != k[i - 1]) b.write(k[i]);
    }
    return b.toString();
  }

  /// هيكل النطق لاسم عربي أو لاتيني (كلمات مفصولة بمسافة).
  static final RegExp _wordSep = RegExp(r"[\s\-‐’‘'`,./]+");

  static String skeleton(String input) {
    if (input.isEmpty) return '';
    final isArabic = RegExp('[ء-ي]').hasMatch(input);
    final words = <String>[];
    if (isArabic) {
      for (var w in normalize(input).split(' ')) {
        if (w.startsWith('ال') && w.length > 3) w = w.substring(2);
        if (w.endsWith('ه') && w.length > 2) w = w.substring(0, w.length - 1); // التاء المربوطة
        final k = StringBuffer();
        for (final ch in w.split('')) {
          k.write(_arSkel[ch] ?? '');
        }
        if (k.isNotEmpty) words.add(_collapse(k.toString()));
      }
    } else {
      const articles = {'al', 'el', 'ad', 'ar', 'as', 'at', 'az', 'an', 'ash', 'adh', 'ath', 'aş', 'ez', 'es', 'er'};
      for (var w in input.split(_wordSep).map(latinKey)) {
        w = w.replaceAll(RegExp(r'[0-9]'), '');
        if (w.isEmpty || articles.contains(w)) continue;
        if (w.startsWith('al') && w.length > 4 && !'aeiou'.contains(w[2])) w = w.substring(2); // Alkharj
        w = w
            .replaceAll('kh', 'K')
            .replaceAll('sh', 'X')
            .replaceAll('ch', 'X')
            .replaceAll('th', 'T')
            .replaceAll('dh', 'D')
            .replaceAll('gh', 'G');
        if (w.length > 2 && w.endsWith('h') && 'aeiou'.contains(w[w.length - 2])) w = w.substring(0, w.length - 1);
        const m = {
          'b': 'B', 'p': 'B', 't': 'T', 'j': 'J', 'g': 'J', 'h': 'H', 'k': 'K', 'q': 'K', 'c': 'K', 'd': 'D',
          'z': 'D', 'r': 'R', 's': 'S', 'x': 'KS', 'f': 'F', 'v': 'F', 'l': 'L', 'm': 'M', 'n': 'N',
        };
        final k = StringBuffer();
        for (final ch in w.split('')) {
          k.write(m[ch] ?? (ch.toUpperCase() == ch && ch.toLowerCase() != ch ? ch : ''));
        }
        if (k.isNotEmpty) words.add(_collapse(k.toString()));
      }
    }
    return words.join(' ');
  }
}
