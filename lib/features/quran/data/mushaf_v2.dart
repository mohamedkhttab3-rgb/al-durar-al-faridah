import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/constants.dart';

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
/// مصحف المدينة بخطوط صفحاته المطبوعة (QCF V2 — مجمع الملك فهد): مطابق للمطبوع حرفاً بحرف.
/// الخطوط مضمّنة في التطبيق (تُجلب عند البناء بـ tools/fetch_qcf_fonts.sh) فلا تحميل ولا إنترنت.
const bool kUseQcfPageFonts = true;

/// خطوط صفحات مصحف المدينة (QCF V2 — مجمع الملك فهد).
///
/// لا تُضمَّن في تطبيق أندرويد (حجمها ~200 ميجا): يُنزَّل خط كل صفحة مرة واحدة عند أول فتح لها
/// (أو كلها دفعة واحدة) ويُحفظ في الجهاز للقراءة دون إنترنت. كل ملف يُتحقق منه بالبصمة SHA-256
/// المثبّتة في assets/data/qcf2_sha256.json قبل استعماله، فلا يُعرض إلا الخط الأصلي حرفاً بحرف.
/// في نسخة الويب الخطوط مضمّنة.
class QcfFonts {
  QcfFonts._();

  static final Map<int, Future<bool>> _loading = {};
  static final Set<int> _loaded = {};

  /// المصدر (مثبّت على نسخة محددة) ثم نسخة احتياطية على صفحة التطبيق.
  static const _mirrors = [
    'https://raw.githubusercontent.com/nuqayah/qpc-fonts/8a4f39d563ea69c994416a1692827e38156c548d/mushaf-v2/',
    'https://mohamedkhttab3-rgb.github.io/al-durar-al-faridah/app/assets/assets/fonts/qcf2/',
  ];

  static String family(int page) => 'QCF2_${page.toString().padLeft(3, '0')}';
  static String fileName(int page) => 'QCF2${page.toString().padLeft(3, '0')}.ttf';
  static String path(int page) => 'assets/fonts/qcf2/${fileName(page)}';

  static bool isLoaded(int page) => _loaded.contains(page);

  // ───────────── البصمات ─────────────

  static List<(String, int)>? _manifest;
  static int totalBytes = 0;

  static Future<List<(String, int)>> manifest() async {
    if (_manifest != null) return _manifest!;
    final raw = jsonDecode(await rootBundle.loadString(DataAssets.qcfHashes)) as Map<String, dynamic>;
    totalBytes = (raw['total'] as num).toInt();
    return _manifest = [
      for (final e in raw['pages'] as List) ((e as List)[0] as String, (e[1] as num).toInt()),
    ];
  }

  static Future<bool> _verify(int page, Uint8List bytes) async {
    final m = (await manifest())[page - 1];
    return bytes.length == m.$2 && sha256.convert(bytes).toString() == m.$1;
  }

  // ───────────── المضمّن / المحفوظ / التنزيل ─────────────

  static bool? _bundledAvailable;

  static Future<Uint8List?> _bundled(int page) async {
    if (_bundledAvailable == false) return null;
    try {
      final d = await rootBundle.load(path(page));
      _bundledAvailable = true;
      return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    } catch (_) {
      _bundledAvailable = false;
      return null;
    }
  }

  static Directory? _dirCache;

  static Future<Directory> _dir() async {
    if (_dirCache != null) return _dirCache!;
    final d = Directory('${(await getApplicationSupportDirectory()).path}/qcf2');
    if (!d.existsSync()) d.createSync(recursive: true);
    return _dirCache = d;
  }

  static Future<File> _file(int page) async => File('${(await _dir()).path}/${fileName(page)}');

  /// هل خط الصفحة محفوظ في الجهاز (فحص سريع بالحجم)؟
  static Future<bool> isSaved(int page) async {
    if (kIsWeb) return true;
    final f = await _file(page);
    return f.existsSync() && f.lengthSync() == (await manifest())[page - 1].$2;
  }

