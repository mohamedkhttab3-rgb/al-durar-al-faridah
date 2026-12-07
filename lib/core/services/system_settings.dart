import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// إعدادات النظام في أندرويد التي تمنع بعض الشركات الأذان بسببها
/// (توفير البطارية، التشغيل التلقائي). تُنفَّذ في MainActivity.kt (يكتبه tools/setup_platforms.dart).
class SystemSettings {
  SystemSettings._();

  static const _ch = MethodChannel('durar/system');

  static bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// هل التطبيق مستثنى من توفير البطارية (غير مقيّد)؟ null إن تعذّرت المعرفة.
  static Future<bool?> batteryUnrestricted() async {
    if (!_android) return true;
    try {
      return await _ch.invokeMethod<bool>('batteryUnrestricted');
    } catch (_) {
      return null;
    }
  }

  /// يعرض نافذة النظام «السماح بالعمل في الخلفية دائماً».
  static Future<void> requestBatteryUnrestricted() => _call('requestBatteryUnrestricted');

  /// يفتح إعداد «التشغيل التلقائي» حسب الشركة (شاومي، أوبو، فيفو، هواوي، هونر، إنفنكس…) أو إعدادات التطبيق.
  static Future<void> openAutostart() => _call('openAutostart');

  static Future<void> openAppSettings() => _call('openAppSettings');

  /// صوت «المنبّه» الذي يُشغَّل عليه الأذان (0..100)، null إن تعذّر.
  static Future<int?> alarmVolume() async {
    if (!_android) return null;
    try {
      return await _ch.invokeMethod<int>('alarmVolume');
    } catch (_) {
      return null;
    }
  }

  static Future<void> raiseAlarmVolume() => _call('raiseAlarmVolume');

  /// يفتح رابطاً في المتصفح (لتنزيل التحديث).
  static Future<void> openUrl(String url) async {
    if (!_android) return;
    try {
      await _ch.invokeMethod<Object?>('openUrl', {'url': url});
    } catch (e) {
      debugPrint('SystemSettings.openUrl: $e');
    }
  }

  static Future<String> manufacturer() async {
    if (!_android) return '';
    try {
      return (await _ch.invokeMethod<String>('manufacturer') ?? '').toLowerCase();
    } catch (_) {
      return '';
    }
  }

  static Future<void> _call(String m) async {
    if (!_android) return;
    try {
      await _ch.invokeMethod<Object?>(m);
    } catch (e) {
      debugPrint('SystemSettings.$m: $e');
    }
  }
}
