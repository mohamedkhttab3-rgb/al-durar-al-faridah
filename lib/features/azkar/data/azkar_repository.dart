import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/data/load_status.dart';
import '../../../core/l10n/strings.dart';
import '../../../core/services/storage.dart';
import '../../../core/utils/arabic_text.dart';
import 'azkar_models.dart';

/// «جلسة أذكار»: باب من حصن المسلم يُقرأ بعدّاد مستقل يُحفظ يومياً.
/// أذكار الصباح وأذكار المساء جلستان منفصلتان على الباب نفسه
/// (في حصن المسلم هما باب واحد، وما بين المعقوفين [ ] يُقال في المساء).
enum SessionKind { morning, evening, afterPrayer, sleep, chapter }

class AzkarSession {
  const AzkarSession({
    required this.key,
    required this.kind,
    required this.category,
    required this.icon,
  });

  /// مفتاح حفظ التقدم.
  final String key;
  final SessionKind kind;
  final ZikrCategory category;
  final IconData icon;

  String title(S s) => switch (kind) {
        SessionKind.morning => s.morningAzkar,
        SessionKind.evening => s.eveningAzkar,
        SessionKind.afterPrayer => s.afterPrayerAzkar,
        SessionKind.sleep => s.sleepAzkar,
        SessionKind.chapter => category.displayTitle(s.isAr),
      };

  /// لأذكار الصباح والمساء ملاحظة أعلى الشاشة.
  bool get hasNote => kind == SessionKind.morning || kind == SessionKind.evening;

  String? note(S s) => hasNote ? s.morningEveningNote : null;
}

class AzkarRepository extends ChangeNotifier {
  LoadStatus status = LoadStatus.loading;
  String? error;
  List<ZikrCategory> categories = const [];

  Future<void> load() async {
    try {
      final result = await loadAssetInBackground(DataAssets.azkar, parseAzkar);
      categories = result ?? const [];
      status = categories.isEmpty ? LoadStatus.empty : LoadStatus.ready;
    } catch (e) {
      status = LoadStatus.error;
      error = e.toString();
    }
    notifyListeners();
  }

  ZikrCategory? _find(bool Function(ZikrCategory) test) {
    for (final c in categories) {
      if (test(c)) return c;
    }
    return null;
  }

  ZikrCategory? byId(int id) => _find((c) => c.id == id);

  ZikrCategory? get _morningEvening => _find((c) => c.title.contains('الصباح والمساء'));
  ZikrCategory? get _sleep => _find((c) => c.title.startsWith('أذكار النوم'));
  ZikrCategory? get _afterPrayer => _find((c) => c.title.contains('بعد السلام من الصلاة'));

  AzkarSession? get morning {
    final c = _morningEvening;
    return c == null
        ? null
        : AzkarSession(key: 'morning', kind: SessionKind.morning, category: c, icon: Icons.wb_sunny_rounded);
  }

  AzkarSession? get evening {
    final c = _morningEvening;
    return c == null
        ? null
        : AzkarSession(key: 'evening', kind: SessionKind.evening, category: c, icon: Icons.nightlight_round);
  }

  AzkarSession? get afterPrayer {
    final c = _afterPrayer;
    return c == null
        ? null
        : AzkarSession(
            key: 'cat_${c.id}', kind: SessionKind.afterPrayer, category: c, icon: Icons.mosque_rounded);
  }

  AzkarSession? get sleep {
    final c = _sleep;
    return c == null
        ? null
        : AzkarSession(key: 'cat_${c.id}', kind: SessionKind.sleep, category: c, icon: Icons.bedtime_rounded);
  }

  /// جلسة لأي باب من أبواب الكتاب.
  AzkarSession sessionFor(ZikrCategory c) =>
      AzkarSession(key: 'cat_${c.id}', kind: SessionKind.chapter, category: c, icon: Icons.menu_book_rounded);

  /// أذكار الصباح أو المساء حسب الوقت الحالي.
  AzkarSession? get current {
    final h = DateTime.now().hour;
    return (h >= 3 && h < 14) ? morning : evening;
  }

  // ───────────── حفظ التقدم اليومي ─────────────
  // يُحفظ العدد المتبقي لكل ذكر مع تاريخ اليوم؛ في يوم جديد يبدأ العدّ من جديد تلقائياً.

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// العدد المتبقي لكل ذكر (من الحفظ إن كان في اليوم نفسه، وإلا العدد الكامل).
  List<int> loadProgress(AzkarSession s) {
    final fresh = s.category.items.map((z) => z.count).toList();
    if (Storage.getString(StorageKeys.azkarProgressDate(s.key)) != _today()) return fresh;
    final saved = Storage.getIntList(StorageKeys.azkarProgress(s.key));
    if (saved.length != fresh.length) return fresh;
    return [for (var i = 0; i < fresh.length; i++) saved[i].clamp(0, fresh[i]).toInt()];
  }

