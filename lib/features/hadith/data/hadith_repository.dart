import 'package:flutter/foundation.dart';

import '../../../core/constants.dart';
import '../../../core/data/load_status.dart';
import '../../../core/services/storage.dart';
import '../../../core/utils/arabic_text.dart';
import 'hadith_models.dart';

class HadithRepository extends ChangeNotifier {
  LoadStatus status = LoadStatus.loading;
  String? error;
  List<Hadith> hadiths = const [];

  /// الأبواب بترتيب ظهورها في الكتاب (العنوان العربي هو المفتاح).
  List<String> chapters = const [];

  /// العنوان الإنجليزي لكل باب.
  Map<String, String> chapterEn = const {};

  Set<int> _favorites = Storage.getIntList(StorageKeys.hadithFavorites).toSet();

  Future<void> load() async {
    try {
      final result = await loadAssetInBackground(DataAssets.hadith, parseHadiths);
      hadiths = result ?? const [];
      final seen = <String>{};
      chapters = [for (final h in hadiths) if (seen.add(h.chapter)) h.chapter];
      chapterEn = {for (final h in hadiths) h.chapter: h.chapterEn};
      status = hadiths.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      status = LoadStatus.error;
      error = e.toString();
    }
    notifyListeners();
  }

  // ───────────── المفضلة ─────────────

  bool isFavorite(Hadith h) => _favorites.contains(h.id);

  int get favoritesCount => _favorites.length;

  Future<void> toggleFavorite(Hadith h) async {
    _favorites = {..._favorites};
    if (!_favorites.remove(h.id)) _favorites.add(h.id);
    await Storage.put(StorageKeys.hadithFavorites, _favorites.toList());
    notifyListeners();
  }

  // ───────────── التصفية والبحث ─────────────

  /// [chapter] = null ⇒ كل الأبواب. [favoritesOnly] ⇒ المفضلة فقط.
  List<Hadith> filter({String? chapter, bool favoritesOnly = false, String query = ''}) {
    final q = ArabicText.normalize(query).toLowerCase();
    return hadiths.where((h) {
      if (favoritesOnly && !_favorites.contains(h.id)) return false;
      if (chapter != null && h.chapter != chapter) return false;
      if (q.length >= 2 && !h.searchText.contains(q)) return false;
      return true;
    }).toList();
  }

  /// حديث اليوم: يتغيّر يومياً ويبقى ثابتاً طوال اليوم.
  Hadith? get hadithOfTheDay {
    if (hadiths.isEmpty) return null;
    final now = DateTime.now();
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(2024, 1, 1))
        .inDays;
    // ضرب في عدد أولي لتوزيع الأحاديث على الأبواب بدل السير بالترتيب.
    return hadiths[(days * 7919) % hadiths.length];
  }
}