  static Future<Uint8List?> _saved(int page) async {
    if (kIsWeb) return null;
    final f = await _file(page);
    if (!f.existsSync()) return null;
    final b = await f.readAsBytes();
    if (await _verify(page, b)) return b;
    try {
      f.deleteSync(); // ملف تالف أو ناقص
    } catch (_) {}
    return null;
  }

  static DateTime _offlineUntil = DateTime(2000);

  /// ينزّل خط الصفحة ويتحقق منه ويحفظه. يعيد البايتات أو null.
  static Future<Uint8List?> download(int page) async {
    if (kIsWeb) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      for (final base in _mirrors) {
        try {
          final req = await client.getUrl(Uri.parse('$base${fileName(page)}'));
          final res = await req.close().timeout(const Duration(seconds: 40));
          if (res.statusCode != 200) {
            await res.drain<void>();
            continue;
          }
          final bytes = (await res
                  .fold<BytesBuilder>(BytesBuilder(copy: false), (b, d) => b..add(d))
                  .timeout(const Duration(seconds: 60)))
              .takeBytes();
          if (!await _verify(page, bytes)) continue; // لا يُقبل إلا الملف الأصلي
          final f = await _file(page);
          final tmp = File('${f.path}.part');
          await tmp.writeAsBytes(bytes, flush: true);
          await tmp.rename(f.path);
          return bytes;
        } catch (_) {}
      }
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> ensure(int page) {
    final f = _loading[page] ??= _ensure(page);
    f.then((ok) {
      if (!ok) _loading.remove(page); // يُعاد المحاولة لاحقاً
    });
    return f;
  }

  static Future<bool> _ensure(int page) async {
    try {
      var bytes = await _bundled(page) ?? await _saved(page);
      if (bytes == null && !kIsWeb && DateTime.now().isAfter(_offlineUntil)) {
        bytes = await download(page);
        // لا اتصال: لا نعيد المحاولة مع كل صفحة لمدة قصيرة حتى لا يتأخر العرض
        if (bytes == null) _offlineUntil = DateTime.now().add(const Duration(seconds: 20));
      }
      if (bytes == null) return false;
      final loader = FontLoader(family(page))..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
      _loaded.add(page);
      return true;
    } catch (e) {
      debugPrint('QcfFonts.ensure($page): $e');
      return false;
    }
  }

  static void retryNow() => _offlineUntil = DateTime(2000);
}

/// تنزيل خطوط المصحف كاملة للقراءة دون إنترنت (مع شريط تقدّم).
class QcfDownloader extends ChangeNotifier {
  QcfDownloader._();
  static final QcfDownloader instance = QcfDownloader._();

  static const pages = 604;
  int saved = 0;
  bool running = false;
  bool failed = false;
  bool _checked = false;
  bool _cancel = false;

  bool get complete => saved >= pages;
  double get progress => saved / pages;

  /// يحسب عدد الصفحات المحفوظة (مرة عند الحاجة).
  Future<void> check() async {
    if (kIsWeb || _checked) return;
    _checked = true;
    var n = 0;
    for (var p = 1; p <= pages; p++) {
      if (await QcfFonts.isSaved(p)) n++;
    }
    saved = n;
    notifyListeners();
  }

  Future<void> start() async {
    if (running || kIsWeb) return;
    running = true;
    failed = false;
    _cancel = false;
    notifyListeners();
    final missing = <int>[];
    for (var p = 1; p <= pages; p++) {
      if (!await QcfFonts.isSaved(p)) missing.add(p);
    }
    saved = pages - missing.length;
    notifyListeners();
    var next = 0, errors = 0;
    Future<void> worker() async {
      while (!_cancel && next < missing.length) {
        final p = missing[next++];
        if (await QcfFonts.download(p) != null) {
          saved++;
        } else if (++errors > 15) {
          failed = true;
          _cancel = true;
        }
        notifyListeners();
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
    running = false;
    if (!complete && !_cancel) failed = true;
    notifyListeners();
  }

  void cancel() => _cancel = true;
}
