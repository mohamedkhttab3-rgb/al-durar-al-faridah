// يجهّز مجلدي android و ios للتطبيق بأمر واحد:
//
//     dart run tools/setup_platforms.dart
//
// 1) ينشئ مجلدي android و ios عبر `flutter create` إن لم يكونا موجودين
//    (لا يمس ملفات lib أو assets أو pubspec الموجودة).
// 2) يضبط أندرويد: اسم التطبيق، أذونات الإشعارات، مستقبلات الإشعارات المجدولة،
//    وتفعيل desugaring المطلوب لمكتبة الإشعارات.
// 3) يضبط iOS: اسم التطبيق، وتفويض الإشعارات في AppDelegate.
//
// السكربت آمن للتشغيل أكثر من مرة (لا يكرر التعديلات).

import 'dart:io';

const appName = 'الدُّرَر الفريدة';
const org = 'com.aldurar';
const projectName = 'al_durar_al_faridah';
const desugarVersion = '2.0.4';

final List<String> _manual = [];

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
    stderr.writeln('✗ شغّل هذا الأمر من داخل مجلد المشروع (حيث يوجد pubspec.yaml).');
    exit(1);
  }

  if (!Directory('android').existsSync() || !Directory('ios').existsSync()) {
    stdout.writeln('• إنشاء مجلدي android و ios عبر flutter create …');
    final result = await Process.run(
      'flutter',
      ['create', '--platforms=android,ios', '--org', org, '--project-name', projectName, '.'],
      runInShell: true,
    );
    stdout.write(result.stdout);
    stderr.write(result.stderr);
    if (result.exitCode != 0) {
      stderr.writeln('✗ فشل flutter create. تأكد من تثبيت Flutter وإضافته إلى PATH.');
      exit(result.exitCode);
    }
  }

  _patchAndroidManifest();
  _copyAdhanSound();
  _patchAndroidGradle();
  _patchIosInfoPlist();
  _patchIosAppDelegate();

  stdout.writeln('');
  if (_manual.isEmpty) {
    stdout.writeln('✓ اكتمل التجهيز. الخطوة التالية:  flutter pub get  ثم  flutter run');
  } else {
    stdout.writeln('✓ اكتمل التجهيز مع ملاحظات تحتاج تعديلاً يدوياً (انظر README):');
    for (final m in _manual) {
      stdout.writeln('  - $m');
    }
  }
}

// ───────────────────────── Android ─────────────────────────

void _patchAndroidManifest() {
  final file = File('android/app/src/main/AndroidManifest.xml');
  if (!file.existsSync()) {
    _manual.add('لم يُعثر على AndroidManifest.xml');
    return;
  }
  var s = file.readAsStringSync();
  final original = s;

  // اسم التطبيق تحت الأيقونة
  s = s.replaceFirst(RegExp(r'android:label="[^"]*"'), 'android:label="$appName"');

  // الأذونات: إظهار الإشعارات (أندرويد 13+) وإعادة جدولتها بعد إعادة تشغيل الجهاز
  const permissions = [
    'android.permission.POST_NOTIFICATIONS',
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'android.permission.VIBRATE',
    // مواقيت الصلاة: تحديد الموقع (GPS) ومنبّهات دقيقة للأذان
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.SCHEDULE_EXACT_ALARM',
  ];
  final missing = permissions.where((p) => !s.contains('"$p"')).toList();
  if (missing.isNotEmpty) {
    final lines = missing.map((p) => '    <uses-permission android:name="$p"/>').join('\n');
    s = s.replaceFirstMapped(RegExp(r'<manifest[^>]*>'), (m) => '${m.group(0)}\n$lines');
  }

  // مستقبلات مكتبة الإشعارات للتنبيهات المجدولة
  if (!s.contains('ScheduledNotificationReceiver')) {
    const receivers = '''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
''';
    if (s.contains('</application>')) {
      s = s.replaceFirst('</application>', '$receivers    </application>');
    } else {
      _manual.add('أضف مستقبلات الإشعارات إلى AndroidManifest.xml يدوياً');
    }
  }

  if (s != original) {
    file.writeAsStringSync(s);
    stdout.writeln('✓ AndroidManifest.xml');
  } else {
    stdout.writeln('• AndroidManifest.xml مُعدّ مسبقاً');
  }
}

