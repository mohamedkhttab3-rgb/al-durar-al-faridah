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
  _patchAndroidSigning();
  _writeMainActivity();
  _writeProguardRules();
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
    // تنزيل خطوط صفحات المصحف عند الحاجة
    'android.permission.INTERNET',
    'android.permission.RECEIVE_BOOT_COMPLETED',
    'android.permission.VIBRATE',
    // مواقيت الصلاة: تحديد الموقع (GPS) ومنبّهات دقيقة للأذان
    'android.permission.ACCESS_COARSE_LOCATION',
    'android.permission.ACCESS_FINE_LOCATION',
    'android.permission.SCHEDULE_EXACT_ALARM',
    // أندرويد 13+: إذن المنبّهات الدقيقة يُمنح تلقائياً لتطبيقات المنبّه/الأذان (خارج متجر Play)
    'android.permission.USE_EXACT_ALARM',
    // طلب استثناء التطبيق من توفير البطارية (حتى لا يمنع النظام الأذان)
    'android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS',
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

/// قواعد R8 لنسخ الإصدار: مكتبة الإشعارات تحفظ التنبيهات المجدولة بـ Gson، وبدون هذه القواعد
/// يحذف R8 معلومات الأنواع فتفشل كل جدولة («Missing type parameter») ولا يعمل إلا الإشعار الفوري.
/// DURAR_NO_KEEP_RULES=1 للاختبار المقارن فقط. DURAR_R8_DEBUG=1: تصغير نسخة الاختبار مثل نسخة الإصدار.
void _writeProguardRules() {
  final app = Directory('android/app');
  if (!app.existsSync()) return;
  final noRules = Platform.environment['DURAR_NO_KEEP_RULES'] == '1';
  File('android/app/proguard-rules.pro').writeAsStringSync(noRules
      ? '# (اختبار مقارن: بلا قواعد)\n'
      : '''
# flutter_local_notifications — الإشعارات المجدولة تُحفظ بـ Gson
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod
-keepattributes InnerClasses
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.** { *; }
# قناة إعدادات النظام
-keep class com.aldurar.** { *; }
''');
  stdout.writeln(noRules ? '• proguard-rules.pro: بلا قواعد (اختبار مقارن)' : '✓ proguard-rules.pro (Gson/الإشعارات المجدولة)');

  final kts = File('android/app/build.gradle.kts');
  final isKts = kts.existsSync();
  final file = isKts ? kts : File('android/app/build.gradle');
  if (!file.existsSync()) return;
  var s = file.readAsStringSync();
  // نسخة الإصدار: إضافة القواعد صراحةً (إضافة إلى قواعد Flutter الافتراضية)
  if (!s.contains('proguard-rules.pro')) {
    // داخل buildTypes فقط (لا signingConfigs التي تحوي أيضاً «release {»)
    s = s.replaceFirstMapped(
        RegExp(r'(buildTypes\s*\{[^{}]*?)release\s*\{'),
        (m) => isKts
            ? '${m[1]}release {\n            proguardFiles("proguard-rules.pro")'
            : '${m[1]}release {\n            proguardFiles "proguard-rules.pro"');
    file.writeAsStringSync(s);
    stdout.writeln('✓ proguard-rules.pro مضاف لنسخة الإصدار');
  }
  if (Platform.environment['DURAR_R8_DEBUG'] != '1') return;
  // جذر Flutter: من المتغير أو من مسار dart (flutter/bin/cache/dart-sdk/bin/dart)
  final root = Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final flutterRules = '$root/packages/flutter_tools/gradle/flutter_proguard_rules.pro';
  stdout.writeln('• قواعد Flutter: $flutterRules (${File(flutterRules).existsSync() ? 'موجودة' : 'غير موجودة'})');
  final debug = isKts
      ? '''
        getByName("debug") {
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "$flutterRules", "proguard-rules.pro")
        }
'''
      : '''
        debug {
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), '$flutterRules', 'proguard-rules.pro'
        }
''';
  s = s.replaceFirst(RegExp(r'buildTypes\s*\{'), 'buildTypes {\n$debug');
  file.writeAsStringSync(s);
  stdout.writeln('✓ R8 مفعّل في نسخة الاختبار (مثل نسخة الإصدار)');
}

/// MainActivity بقناة «durar/system»: حالة توفير البطارية وطلب استثنائها وفتح «التشغيل التلقائي».
void _writeMainActivity() {
  final dir = Directory('android/app/src/main');
  if (!dir.existsSync()) return;
  final files = dir
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('MainActivity.kt'))
      .toList();
  if (files.isEmpty) {
    stdout.writeln('• لم يُعثر على MainActivity.kt');
    return;
  }
  final file = files.first;
  final pkg = RegExp(r'^package\s+([\w.]+)', multiLine: true).firstMatch(file.readAsStringSync())?.group(1) ??
      'com.aldurar.al_durar_al_faridah';
  file.writeAsStringSync(_mainActivity.replaceFirst('PKG', pkg));
  stdout.writeln('✓ MainActivity: قناة إعدادات النظام (البطارية/التشغيل التلقائي)');
}

