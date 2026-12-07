import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'storage.dart';

/// معلومات آخر إصدار منشور.
class UpdateInfo {
  const UpdateInfo(this.build, this.apkUrl, this.pageUrl);
  final int build;
  final String apkUrl;
  final String pageUrl;
}

/// يتحقق (عند فتح التطبيق، مرة كل 6 ساعات) من وجود إصدار أحدث على الرابط نفسه.
/// رقم هذا الإصدار يُضمَّن عند البناء: --dart-define=DURAR_BUILD=<رقم البناء>.
class UpdateService {
  UpdateService._();

  static const currentBuild = int.fromEnvironment('DURAR_BUILD');
  static const _url = 'https://mohamedkhttab3-rgb.github.io/al-durar-al-faridah/version.json';
  static const _lastCheckKey = 'update_last_check';
  static const _dismissedKey = 'update_dismissed_build';

  /// يعيد معلومات التحديث إن وُجد إصدار أحدث لم يؤجّله المستخدم اليوم، وإلا null.
  static Future<UpdateInfo?> check({bool force = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android || currentBuild == 0) return null;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - Storage.getInt(_lastCheckKey, 0) < const Duration(hours: 6).inMilliseconds) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('$_url?t=$now'));
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final body = await res.transform(utf8.decoder).join().timeout(const Duration(seconds: 10));
      final j = jsonDecode(body) as Map<String, dynamic>;
      await Storage.put(_lastCheckKey, now);
      final build = (j['build'] as num).toInt();
      if (build <= currentBuild) return null;
      if (!force && Storage.getInt(_dismissedKey, 0) == build) return null;
      return UpdateInfo(build, j['apk'] as String, j['page'] as String);
    } catch (e) {
      debugPrint('UpdateService.check: $e');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// «لاحقاً»: لا يُعرض هذا الإصدار مرة أخرى إلا بعد 6 ساعات (عند الفحص التالي يُعرض الأحدث فقط).
  static Future<void> dismiss(int build) => Storage.put(_dismissedKey, build);
}