void _patchAndroidGradle() {
  final kts = File('android/app/build.gradle.kts');
  final groovy = File('android/app/build.gradle');
  final isKts = kts.existsSync();
  final file = isKts ? kts : groovy;
  if (!file.existsSync()) {
    _manual.add('لم يُعثر على android/app/build.gradle');
    return;
  }
  var s = file.readAsStringSync();
  final original = s;

  final enableLine = isKts ? 'isCoreLibraryDesugaringEnabled = true' : 'coreLibraryDesugaringEnabled true';
  if (!s.contains('oreLibraryDesugaringEnabled')) {
    if (s.contains('compileOptions {')) {
      s = s.replaceFirst('compileOptions {', 'compileOptions {\n        $enableLine');
    } else if (s.contains('android {')) {
      s = s.replaceFirst('android {', 'android {\n    compileOptions {\n        $enableLine\n    }\n');
    } else {
      _manual.add('فعّل coreLibraryDesugaringEnabled في android/app/build.gradle يدوياً');
    }
  }

  if (!s.contains('desugar_jdk_libs')) {
    final dep = isKts
        ? '    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:$desugarVersion")'
        : "    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:$desugarVersion'";
    s = '${s.trimRight()}\n\ndependencies {\n$dep\n}\n';
  }

  if (s != original) {
    file.writeAsStringSync(s);
    stdout.writeln('✓ ${file.path}');
  } else {
    stdout.writeln('• ${file.path} مُعدّ مسبقاً');
  }
}

/// ينسخ assets/sounds/adhan.mp3 (إن وُجد) إلى مورد أندرويد res/raw ليكون صوت إشعار الأذان.
void _copyAdhanSound() {
  // أصوات المؤذنين: adhan_makkah.mp3، adhan_madinah.mp3، adhan_cairo.mp3 (و adhan.mp3 القديم)
  const names = ['adhan_makkah', 'adhan_madinah', 'adhan_cairo', 'adhan_fajr', 'adhan'];
  var copied = 0;
  for (final n in names) {
    final src = File('assets/sounds/$n.mp3');
    if (!src.existsSync()) continue;
    final dir = Directory('android/app/src/main/res/raw')..createSync(recursive: true);
    src.copySync('${dir.path}/$n.mp3');
    copied++;
    stdout.writeln('✓ صوت الأذان: $n.mp3 → res/raw');
  }
  if (copied == 0) stdout.writeln('• لا توجد ملفات أذان في assets/sounds — سيستعمل الأذان صوت النظام');
}

// ───────────────────────── iOS ─────────────────────────

void _patchIosInfoPlist() {
  final file = File('ios/Runner/Info.plist');
  if (!file.existsSync()) {
    _manual.add('لم يُعثر على ios/Runner/Info.plist');
    return;
  }
  var s = file.readAsStringSync();
  final original = s;
  s = s.replaceFirstMapped(
    RegExp(r'(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)'),
    (m) => '${m.group(1)}$appName${m.group(2)}',
  );
  if (!s.contains('NSLocationWhenInUseUsageDescription')) {
    s = s.replaceFirst(
      '</dict>\n</plist>',
      '\t<key>NSLocationWhenInUseUsageDescription</key>\n'
      '\t<string>يُستخدم موقعك لحساب مواقيت الصلاة داخل جهازك فقط ولا يُرسل إلى أي جهة. '
      'Your location is used only on your device to calculate prayer times.</string>\n</dict>\n</plist>',
    );
  }
  if (s != original) {
    file.writeAsStringSync(s);
    stdout.writeln('✓ Info.plist');
  } else {
    stdout.writeln('• Info.plist مُعدّ مسبقاً');
  }
}

void _patchIosAppDelegate() {
  final file = File('ios/Runner/AppDelegate.swift');
  if (!file.existsSync()) {
    _manual.add('لم يُعثر على AppDelegate.swift (إن كان المشروع بلغة Objective-C فراجع README)');
    return;
  }
  var s = file.readAsStringSync();
  if (s.contains('UNUserNotificationCenter')) {
    stdout.writeln('• AppDelegate.swift مُعدّ مسبقاً');
    return;
  }
  const anchor = 'GeneratedPluginRegistrant.register(with: self)';
  if (!s.contains(anchor)) {
    _manual.add('أضف سطر UNUserNotificationCenter إلى AppDelegate.swift يدوياً (انظر README)');
    return;
  }
  s = s.replaceFirst(
    anchor,
    '$anchor\n'
    '    if #available(iOS 10.0, *) {\n'
    '      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate\n'
    '    }',
  );
  if (!s.contains('import UserNotifications')) {
    s = s.replaceFirst('import UIKit', 'import UIKit\nimport UserNotifications');
  }
  file.writeAsStringSync(s);
  stdout.writeln('✓ AppDelegate.swift');
}
