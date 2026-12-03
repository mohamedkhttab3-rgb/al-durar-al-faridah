import 'package:flutter/services.dart';

import '../../../core/data/load_status.dart';

/// كلمة في مصحف المدينة (QCF V2): رمزها في خط صفحتها، وآيتها، وهل تُلوَّن بالأحمر.
class V2Word {
  const V2Word(this.code, this.surah, this.ayah, this.red);

  /// رمز الكلمة (وقد يليه بعد مسافة رمز رقم الآية).
  final String code;
  final int surah;
  final int ayah;

  /// لفظ الجلالة، أو «الرحمن/الرحيم»، أو لفظ «الرب» المراد به الله تعالى.
  final bool red;
}

enum V2LineKind { text, surahHeader, basmala }

class V2Line {
  const V2Line(this.kind, this.surah, this.words);

  final V2LineKind kind;
  final int surah;
  final List<V2Word> words;
}

/// صفحات مصحف المدينة (طبعة 1421هـ) كما في assets/data/mushaf_v2.json.
class MushafV2 {
  MushafV2({required this.basmala, required this.pages, required this.ayahPages});

  /// رموز البسملة بخط الصفحة الأولى.
  final String basmala;
  final List<List<V2Line>> pages;

  /// [سورة-1][آية-1] ← رقم الصفحة.
  final List<List<int>> ayahPages;

  int pageOf(int surah, int ayah) {
    if (surah < 1 || surah > ayahPages.length) return 1;
    final list = ayahPages[surah - 1];
    if (ayah < 1 || ayah > list.length) return list.isEmpty ? 1 : list.first;
    return list[ayah - 1];
  }

  V2Word? firstWord(int page) {
    if (page < 1 || page > pages.length) return null;
    for (final l in pages[page - 1]) {
      if (l.kind == V2LineKind.text && l.words.isNotEmpty) return l.words.first;
    }
    return null;
  }

  List<int> surahsOn(int page) {
    final out = <int>[];
    void add(int s) {
      if (s > 0 && (out.isEmpty || out.last != s)) out.add(s);
    }

    if (page < 1 || page > pages.length) return out;
    for (final l in pages[page - 1]) {
      if (l.kind == V2LineKind.text) {
        for (final w in l.words) {
          add(w.surah);
        }
      } else if (l.kind == V2LineKind.surahHeader) {
        add(l.surah);
      }
    }
    return out;
  }
}

/// يحلل mushaf_v2.json (الناتج من tools/build_mushaf_v2.py). يُستدعى داخل Isolate.
MushafV2? parseMushafV2(String raw) {
  final d = jsonDecodeTolerant(raw);
  if (d is! Map) return null;
  final pages = <List<V2Line>>[];
  for (final page in (d['pages'] as List? ?? const [])) {
    final lines = <V2Line>[];
    var lastHeader = 0;
    for (final line in page as List) {
      final l = line as List;
      if (l.isNotEmpty && l.first == 'H') {
        lastHeader = asInt(l[1]);
        lines.add(V2Line(V2LineKind.surahHeader, lastHeader, const []));
      } else if (l.isNotEmpty && l.first == 'B') {
        lines.add(V2Line(V2LineKind.basmala, lastHeader, const []));
      } else {
        lines.add(V2Line(V2LineKind.text, 0, [
          for (final w in l)
            V2Word((w as List)[0].toString(), asInt(w[1]), asInt(w[2]), asInt(w[3]) == 1),
        ]));
      }
    }
    pages.add(List.unmodifiable(lines));
  }
  if (pages.length != 604) return null;
  return MushafV2(
    basmala: asString(d['basmala']),
    pages: List.unmodifiable(pages),
    ayahPages: [
      for (final s in (d['ayahPages'] as List? ?? const [])) [for (final p in s as List) asInt(p)],
    ],
  );
}

/// تحميل خطوط صفحات المصحف (QCF V2 من مجمع الملك فهد) عند الحاجة.
/// تُضاف الخطوط أثناء البناء في assets/fonts/qcf2/ (انظر .github/workflows/build.yml).
class QcfFonts {
  QcfFonts._();

  static final Map<int, Future<bool>> _loading = {};
  static final Set<int> _loaded = {};

  static String family(int page) => 'QCF2_${page.toString().padLeft(3, '0')}';
  static String path(int page) => 'assets/fonts/qcf2/QCF2${page.toString().padLeft(3, '0')}.ttf';

  /// هل خطوط الصفحات مضمّنة في هذه النسخة؟
  static Future<bool> available() async {
    try {
      final data = await rootBundle.load(path(1));
      return data.lengthInBytes > 1000;
    } catch (_) {
      return false;
    }
  }

  static bool isLoaded(int page) => _loaded.contains(page);

  static Future<bool> ensure(int page) {
    return _loading[page] ??= () async {
      try {
        final loader = FontLoader(family(page))..addFont(rootBundle.load(path(page)));
        await loader.load();
        _loaded.add(page);
        return true;
      } catch (_) {
        return false;
      }
    }();
  }
}
