import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../features/settings/settings_controller.dart';

/// يُبقي الشاشة مضاءة ما دامت هذه الشاشة معروضة (المصحف والأذكار)،
/// ويعيدها لوضعها الطبيعي عند الخروج. يمكن إيقافه من الإعدادات.
class KeepAwake extends StatefulWidget {
  const KeepAwake({super.key, required this.child});

  final Widget child;

  @override
  State<KeepAwake> createState() => _KeepAwakeState();
}

class _KeepAwakeState extends State<KeepAwake> {
  // عدّاد مشترك: إن فُتحت شاشتا قراءة فوق بعضهما لا تُطفأ الميزة عند إغلاق إحداهما.
  static int _active = 0;
  bool _enabled = false;

  void _sync(bool wanted) {
    if (wanted && !_enabled) {
      _enabled = true;
      _active++;
      WakelockPlus.enable();
    } else if (!wanted && _enabled) {
      _release();
    }
  }

  void _release() {
    _enabled = false;
    _active = _active > 0 ? _active - 1 : 0;
    if (_active == 0) WakelockPlus.disable();
  }

  @override
  void dispose() {
    if (_enabled) _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _sync(context.watch<SettingsController>().keepScreenOn);
    return widget.child;
  }
}
