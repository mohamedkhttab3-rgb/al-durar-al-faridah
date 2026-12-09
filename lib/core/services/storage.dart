import 'package:hive_flutter/hive_flutter.dart';

/// تخزين محلي بسيط فوق Hive (صندوق واحد بقيم أولية).
class Storage {
  Storage._();

  static const _boxName = 'zad_box';
  static late Box<dynamic> _box;

  static Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<dynamic>(_boxName);
  }

  static int getInt(String key, int fallback) {
    final v = _box.get(key);
    return v is int ? v : fallback;
  }

  static double getDouble(String key, double fallback) {
    final v = _box.get(key);
    if (v is double) return v;
    if (v is int) return v.toDouble();
    return fallback;
  }

  static bool getBool(String key, bool fallback) {
    final v = _box.get(key);
    return v is bool ? v : fallback;
  }

  static String? getString(String key) {
    final v = _box.get(key);
    return v is String ? v : null;
  }

  static List<int> getIntList(String key) {
    final v = _box.get(key);
    if (v is List) return v.whereType<int>().toList();
    return <int>[];
  }

  static List<String> getStringList(String key) {
    final v = _box.get(key);
    if (v is List) return v.whereType<String>().toList();
    return <String>[];
  }

  static Future<void> put(String key, Object value) => _box.put(key, value);

  static Future<void> remove(String key) => _box.delete(key);
}

/// مفاتيح التخزين في مكان واحد لتجنّب الأخطاء الإملائية.
class StorageKeys {
  StorageKeys._();

  static const themeMode = 'theme_mode';
  static const languageCode = 'language_code';
  static const fontScale = 'font_scale';
  static const keepScreenOn = 'keep_screen_on';
  static const highlightJalalah = 'highlight_jalalah';

  static const quranLastSurah = 'q_last_surah';
  static const quranLastAyah = 'q_last_ayah';
  static const quranMarkSurah = 'q_mark_surah';
  static const quranMarkAyah = 'q_mark_ayah';

  static String azkarProgress(String session) => 'azkar_progress_$session';
  static String azkarProgressDate(String session) => 'azkar_progress_date_$session';

  static const reminderMorningOn = 'rem_morning_on';
  static const reminderMorningMinutes = 'rem_morning_min';
  static const reminderEveningOn = 'rem_evening_on';
  static const reminderEveningMinutes = 'rem_evening_min';

  static const hadithFavorites = 'hadith_favs';

  // مواقيت الصلاة
  static const prayerLat = 'pr_lat';
  static const prayerLng = 'pr_lng';
  static const prayerPlace = 'pr_place';
  static const prayerCountry = 'pr_country';
  static const prayerMethod = 'pr_method'; // 'auto' أو اسم طريقة الحساب
  static const prayerMadhab = 'pr_madhab'; // 'auto' | 'shafi' | 'hanafi'
  static const prayerAdhanOn = 'pr_adhan_on';
  static const prayerAdhanSound = 'pr_adhan_sound';
  static const prayerMuezzin = 'pr_muezzin';
  static const mushafBg = 'mushaf_bg';
  static const dhikrOn = 'dhikr_on';
  static const dhikrInterval = 'dhikr_interval';
  static const dhikrFrom = 'dhikr_from';
  static const dhikrTo = 'dhikr_to';
  static const batteryPromptDone = 'battery_prompt_v1';
  static const prayerFajrMuezzin = 'pr_fajr_muezzin';
  static const prayerIqamaOn = 'pr_iqama_on';
  static const prayerAfterAzkarOn = 'pr_after_azkar_on';
  static String prayerIqama(String prayer) => 'pr_iqama_$prayer';
  static const alertsDefaultsDone = 'alerts_defaults_v1';
  static const prayerAdhanPrayers = 'pr_adhan_prayers'; // قائمة مفاتيح الصلوات المفعّلة
  static const hijriAdjust = 'hijri_adjust';

  // مفضلة الأذكار: أبواب ('رقم الباب') وأذكار ('رقم الباب:ترتيب الذكر')
  static const azkarFavChapters = 'azkar_fav_ch';
  static const azkarFavItems = 'azkar_fav_items';

  static const tasbihPhrases = 'tasbih_phrases';
  static const tasbihSelected = 'tasbih_selected';
  static const tasbihCount = 'tasbih_count';
  static const tasbihTotal = 'tasbih_total';
  static const tasbihTarget = 'tasbih_target';
}
