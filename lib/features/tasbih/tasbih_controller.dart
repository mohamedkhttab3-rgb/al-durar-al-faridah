import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/services/storage.dart';

/// السبحة الإلكترونية الحرة: عدّاد مفتوح مع أذكار يضيفها المستخدم.
class TasbihController extends ChangeNotifier {
  TasbihController() {
    final custom = Storage.getStringList(StorageKeys.tasbihPhrases);
    _custom = custom;
    _selected = Storage.getInt(StorageKeys.tasbihSelected, 0);
    if (_selected >= phrases.length) _selected = 0;
    _count = Storage.getInt(StorageKeys.tasbihCount, 0);
    _total = Storage.getInt(StorageKeys.tasbihTotal, 0);
    _target = Storage.getInt(StorageKeys.tasbihTarget, 33);
  }

  static const defaults = [
    'سُبْحَانَ اللَّهِ',
    'الْحَمْدُ لِلَّهِ',
    'اللَّهُ أَكْبَرُ',
    'لَا إِلَٰهَ إِلَّا اللَّهُ',
    'أَسْتَغْفِرُ اللَّهَ',
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
  ];

  /// الأهداف المتاحة (0 = بلا هدف).
  static const targets = [33, 100, 1000, 0];

  late List<String> _custom;
  late int _selected;
  late int _count;
  late int _total;
  late int _target;

  List<String> get phrases => [...defaults, ..._custom];
  bool isCustom(int index) => index >= defaults.length;
  int get selected => _selected;
  String get phrase => phrases[_selected];
  int get count => _count;
  int get total => _total;
  int get target => _target;

  void increment() {
    _count++;
    _total++;
    if (_target > 0 && _count % _target == 0) {
      HapticFeedback.vibrate(); // اكتمال الدورة
    } else {
      HapticFeedback.selectionClick();
    }
    _persistCounts();
    notifyListeners();
  }

  void reset() {
    _count = 0;
    _persistCounts();
    notifyListeners();
  }

  void select(int index) {
    if (index < 0 || index >= phrases.length || index == _selected) return;
    _selected = index;
    _count = 0;
    Storage.put(StorageKeys.tasbihSelected, index);
    _persistCounts();
    notifyListeners();
  }

  void setTarget(int t) {
    _target = t;
    Storage.put(StorageKeys.tasbihTarget, t);
    notifyListeners();
  }

  void addPhrase(String text) {
    final t = text.trim();
    if (t.isEmpty || phrases.contains(t)) return;
    _custom = [..._custom, t];
    Storage.put(StorageKeys.tasbihPhrases, _custom);
    _selected = phrases.length - 1;
    _count = 0;
    Storage.put(StorageKeys.tasbihSelected, _selected);
    _persistCounts();
    notifyListeners();
  }

  void removePhrase(int index) {
    if (!isCustom(index)) return;
    _custom = [..._custom]..removeAt(index - defaults.length);
    Storage.put(StorageKeys.tasbihPhrases, _custom);
    if (_selected >= phrases.length || _selected == index) {
      _selected = 0;
      _count = 0;
    } else if (_selected > index) {
      _selected--;
    }
    Storage.put(StorageKeys.tasbihSelected, _selected);
    _persistCounts();
    notifyListeners();
  }

  void _persistCounts() {
    Storage.put(StorageKeys.tasbihCount, _count);
    Storage.put(StorageKeys.tasbihTotal, _total);
  }
}
