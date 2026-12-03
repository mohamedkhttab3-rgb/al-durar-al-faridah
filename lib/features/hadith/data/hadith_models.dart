import '../../../core/data/load_status.dart';
import '../../../core/utils/arabic_text.dart';

class Hadith {
  const Hadith({
    required this.id,
    required this.number,
    required this.chapter,
    required this.chapterEn,
    required this.text,
    required this.textEn,
    required this.narrator,
    required this.narratorEn,
    required this.narratorPhrase,
    required this.source,
    required this.searchText,
  });

  /// رقم الحديث داخل التطبيق (1..1000).
  final int id;

  /// رقم الحديث في كتاب «رياض الصالحين».
  final int number;

  /// الباب (الكتاب) في رياض الصالحين، بالعربية والإنجليزية.
  final String chapter;
  final String chapterEn;

  final String text;

  /// الترجمة الإنجليزية من المصدر نفسه (Sunnah.com).
  final String textEn;

  /// الصحابي راوي الحديث (قد يكون فارغاً إن لم يُستخرج بثقة).
  final String narrator;

  /// سطر الراوي في الترجمة الإنجليزية، مثل: "Abu Hurairah (May Allah be pleased with him) reported:".
  final String narratorEn;

  /// عبارة الراوي كما وردت في الكتاب، مثل: «عن أبي هريرة رضي الله عنه».
  final String narratorPhrase;

  /// التخريج بالعربية: متفق عليه (البخاري ومسلم) / صحيح البخاري / صحيح مسلم.
  final String source;

  final String searchText;

  String chapterLabel(bool isAr) => isAr || chapterEn.isEmpty ? chapter : chapterEn;

  String sourceLabel(bool isAr) {
    if (isAr) return source;
    if (source.startsWith('متفق')) return 'Agreed upon (al-Bukhari & Muslim)';
    if (source.contains('البخاري')) return 'Sahih al-Bukhari';
    if (source.contains('مسلم')) return 'Sahih Muslim';
    return source;
  }

  String reference(bool isAr) =>
      isAr ? 'رياض الصالحين (${ArabicText.digits(number)})' : 'Riyad as-Salihin #$number';

  /// النص الكامل للنسخ والمشاركة مع التخريج (وبالإنجليزية تُضاف الترجمة).
  String toShareText({required bool isAr, required String appName}) {
    final b = StringBuffer(text);
    if (isAr) {
      b.write('\n\n');
      if (narrator.isNotEmpty) b.write('الراوي: $narrator\n');
      b.write('المصدر: $source — ${reference(true)}');
    } else {
      if (textEn.isNotEmpty) {
        b.write('\n\n');
        if (narratorEn.isNotEmpty) b.write('$narratorEn\n');
        b.write(textEn);
      }
      b.write('\n\nSource: ${sourceLabel(false)} — ${reference(false)}');
    }
    b.write('\n\n— $appName');
    return b.toString();
  }
}

/// يحلل hadith_1000.json (الناتج من tools/build_hadith.py). يُستدعى داخل Isolate.
List<Hadith> parseHadiths(String raw) {
  final decoded = jsonDecodeTolerant(raw);
  final list = decoded is Map ? decoded['hadiths'] : decoded;
  if (list is! List) return const [];

  final result = <Hadith>[];
  for (final h in list.whereType<Map>()) {
    final text = asString(h['text'] ?? h['arabic']);
    if (text.isEmpty) continue;
    final narrator = asString(h['narrator']);
    final textEn = asString(h['text_en']);
    final narratorEn = asString(h['narrator_en']);
    result.add(Hadith(
      id: asInt(h['id'], result.length + 1),
      number: asInt(h['number'] ?? h['idInBook']),
      chapter: asString(h['chapter']).isEmpty ? 'عام' : asString(h['chapter']),
      chapterEn: asString(h['chapter_en']),
      text: text,
      textEn: textEn,
      narrator: narrator,
      narratorEn: narratorEn,
      narratorPhrase: asString(h['narrator_phrase']),
      source: asString(h['source']),
      // البحث: النص العربي مطبّعاً + الإنجليزي بحروف صغيرة
      searchText: '${ArabicText.normalize('$text $narrator')} ${'$textEn $narratorEn'.toLowerCase()}',
    ));
  }
  return List.unmodifiable(result);
}
