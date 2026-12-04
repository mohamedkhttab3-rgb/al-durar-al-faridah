import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings.dart';
import 'storage.dart';

/// إعداد تذكير يومي واحد.
class ReminderSetting {
  const ReminderSetting({required this.enabled, required this.minutesOfDay});

  final bool enabled;

  /// الوقت بالدقائق منذ منتصف الليل (مثال: 6:30 ← 390).
  final int minutesOfDay;

  int get hour => minutesOfDay ~/ 60;
  int get minute => minutesOfDay % 60;
}

/// حدث أذان واحد مجدول.
class AdhanEvent {
  const AdhanEvent({required this.id, required this.time, required this.title, required this.body, this.sound});

  /// صوت خاص بهذا الحدث (مثل أذان الفجر)؛ إن كان null أو غير متوفر يُستعمل صوت المؤذن المختار.
  final String? sound;
  final int id;
  final DateTime time;
  final String title;
  final String body;
}

/// الإشعارات المحلية لتذكير أذكار الصباح والمساء وللأذان (لا تحتاج إنترنت).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const _morningId = 1001;
  static const _eveningId = 1002;
  static const defaultMorning = 6 * 60; // 6:00 صباحاً
  static const defaultEvening = 17 * 60; // 5:00 مساءً

  /// بداية معرّفات إشعارات الأذان (2000 فما فوق).
  static const _adhanIdStart = 2000;

  /// أصوات المؤذنين المتاحة: يضعها صاحب التطبيق في assets/sounds/ (انظر README).
  /// المفتاح = اسم الملف دون الامتداد (وهو أيضاً اسم مورد أندرويد في res/raw).
  static const muezzins = ['adhan_makkah', 'adhan_madinah', 'adhan_cairo', 'adhan'];

  /// أذان الفجر (فيه «الصلاة خير من النوم») يُشغَّل وقت الفجر فقط.
  static const fajrSound = 'adhan_fajr';

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// المؤذنون الذين ضُمّنت ملفاتهم في هذه النسخة (أندرويد فقط).
  final Set<String> bundledMuezzins = {};

  bool get adhanSoundBundled => bundledMuezzins.isNotEmpty;

  /// المؤذنون المتاحون للاختيار (دون صوت الفجر المستقل).
  List<String> get selectableMuezzins =>
      muezzins.where(bundledMuezzins.contains).toList();

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!_supported) return;
    try {
      tzdata.initializeTimeZones();
      try {
        final name = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(name));
      } catch (_) {
        // نُبقي المنطقة الافتراضية إن تعذّر معرفة منطقة الجهاز.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // لا نطلب الإذن عند فتح التطبيق؛ نطلبه فقط حين يفعّل المستخدم التذكير.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings);
      _ready = true;
      if (Platform.isAndroid) {
        // صوت الأذان المخصص مدعوم على أندرويد فقط
        for (final m in [...muezzins, fajrSound]) {
          try {
            await rootBundle.load('assets/sounds/$m.mp3');
            bundledMuezzins.add(m);
          } catch (_) {}
        }
      }
      await applyAzkarReminders(); // إعادة الجدولة بعد التحديث أو إعادة التثبيت
    } catch (e) {
      debugPrint('NotificationService.init: $e');
    }
  }

  /// طلب إذن الإشعارات (أندرويد 13+ و iOS). يعيد true إن مُنح.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;
      final granted = await android.requestNotificationsPermission();
      // في أندرويد أقدم من 13 لا يوجد طلب إذن؛ نتحقق من أن الإشعارات غير معطّلة.
      return granted ?? await android.areNotificationsEnabled() ?? true;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(alert: true, badge: true, sound: true) ?? false;
    }
    return false;
  }

  ReminderSetting get morning => ReminderSetting(
        enabled: Storage.getBool(StorageKeys.reminderMorningOn, false),
        minutesOfDay: Storage.getInt(StorageKeys.reminderMorningMinutes, defaultMorning),
      );

  ReminderSetting get evening => ReminderSetting(
        enabled: Storage.getBool(StorageKeys.reminderEveningOn, false),
        minutesOfDay: Storage.getInt(StorageKeys.reminderEveningMinutes, defaultEvening),
      );

  Future<void> saveMorning(ReminderSetting s) async {
    await Storage.put(StorageKeys.reminderMorningOn, s.enabled);
    await Storage.put(StorageKeys.reminderMorningMinutes, s.minutesOfDay);
    await applyAzkarReminders();
  }

  Future<void> saveEvening(ReminderSetting s) async {
    await Storage.put(StorageKeys.reminderEveningOn, s.enabled);
    await Storage.put(StorageKeys.reminderEveningMinutes, s.minutesOfDay);
    await applyAzkarReminders();
  }

  /// يجدول أو يلغي التذكيرين حسب الإعدادات المحفوظة.
  Future<void> applyAzkarReminders() async {
    if (!_ready) return;
    // نص الإشعار بلغة الواجهة المحفوظة
    final t = S.forCode(Storage.getString(StorageKeys.languageCode) ?? 'ar');
    await _apply(_morningId, morning, t.notifMorningTitle, t.notifMorningBody, t);
    await _apply(_eveningId, evening, t.notifEveningTitle, t.notifEveningBody, t);
  }

  Future<void> _apply(int id, ReminderSetting s, String title, String body, S t) async {
    await _plugin.cancel(id);
    if (!s.enabled) return;

    final now = tz.TZDateTime.now(tz.local);
    var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, s.hour, s.minute);
    if (!at.isAfter(now)) at = at.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      at,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'azkar_reminders',
          t.notifChannel,
          channelDescription: t.notifChannelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      // تذكير غير دقيق بالثانية ⇒ لا حاجة لإذن «المنبّهات الدقيقة» في أندرويد.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // يتكرر يومياً في الوقت نفسه
    );
  }

  // ───────────── الأذان ─────────────

  /// هل يمكن جدولة منبّهات دقيقة (أندرويد 12+ يحتاج إذن «المنبّهات والتذكيرات»)؟
  Future<bool> canScheduleExact() async {
    if (!_ready || !Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.canScheduleExactNotifications() ?? true;
  }

  /// يفتح شاشة إذن المنبّهات الدقيقة في إعدادات النظام (أندرويد 12+).
  Future<bool> requestExactAlarms() async {
    if (!_ready || !Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestExactAlarmsPermission() ?? true;
  }

  NotificationDetails _adhanDetails(S t, {required bool withSound, String? muezzin}) {
    final choices = selectableMuezzins;
    final m = (muezzin != null && bundledMuezzins.contains(muezzin))
        ? muezzin
        : (choices.isEmpty ? null : choices.first);
    final custom = withSound && m != null;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        // لكل مؤذن قناة مستقلة (صوت القناة لا يتغير بعد إنشائها في أندرويد)
        custom ? '${m}_v1' : 'adhan_default_v1',
        t.adhanChannel,
        channelDescription: t.adhanChannelDesc,
        importance: Importance.max,
        priority: Priority.max,
        playSound: withSound,
        sound: (withSound && m != null) ? RawResourceAndroidNotificationSound(m) : null,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(presentSound: withSound),
    );
  }

  /// يستبدل كل إشعارات الأذان المجدولة بالقائمة [events] (قائمة فارغة = إلغاء الكل).
  Future<void> scheduleAdhan(List<AdhanEvent> events,
      {required bool withSound, required S t, String? muezzin}) async {
    if (!_ready) return;
    // المعرّفات المستعملة: 2000 + يوم×10 + رقم الصلاة (حتى 14 يوماً)
    for (var id = _adhanIdStart; id < _adhanIdStart + 200; id++) {
      await _plugin.cancel(id);
    }
    if (events.isEmpty) return;

    final exact = await canScheduleExact();
    final cache = <String?, NotificationDetails>{};
    final now = DateTime.now();
    for (final e in events) {
      if (!e.time.isAfter(now)) continue;
      try {
        await _plugin.zonedSchedule(
          e.id,
          e.title,
          e.body,
          tz.TZDateTime.from(e.time, tz.local),
          cache.putIfAbsent(e.sound, () => _adhanDetails(t, withSound: withSound, muezzin: e.sound ?? muezzin)),
          androidScheduleMode:
              exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (err) {
        debugPrint('scheduleAdhan ${e.id}: $err');
      }
    }
  }

  /// إشعار فوري لتجربة صوت الأذان.
  Future<void> showAdhanTest({required bool withSound, required S t, String? muezzin}) async {
    if (!_ready) return;
    await _plugin.show(
      _adhanIdStart + 900,
      t.adhanTestTitle,
      t.adhanTestBody,
      _adhanDetails(t, withSound: withSound, muezzin: muezzin),
    );
  }
}