const _mainActivity = r'''
package PKG

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "durar/system").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "batteryUnrestricted" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        result.success(pm.isIgnoringBatteryOptimizations(packageName))
                    }
                    "requestBatteryUnrestricted" -> result.success(
                        tryStart(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:" + packageName))) ||
                            tryStart(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) ||
                            openAppSettings()
                    )
                    "openAutostart" -> result.success(openAutostart())
                    "openAppSettings" -> result.success(openAppSettings())
                    "manufacturer" -> result.success(Build.MANUFACTURER ?: "")
                    "openUrl" -> result.success(tryStart(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url") ?: ""))))
                    // الأذان يُشغَّل على صوت «المنبّه» (لا صوت الوسائط)
                    "alarmVolume" -> {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        result.success(100 * am.getStreamVolume(AudioManager.STREAM_ALARM) / am.getStreamMaxVolume(AudioManager.STREAM_ALARM))
                    }
                    "raiseAlarmVolume" -> {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        am.setStreamVolume(AudioManager.STREAM_ALARM, am.getStreamMaxVolume(AudioManager.STREAM_ALARM), AudioManager.FLAG_SHOW_UI)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("ERR", e.message, null)
            }
        }
    }

    private fun tryStart(i: Intent): Boolean = try {
        i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(i)
        true
    } catch (e: Exception) {
        false
    }

    private fun openAppSettings(): Boolean =
        tryStart(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:" + packageName)))

    private fun openAutostart(): Boolean {
        val screens = listOf(
            ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
            ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity"),
            ComponentName("com.hihonor.systemmanager", "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
            ComponentName("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"),
            ComponentName("com.oplus.safecenter", "com.oplus.safecenter.permission.startup.StartupAppListActivity"),
            ComponentName("com.oppo.safe", "com.oppo.safe.permission.startup.StartupAppListActivity"),
            ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
            ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"),
            ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"),
            ComponentName("com.transsion.phonemaster", "com.cyin.himgr.autostart.AutoStartActivity"),
            ComponentName("com.asus.mobilemanager", "com.asus.mobilemanager.entry.FunctionActivity"),
            ComponentName("com.letv.android.letvsafe", "com.letv.android.letvsafe.AutobootManageActivity"),
            ComponentName("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity"),
            ComponentName("com.samsung.android.sm", "com.samsung.android.sm.battery.ui.BatteryActivity")
        )
        for (c in screens) {
            if (tryStart(Intent().setComponent(c))) return true
        }
        return openAppSettings()
    }
}
''';

/// توقيع ثابت لنسخ أندرويد: بدونه يوقَّع كل بناء بمفتاح عشوائي فيرفض الهاتف تثبيت التحديث
/// فوق النسخة السابقة. المفتاح يأتي من سر المستودع DURAR_KEYSTORE (يُفك إلى مسار DURAR_KEYSTORE_PATH).
void _patchAndroidSigning() {
  final src = Platform.environment['DURAR_KEYSTORE_PATH'];
  if (src == null || src.isEmpty || !File(src).existsSync() || File(src).lengthSync() < 100) {
    stdout.writeln('• لا يوجد مفتاح توقيع ثابت (سر DURAR_KEYSTORE) — سيُستعمل مفتاح التطوير');
    return;
  }
  File(src).copySync('android/app/upload.p12');
  final kts = File('android/app/build.gradle.kts');
  final isKts = kts.existsSync();
  final file = isKts ? kts : File('android/app/build.gradle');
  if (!file.existsSync()) return;
  var s = file.readAsStringSync();
  if (s.contains('upload.p12')) return;
  const pass = 'durar-faridah-2026';
  final config = isKts
      ? '''
    signingConfigs {
        create("release") {
            storeFile = file("upload.p12")
            storePassword = "$pass"
            keyAlias = "durar"
            keyPassword = "$pass"
            storeType = "pkcs12"
        }
    }
'''
      : '''
    signingConfigs {
        release {
            storeFile = file("upload.p12")
            storePassword = "$pass"
            keyAlias = "durar"
            keyPassword = "$pass"
            storeType = "pkcs12"
        }
    }
''';
  s = s.replaceFirst(RegExp(r'\n(\s*)buildTypes\s*\{'), '\n${config.trimRight()}\n\n    buildTypes {');
  s = s.replaceAll(
      RegExp(r'signingConfig\s*=?\s*signingConfigs\.(debug|getByName\("debug"\))'),
      isKts ? 'signingConfig = signingConfigs.getByName("release")' : 'signingConfig = signingConfigs.release');
  file.writeAsStringSync(s);
  stdout.writeln('✓ توقيع ثابت لنسخ أندرويد (upload.p12)');
}

/// ينسخ أصوات الأذان والإقامة والذكر من sounds/ إلى مورد أندرويد res/raw لتكون أصوات الإشعارات.
/// (ليست ضمن أصول Flutter حتى لا تتكرر في التطبيق مرتين.)
void _copyAdhanSound() {
  final srcDir = Directory('sounds');
  if (!srcDir.existsSync()) return;
  final dir = Directory('android/app/src/main/res/raw')..createSync(recursive: true);
  final valid = RegExp(r'^[a-z][a-z0-9_]*\.mp3$'); // أسماء موارد أندرويد
  var copied = 0;
  for (final f in srcDir.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!valid.hasMatch(name)) continue;
    f.copySync('${dir.path}/$name');
    copied++;
  }
  // منع حذف الأصوات عند تصغير الموارد (تُستدعى بالاسم وقت التشغيل)
  File('${dir.path}/keep.xml').writeAsStringSync(
      '<?xml version="1.0" encoding="utf-8"?>\n'
      '<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@raw/*" />\n');
  stdout.writeln(copied == 0
      ? '• لا توجد ملفات أذان في sounds/ — سيستعمل الأذان صوت النظام'
      : '✓ أصوات الأذان والإقامة: $copied ملف → res/raw');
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
