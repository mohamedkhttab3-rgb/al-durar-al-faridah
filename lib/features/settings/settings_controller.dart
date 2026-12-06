import 'package:flutter/material.dart';

import '../../core/services/notification_service.dart';
import '../../core/services/storage.dart';

/// إعدادات عامة: اللغة، الوضع الليلي، حجم خط القراءة، إبقاء الشاشة مضاءة، تلوين لفظ الجلالة.
class SettingsController extends ChangeNotifier {
  SettingsController()
      : _themeMode = ThemeMode.values[
            Storage.getInt(StorageKeys.themeMode, ThemeMode.system.index).clamp(0, 2).toInt()],
        _fontScale = Storage.getDouble(StorageKeys.fontScale, 1.0).clamp(minScale, maxScale).toDouble(),
        _keepScreenOn = Storage.getBool(StorageKeys.keepScreenOn, true),
        _highlightJalalah = Storage.getBool(StorageKeys.highlightJalalah, true),
        _mushafBg = Storage.getString(StorageKeys.mushafBg),
        _languageCode = Storage.getString(StorageKeys.languageCode) == 'en' ? 'en' : 'ar';

  static const double minScale = 0.8;
  static const double maxScale = 2.0;

  ThemeMode _themeMode;
  double _fontScale;
  bool _keepScreenOn;
  bool _highlightJalalah;
  String? _mushafBg;

  /// خلفية المصحف: 'cream' (كريمي/سمني) أو 'white' أو 'night'. إن لم تُختر: حسب وضع التطبيق.
  String mushafBg(Brightness appBrightness) =>
      _mushafBg ?? (appBrightness == Brightness.dark ? 'night' : 'cream');

  void setMushafBg(String mode) {
    _mushafBg = mode;
    Storage.put(StorageKeys.mushafBg, mode);
    notifyListeners();
  }
  String _languageCode;

  /// لغة الواجهة: 'ar' (الافتراضية) أو 'en'.
  String get languageCode => _languageCode;
  Locale get locale => Locale(_languageCode);

  ThemeMode get themeMode => _themeMode;
  double get fontScale => _fontScale;
  bool get keepScreenOn => _keepScreenOn;

  /// «مصحف الجلالة»: تلوين لفظ الجلالة في نص المصحف.
  bool get highlightJalalah => _highlightJalalah;

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    Storage.put(StorageKeys.themeMode, mode.index);
    notifyListeners();
  }

  /// زر التبديل السريع: من الوضع الظاهر حالياً إلى عكسه.
  void toggleTheme(Brightness current) =>
      setThemeMode(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

  void setFontScale(double value) {
    final v = double.parse(value.clamp(minScale, maxScale).toDouble().toStringAsFixed(2));
    if (v == _fontScale) return;
    _fontScale = v;
    Storage.put(StorageKeys.fontScale, v);
    notifyListeners();
  }

  void increaseFont() => setFontScale(_fontScale + 0.1);
  void decreaseFont() => setFontScale(_fontScale - 0.1);

  void setKeepScreenOn(bool value) {
    _keepScreenOn = value;
    Storage.put(StorageKeys.keepScreenOn, value);
    notifyListeners();
  }

  void setHighlightJalalah(bool value) {
    _highlightJalalah = value;
    Storage.put(StorageKeys.highlightJalalah, value);
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    final c = code == 'en' ? 'en' : 'ar';
    if (c == _languageCode) return;
    _languageCode = c;
    await Storage.put(StorageKeys.languageCode, c);
    notifyListeners();
    // إعادة جدولة التذكير بنص اللغة الجديدة
    await NotificationService.instance.applyAzkarReminders();
  }

  void toggleLanguage() => setLanguage(_languageCode == 'ar' ? 'en' : 'ar');
}