  Future<void> saveProgress(AzkarSession s, List<int> remaining) async {
    await Storage.put(StorageKeys.azkarProgressDate(s.key), _today());
    await Storage.put(StorageKeys.azkarProgress(s.key), List<int>.from(remaining));
    notifyListeners();
  }

  Future<void> resetProgress(AzkarSession s) async {
    await Storage.remove(StorageKeys.azkarProgressDate(s.key));
    await Storage.remove(StorageKeys.azkarProgress(s.key));
    notifyListeners();
  }

  // ───────────── المفضلة ─────────────

  Set<String> _favChapters = {};
  Set<String> _favItems = {};
  bool _favLoaded = false;

  void _ensureFav() {
    if (_favLoaded) return;
    _favChapters = Storage.getStringList(StorageKeys.azkarFavChapters).toSet();
    _favItems = Storage.getStringList(StorageKeys.azkarFavItems).toSet();
    _favLoaded = true;
  }

  static String itemKey(ZikrCategory c, int index) => '${c.id}:$index';

  bool isFavChapter(ZikrCategory c) {
    _ensureFav();
    return _favChapters.contains('${c.id}');
  }

  bool isFavItem(ZikrCategory c, int index) {
    _ensureFav();
    return _favItems.contains(itemKey(c, index));
  }

  Future<void> toggleFavChapter(ZikrCategory c) async {
    _ensureFav();
    final k = '${c.id}';
    _favChapters.contains(k) ? _favChapters.remove(k) : _favChapters.add(k);
    await Storage.put(StorageKeys.azkarFavChapters, _favChapters.toList());
    notifyListeners();
  }

  Future<void> toggleFavItem(ZikrCategory c, int index) async {
    _ensureFav();
    final k = itemKey(c, index);
    _favItems.contains(k) ? _favItems.remove(k) : _favItems.add(k);
    await Storage.put(StorageKeys.azkarFavItems, _favItems.toList());
    notifyListeners();
  }

  List<ZikrCategory> get favoriteChapters {
    _ensureFav();
    return categories.where((c) => _favChapters.contains('${c.id}')).toList();
  }

  /// الأذكار المفضلة: (الباب، ترتيب الذكر).
  List<(ZikrCategory, int)> get favoriteItems {
    _ensureFav();
    final out = <(ZikrCategory, int)>[];
    for (final c in categories) {
      for (var i = 0; i < c.items.length; i++) {
        if (_favItems.contains(itemKey(c, i))) out.add((c, i));
      }
    }
    return out;
  }

  // ───────────── البحث ─────────────

  List<String>? _normTexts;

  /// أبواب يطابق عنوانها البحث، وأذكار يطابق نصها البحث (مع تجاهل التشكيل وتوحيد الهمزات).
  ({List<ZikrCategory> chapters, List<(ZikrCategory, int)> items}) search(String query) {
    final q = ArabicText.normalize(query.trim());
    final qEn = query.trim().toLowerCase();
    if (q.isEmpty && qEn.isEmpty) return (chapters: const [], items: const []);
    final chapters = categories
        .where((c) => (q.isNotEmpty && ArabicText.normalize(c.title).contains(q)) ||
            (qEn.isNotEmpty && c.titleEn.toLowerCase().contains(qEn)))
        .toList();
    final texts = _normTexts ??= [
      for (final c in categories)
        for (final z in c.items) ArabicText.normalize(z.text)
    ];
    final items = <(ZikrCategory, int)>[];
    var k = 0;
    for (final c in categories) {
      for (var i = 0; i < c.items.length; i++, k++) {
        if (q.length >= 2 && texts[k].contains(q)) {
          items.add((c, i));
        } else if (qEn.length >= 3 && c.items[i].textEn.toLowerCase().contains(qEn)) {
          items.add((c, i));
        }
        if (items.length >= 60) break;
      }
    }
    return (chapters: chapters, items: items);
  }

  /// نسبة الإنجاز اليوم (0..1).
  double completion(AzkarSession s) {
    final total = s.category.totalRepetitions;
    if (total == 0) return 0;
    final left = loadProgress(s).fold<int>(0, (sum, r) => sum + r);
    return (total - left) / total;
  }
}
