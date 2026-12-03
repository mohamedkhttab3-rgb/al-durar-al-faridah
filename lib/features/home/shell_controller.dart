import 'package:flutter/foundation.dart';

/// تبويبات الشريط السفلي.
enum AppTab { home, quran, azkar, hadith }

class ShellController extends ChangeNotifier {
  AppTab _tab = AppTab.home;

  AppTab get tab => _tab;

  void go(AppTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }
}
