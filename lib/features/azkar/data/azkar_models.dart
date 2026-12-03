import '../../../core/data/load_status.dart';

class Zikr {
  const Zikr({
    required this.text,
    required this.count,
    this.textEn = '',
    this.virtue = '',
    this.reference = '',
  });

  final String text;

  /// الترجمة الإنجليزية (من بيانات المصدر نفسه).
  final String textEn;

  /// عدد مرات التكرار (1 على الأقل).
  final int count;

  /// فضل الذكر والتخريج — حقلان اختياريان (غير موجودين في بيانات المصدر الحالية).
  /// يمكن إضافتهما في azkar.json بالمفتاحين "virtue" و "reference" فيظهران تلقائياً.
  final String virtue;
  final String reference;
}


class ZikrCategory {
  const ZikrCategory({required this.id, required this.title, required this.items, this.titleEn = ''});

  final int id;
  final String title;
  final String titleEn;
  final List<Zikr> items;

  String displayTitle(bool isAr) => isAr || titleEn.isEmpty ? title : titleEn;

  int get totalRepetitions => items.fold(0, (s, z) => s + z.count);
}

/// يحلل azkar.json (الناتج من tools/build_azkar.py). يُستدعى داخل Isolate.
/// يقبل أيضاً ملف Islamic-Pro-azkar-API الأصلي (data/ar.json) مباشرة.
List<ZikrCategory> parseAzkar(String raw) {
  final decoded = jsonDecodeTolerant(raw);
  final list = decoded is Map ? decoded['categories'] : decoded;
  if (list is! List) return const [];

  final result = <ZikrCategory>[];
  var fallbackId = 100000;
  for (final c in list.whereType<Map>()) {
    final rawItems = c['items'] ?? c['array'];
    if (rawItems is! List) continue;
    final items = <Zikr>[];
    for (final it in rawItems.whereType<Map>()) {
      final text = asString(it['text']);
      if (text.isEmpty) continue;
      final count = asInt(it['count'], 1);
      items.add(Zikr(
        text: text,
        count: count < 1 ? 1 : count,
        textEn: asString(it['text_en']),
        virtue: asString(it['virtue']),
        reference: asString(it['reference']),
      ));
    }
    if (items.isEmpty) continue;
    result.add(ZikrCategory(
      id: c['id'] == null ? fallbackId++ : asInt(c['id']),
      title: asString(c['title'] ?? c['category']),
      titleEn: asString(c['title_en']),
      items: List.unmodifiable(items),
    ));
  }
  return List.unmodifiable(result);
}
