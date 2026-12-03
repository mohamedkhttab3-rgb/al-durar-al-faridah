import '../../../core/data/load_status.dart';
import '../../../core/utils/arabic_text.dart';

class Ayah {
  const Ayah({
    required this.surah,
    required this.number,
    required this.text,
    required this.searchText,
    required this.page,
    required this.juz,
  });

  final int surah;
  final int number;

  /// النص العثماني كما في ملف مجمع الملك فهد (ينتهي برقم الآية الذي يرسمه الخط كزخرفة).
  final String text;

  /// النص الإملائي بعد التطبيع — للبحث فقط.
  final String searchText;

  final int page;
  final int juz;
}

class Surah {
  const Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.isMeccan,
    required this.ayahs,
  });

  final int number;
  final String name;
  final String englishName;
  final bool isMeccan;
  final List<Ayah> ayahs;

  int get ayahCount => ayahs.length;
  int get startPage => ayahs.isEmpty ? 0 : ayahs.first.page;

  /// اسم السورة حسب لغة الواجهة (العربي، أو النطق اللاتيني من بيانات المجمع).
  String displayName(bool isAr) => isAr || englishName.isEmpty ? name : englishName;

  /// مفتاح بحث لاتيني بلا علامات (Al-Fātiḥah ← alfatihah).
  String get latinKey => ArabicText.latinKey(englishName);
}

/// موضع في المصحف (سورة + آية).
class QuranPosition {
  const QuranPosition(this.surah, this.ayah);
  final int surah;
  final int ayah;
}

/// يحلل quran.json (الناتج من tools/build_quran.py). يُستدعى داخل Isolate.
List<Surah> parseQuran(String raw) {
  final decoded = jsonDecodeTolerant(raw);
  final list = decoded is Map ? decoded['surahs'] : decoded;
  if (list is! List) return const [];

  final surahs = <Surah>[];
  for (final s in list.whereType<Map>()) {
    final number = asInt(s['n'] ?? s['number'] ?? s['id']);
    final type = asString(s['type']).toLowerCase();
    final ayahs = <Ayah>[];
    for (final a in (s['ayahs'] ?? s['verses'] ?? const []) as List) {
      if (a is! Map) continue;
      final text = asString(a['t'] ?? a['text']);
      final plain = asString(a['s'] ?? a['text_plain'] ?? a['t'] ?? a['text']);
      // فهرس بحث ثانٍ (رسم تنزيل الإملائي) حتى تُوجد الكلمة بالرسمين: السموات/السماوات
      final alt = asString(a['s2']);
      ayahs.add(Ayah(
        surah: number,
        number: asInt(a['n'] ?? a['number'] ?? a['id']),
        text: text,
        searchText: alt.isEmpty
            ? ArabicText.normalize(plain)
            : '${ArabicText.normalize(plain)} | ${ArabicText.normalize(alt)}',
        page: asInt(a['p'] ?? a['page']),
        juz: asInt(a['j'] ?? a['juz']),
      ));
    }
    ayahs.sort((a, b) => a.number.compareTo(b.number));
    surahs.add(Surah(
      number: number,
      name: asString(s['name']),
      englishName: asString(s['en']),
      isMeccan: !(type.contains('med') || type.contains('مدن')),
      ayahs: List.unmodifiable(ayahs),
    ));
  }
  surahs.sort((a, b) => a.number.compareTo(b.number));
  return List.unmodifiable(surahs);
}
