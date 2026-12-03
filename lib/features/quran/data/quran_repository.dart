import 'package:flutter/foundation.dart';

import '../../../core/constants.dart';
import '../../../core/data/load_status.dart';
import '../../../core/services/storage.dart';
import '../../../core/utils/arabic_text.dart';
import 'mushaf_models.dart';
import 'quran_models.dart';

class QuranRepository extends ChangeNotifier {
  LoadStatus status = LoadStatus.loading;
  String? error;
  List<Surah> surahs = const [];

  /// صفحات المصحف الـ 604 بتوزيع الأسطر كما في مصحف المدينة المطبوع.
  List<MushafPage> mushafPages = const [];
  final Map<int, int> _juzByPage = {};

  Future<void> load() async {
    try {
      final result = await loadAssetInBackground(DataAssets.quran, parseQuran);
      surahs = result ?? const [];
      _juzByPage.clear();
      for (final s in surahs) {
        for (final a in s.ayahs) {
          _juzByPage.putIfAbsent(a.page, () => a.juz);
        }
      }
      mushafPages = await loadAssetInBackground(DataAssets.mushafPages, parseMushaf) ?? const [];
      status = surahs.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      status = LoadStatus.error;
      error = e.toString();
    }
    notifyListeners();
  }

  Surah? surah(int number) =>
      (number >= 1 && number <= surahs.length) ? surahs[number - 1] : null;

  // ───────────── التفسير الميسر (يُحمَّل عند أول طلب) ─────────────
  List<List<String>>? _tafsir;
  Future<List<List<String>>>? _tafsirLoading;

  static List<List<String>> _parseTafsir(String raw) {
    final decoded = jsonDecodeTolerant(raw);
    final list = decoded is Map ? decoded['surahs'] : decoded;
    if (list is! List) return const [];
    return [
      for (final s in list) List<String>.unmodifiable((s as List).map((e) => e.toString())),
    ];
  }

  Future<List<List<String>>> loadTafsir() {
    final ready = _tafsir;
    if (ready != null) return Future.value(ready);
    return _tafsirLoading ??= loadAssetInBackground(DataAssets.tafsir, _parseTafsir).then((v) {
      _tafsir = v ?? const [];
      return _tafsir!;
    });
  }

  /// تفسير آية (null إن لم يُحمَّل أو لم يوجد).
  String? tafsirOf(int surah, int ayah) {
    final t = _tafsir;
    if (t == null || surah < 1 || surah > t.length) return null;
    final list = t[surah - 1];
    if (ayah < 1 || ayah > list.length) return null;
    return list[ayah - 1];
  }

  /// مدى الآيات التي يشترك فيها التفسير نفسه (التفسير الميسر يجمع أحياناً آيتين أو أكثر).
  (int, int) tafsirRange(int surah, int ayah) {
    final text = tafsirOf(surah, ayah);
    if (text == null) return (ayah, ayah);
    var from = ayah;
    var to = ayah;
    while (from > 1 && tafsirOf(surah, from - 1) == text) {
      from--;
    }
    while (tafsirOf(surah, to + 1) == text) {
      to++;
    }
    return (from, to);
  }

  /// رقم الجزء للصفحة (1–604).
  int juzOfPage(int page) => _juzByPage[page] ?? 1;

  /// الآية (سورة + رقم) أو null.
  Ayah? ayah(int surah, int number) {
    final s = this.surah(surah);
    if (s == null || number < 1 || number > s.ayahCount) return null;
    return s.ayahs[number - 1];
  }

  int get totalAyahs => surahs.fold(0, (sum, s) => sum + s.ayahCount);

  /// البسملة (آية الفاتحة الأولى دون رقمها) لعرضها في رأس كل سورة عدا التوبة.
  String? get basmala {
    final fatiha = surah(1);
    if (fatiha == null || fatiha.ayahs.isEmpty) return null;
    return ArabicText.stripTrailingAyahNumber(fatiha.ayahs.first.text);
  }

  bool showsBasmalaHeader(Surah s) => s.number != 1 && s.number != 9;

  // ───────────── البحث ─────────────

  /// بحث في النص الإملائي بعد التطبيع (بلا تشكيل، همزات موحّدة، التاء المربوطة = هاء).
  List<Ayah> search(String query, {int limit = 300}) {
    final q = ArabicText.normalize(query);
    if (q.length < 2) return const [];
    final results = <Ayah>[];
    for (final s in surahs) {
      for (final a in s.ayahs) {
        if (a.searchText.contains(q)) {
          results.add(a);
          if (results.length >= limit) return results;
        }
      }
    }
    return results;
  }

  // ───────────── آخر موضع قراءة + العلامة المرجعية ─────────────

  QuranPosition? get lastRead => _read(StorageKeys.quranLastSurah, StorageKeys.quranLastAyah);
  QuranPosition? get bookmark => _read(StorageKeys.quranMarkSurah, StorageKeys.quranMarkAyah);

  QuranPosition? _read(String surahKey, String ayahKey) {
    final s = Storage.getInt(surahKey, 0);
    if (s < 1 || s > 114) return null;
    return QuranPosition(s, Storage.getInt(ayahKey, 1));
  }

  /// يُحفظ تلقائياً أثناء التمرير في شاشة القراءة.
  Future<void> saveLastRead(int surah, int ayah) async {
    final current = lastRead;
    if (current?.surah == surah && current?.ayah == ayah) return;
    await Storage.put(StorageKeys.quranLastSurah, surah);
    await Storage.put(StorageKeys.quranLastAyah, ayah);
    notifyListeners();
  }

  /// علامة مرجعية يضعها المستخدم يدوياً على آية.
  Future<void> setBookmark(int surah, int ayah) async {
    await Storage.put(StorageKeys.quranMarkSurah, surah);
    await Storage.put(StorageKeys.quranMarkAyah, ayah);
    notifyListeners();
  }

  Future<void> clearBookmark() async {
    await Storage.remove(StorageKeys.quranMarkSurah);
    await Storage.remove(StorageKeys.quranMarkAyah);
    notifyListeners();
  }
}
