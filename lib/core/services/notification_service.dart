import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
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

/// نوع التنبيه المرتبط بالصلاة.
enum AlertKind { adhan, iqama, afterAzkar }

/// تنبيه واحد مجدول (أذان أو إقامة أو أذكار بعد الصلاة).
class AdhanEvent {
  const AdhanEvent({
    required this.id,
    required this.time,
    required this.title,
    required this.body,
    this.kind = AlertKind.adhan,
    this.sound,
    this.payload,
    this.label,
  });

  /// اسم الصلاة (الظهر، الجمعة...) لعرضه في العد التنازلي؛ للأذان فقط.
  final String? label;

  final int id;
  final DateTime time;
  final String title;
  final String body;
  final AlertKind kind;

  /// اسم ملف الصوت (دون الامتداد) أو null لصوت النظام.
  final String? sound;

  /// ما يُفتح عند الضغط على الإشعار، مثل 'azkar:25'.
  final String? payload;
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

  /// أذان باقي الصلوات (الظهر، العصر، المغرب، العشاء). المفتاح = اسم الملف في sounds/
  /// وهو أيضاً اسم مورد أندرويد في res/raw (حروف إنجليزية صغيرة وأرقام وشرطة سفلية فقط).
  static const muezzins = [
    'adhan_makkah',
    'adhan_dosari',
    'adhan_madinah',
    'adhan_quds',
    'adhan_cairo',
    'adhan_refaat',
    'adhan_abdulbasit',
    'adhan_abdulbasit2',
    'adhan_minshawi',
    'adhan_mustafa',
    'adhan_husary',
    'adhan_banna',
  ];

  /// أذان الفجر (فيه «الصلاة خير من النوم»): يُشغَّل وقت الفجر فقط.
  static const fajrMuezzins = [
    'fajr_makkah',
    'fajr_madinah',
    'fajr_egypt',
    'fajr_tobar',
    'fajr_alafasy',
    'fajr_dosari',
    'fajr_majlad',
  ];

  /// صوت الإقامة.
  static const iqamaSound = 'iqama';

  /// أذكار التذكير الدوري (كل ربع/نصف ساعة/ساعة) — نصوص صحيحة مشهورة.
  static const dhikrTexts = [
    'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ',
    'لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ، وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ',
    'سُبْحَانَ اللَّهِ، وَالْحَمْدُ لِلَّهِ، وَلَا إِلَهَ إِلَّا اللَّهُ، وَاللَّهُ أَكْبَرُ',
    'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
    'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
  ];

  /// تسجيل صوتي لكل ذكر بالترتيب نفسه (ملف sounds/dhikr_N.mp3) — يُضاف عند توفر التسجيلات.
  /// الذكر الذي ليس له تسجيل يُنبَّه بصوت الإشعار العادي.
  static const dhikrSounds = <String>[];

  /// كل الأصوات (لنسخها وفحص وجودها).
  static const allSounds = [...muezzins, ...fajrMuezzins, iqamaSound, ...dhikrSounds];

  /// بداية ونهاية معرّفات تنبيهات الصلاة (أذان 2000+، إقامة 3000+، أذكار 4000+).
  static const _prayerIdEnd = 5000;

  /// يُضبط عند الضغط على إشعار يفتح شاشة (مثل أذكار بعد الصلاة).
  final ValueNotifier<String?> tapPayload = ValueNotifier<String?>(null);

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  /// الأصوات التي ضُمّنت ملفاتها في هذه النسخة (أندرويد فقط).
  final Set<String> bundledMuezzins = {};

  bool get adhanSoundBundled => bundledMuezzins.isNotEmpty;

  /// بصمة مجموعة الأصوات المضمّنة (جزء من معرّف قناة كل صوت).
  String _soundSet = 's0';

  static String _hash(String text) {
    var h = 0x811c9dc5;
    for (final c in text.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return 's${h.toRadixString(36)}';
  }

  /// مؤذنو باقي الصلوات المتاحون.
  List<String> get selectableMuezzins => muezzins.where(bundledMuezzins.contains).toList();

  /// مؤذنو الفجر المتاحون.
  List<String> get selectableFajr => fajrMuezzins.where(bundledMuezzins.contains).toList();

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
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (r) => tapPayload.value = r.payload,
      );
      _ready = true;
      try {
        final launch = await _plugin.getNotificationAppLaunchDetails();
        if (launch?.didNotificationLaunchApp ?? false) {
          tapPayload.value = launch!.notificationResponse?.payload;
        }
      } catch (_) {}
      if (Platform.isAndroid) {
        // صوت الأذان المخصص مدعوم على أندرويد فقط
        try {
          // الأصوات تُنسخ إلى res/raw عند البناء (من مجلد sounds/؛ اختبار sounds_test يضمن وجود كل ملف)
          bundledMuezzins.addAll(allSounds);
          // أندرويد يحفظ صوت القناة برقم المورد، وأرقام res/raw تتغير إذا أُضيفت ملفات أو حُذفت؛
          // لذلك يتغير معرّف القنوات مع مجموعة الأصوات، وتُحذف القنوات القديمة.
          _soundSet = _hash(([...allSounds]..sort()).join('|'));
          final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
          for (final ch in await android?.getNotificationChannels() ?? const <AndroidNotificationChannel>[]) {
            final id = ch.id;
            final ours = id.startsWith('adhan_') || id.startsWith('fajr_') || id.startsWith('iqama') || id.startsWith('dhikr_');
            final isDefault = id == 'adhan_default_v1' || id == 'iqama_default_v1' || id == 'dhikr_default_v1';
            if (ours && !isDefault && !id.endsWith('_$_soundSet')) {
              await android?.deleteNotificationChannel(id);
            }
          }
        } catch (e) {
          debugPrint('NotificationService sounds: $e');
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
    await _apply(_morningId, morning, t.notifMorningTitle, t.notifMorningBody, t, 'azkar:morning');
    await _apply(_eveningId, evening, t.notifEveningTitle, t.notifEveningBody, t, 'azkar:evening');
    await applyDhikrReminders();
  }

  // ───────────── الذكر الدوري (كل ربع/نصف ساعة/ساعة) ─────────────

  static const _dhikrIdStart = 5000; // حتى 5095 (96 موعداً يومياً كحد أقصى)

  bool get dhikrOn => Storage.getBool(StorageKeys.dhikrOn, true); // مفعّل افتراضياً
  int get dhikrInterval => Storage.getInt(StorageKeys.dhikrInterval, 30);
  int get dhikrFrom => Storage.getInt(StorageKeys.dhikrFrom, 7 * 60);
  int get dhikrTo => Storage.getInt(StorageKeys.dhikrTo, 22 * 60);

  Future<void> saveDhikr({bool? on, int? interval, int? from, int? to}) async {
    if (on != null) await Storage.put(StorageKeys.dhikrOn, on);
    if (interval != null) await Storage.put(StorageKeys.dhikrInterval, interval);
    if (from != null) await Storage.put(StorageKeys.dhikrFrom, from);
    if (to != null) await Storage.put(StorageKeys.dhikrTo, to);
    await applyDhikrReminders();
  }

  /// مواعيد يومية متكررة (كل يوم في الوقت نفسه) من [dhikrFrom] إلى [dhikrTo] كل [dhikrInterval] دقيقة،
  /// تتناوب فيها الأذكار. تعمل دون فتح التطبيق.
  Future<void> applyDhikrReminders() async {
    if (!_ready) return;
    for (var i = 0; i < 96; i++) {
      await _plugin.cancel(_dhikrIdStart + i);
    }
    if (!dhikrOn) return;
    final t = S.forCode(Storage.getString(StorageKeys.languageCode) ?? 'ar');
    final step = dhikrInterval.clamp(15, 180).toInt();
    final now = tz.TZDateTime.now(tz.local);
    var slot = 0;
    for (var m = dhikrFrom; m <= dhikrTo && slot < 96; m += step, slot++) {
      final k = slot % dhikrTexts.length;
      final sound = k < dhikrSounds.length ? dhikrSounds[k] : null;
      var at = tz.TZDateTime(tz.local, now.year, now.month, now.day, m ~/ 60, m % 60);
      if (!at.isAfter(now)) at = at.add(const Duration(days: 1));
      try {
        await _plugin.zonedSchedule(
          _dhikrIdStart + slot,
          t.dhikrNotifTitle,
          dhikrTexts[k],
          at,
          NotificationDetails(
            android: AndroidNotificationDetails(
              sound != null ? '${sound}_$_soundSet' : 'dhikr_default_v1',
              t.dhikrChannel,
              channelDescription: t.dhikrChannelDesc,
              importance: Importance.high,
              priority: Priority.high,
              sound: sound != null ? RawResourceAndroidNotificationSound(sound) : null,
              styleInformation: BigTextStyleInformation(dhikrTexts[k]),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time, // يتكرر يومياً
        );
      } catch (e) {
        debugPrint('dhikr $slot: $e');
      }
    }
  }

  Future<void> _apply(int id, ReminderSetting s, String title, String body, S t, String payload) async {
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
      payload: payload,
    );
  }

  // ───────────── الأذان ─────────────

  /// هل يمكن جدولة منبّهات دقيقة (أندرويد 12+ يحتاج إذن «المنبّهات والتذكيرات»)؟
  Future<bool> canScheduleExact() async {
    if (!_ready || !Platform.isAndroid) return true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return false;
    }
  }

  /// يفتح شاشة إذن المنبّهات الدقيقة في إعدادات النظام (أندرويد 12+).
  Future<bool> requestExactAlarms() async {
    if (!_ready || !Platform.isAndroid) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestExactAlarmsPermission() ?? true;
  }

  NotificationDetails _details(S t, {required AlertKind kind, required bool withSound, String? sound}) {
    final custom = withSound && sound != null && bundledMuezzins.contains(sound);
    switch (kind) {
      case AlertKind.afterAzkar:
        return NotificationDetails(
          android: AndroidNotificationDetails(
            'after_prayer_azkar',
            t.afterAzkarChannel,
            channelDescription: t.afterAzkarSubtitle,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        );
      case AlertKind.adhan:
      case AlertKind.iqama:
        final isIqama = kind == AlertKind.iqama;
        return NotificationDetails(
          android: AndroidNotificationDetails(
            // لكل صوت قناة مستقلة (صوت القناة لا يتغير بعد إنشائها في أندرويد)
            custom ? '${sound}_$_soundSet' : (isIqama ? 'iqama_default_v1' : 'adhan_default_v1'),
            custom ? t.soundChannelName(sound!) : (isIqama ? t.iqamaChannel : t.adhanChannel),
            channelDescription: isIqama ? t.iqamaSubtitle : t.adhanChannelDesc,
            importance: Importance.max,
            priority: Priority.max,
            playSound: withSound,
            sound: custom ? RawResourceAndroidNotificationSound(sound!) : null,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            category: AndroidNotificationCategory.alarm,
          ),
          iOS: DarwinNotificationDetails(presentSound: withSound),
        );
    }
  }

  /// يلغي كل تنبيهات الصلاة المجدولة (أذان/إقامة/أذكار).
  Future<void> _cancelPrayerAlerts() async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (p.id >= _adhanIdStart && p.id < _prayerIdEnd) await _plugin.cancel(p.id);
      }
    } catch (_) {
      for (var id = _adhanIdStart; id < _prayerIdEnd; id++) {
        if (id % 1000 < 200) await _plugin.cancel(id);
      }
    }
  }

  /// يستبدل كل تنبيهات الصلاة المجدولة بالقائمة [events] (قائمة فارغة = إلغاء الكل).
  Future<void> scheduleAdhan(List<AdhanEvent> events, {required bool withSound, required S t}) async {
    if (!_ready) return;
    await _cancelPrayerAlerts();
    await _updateCountdown(events, t);
    if (events.isEmpty) return;

    final exact = await canScheduleExact();
    final now = DateTime.now();
    var ok = 0, failed = 0;
    String? lastError;
    AdhanEvent? next;
    for (final e in events) {
      if (!e.time.isAfter(now)) continue;
      if (await _schedule(e, t, withSound: withSound, exact: exact, onError: (err) => lastError = err)) {
        ok++;
        if (e.kind == AlertKind.adhan && (next == null || e.time.isBefore(next.time))) next = e;
      } else {
        failed++;
      }
    }
    // سجلّ آخر جدولة يظهر في شاشة المواقيت («حالة الأذان») للتشخيص على الجهاز نفسه
    await Storage.put(
      _statusKey,
      jsonEncode({
        'at': now.millisecondsSinceEpoch,
        'ok': ok,
        'failed': failed,
        'exact': exact,
        if (next != null) 'next': next.time.millisecondsSinceEpoch,
        if (next != null) 'nextTitle': next.title,
        if (lastError != null) 'error': lastError,
      }),
    );
  }

  static const _statusKey = 'alerts_status_v1';

  // ───────────── العد التنازلي للصلاة القادمة (أندرويد) ─────────────

  static const _countdownId = 4500; // داخل نطاق تنبيهات الصلاة فيُلغى ويُعاد عند كل جدولة

  /// إشعار دائم يعرض الوقت المتبقي على الأذان القادم بعدّاد حيّ يعمل حتى والتطبيق مغلق.
  /// عند حلول الأذان القادم يُجدول تلقائياً عرض الصلاة التي تليه (تنبيه واحد فقط).
  Future<void> _updateCountdown(List<AdhanEvent> events, S t) async {
    if (!_ready || !Platform.isAndroid) return;
    try {
      final now = DateTime.now();
      final upcoming = events
          .where((e) => e.kind == AlertKind.adhan && e.label != null && e.time.isAfter(now))
          .toList()
        ..sort((a, b) => a.time.compareTo(b.time));
      if (upcoming.isEmpty) return;
      final first = upcoming.first;
      await _plugin.show(
        _countdownId,
        t.countdownTitle(first.label!),
        t.countdownBody,
        _countdownDetails(t, first),
      );
      if (upcoming.length > 1) {
        // عند حلول الأذان الأول يُستبدل الإشعار بعدّاد الصلاة التي تليه
        final later = upcoming[1];
        await _plugin.zonedSchedule(
          _countdownId,
          t.countdownTitle(later.label!),
          t.countdownBody,
          tz.TZDateTime.from(first.time, tz.local),
          _countdownDetails(t, later),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (e) {
      debugPrint('NotificationService countdown: $e');
    }
  }

  /// تفاصيل الإشعار الدائم: بلا صوت ولا اهتزاز، ولا يُزال بالسحب، ومعه عدّاد حيّ حتى وقت الأذان.
  NotificationDetails _countdownDetails(S t, AdhanEvent e) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'prayer_countdown',
        t.countdownChannel,
        channelDescription: t.countdownChannelDesc,
        importance: Importance.low,
        priority: Priority.low,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
        playSound: false,
        enableVibration: false,
        category: AndroidNotificationCategory.status,
        showWhen: true,
        when: e.time.millisecondsSinceEpoch,
        usesChronometer: true,
        chronometerCountDown: true,
      ),
    );
  }

  /// آخر جدولة: عدد التنبيهات وأقرب أذان وآخر خطأ (إن وُجد).
  Map<String, dynamic>? get lastStatus {
    final raw = Storage.getString(_statusKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// يجدول تنبيهاً واحداً؛ إن رفض النظام نوع المنبّه يُجرَّب الأضعف منه.
  Future<bool> _schedule(AdhanEvent e, S t,
      {required bool withSound, required bool exact, void Function(String)? onError}) async {
    // الأذان: منبّه «ساعة» (setAlarmClock) — أدق وأثبت أنواع المنبّهات، لا يؤخّره توفير الطاقة.
    // الإقامة والأذكار: منبّه دقيق عادي. وإن لم يُسمح بالدقيق: غير دقيق.
    final modes = <AndroidScheduleMode>[
      if (exact && e.kind == AlertKind.adhan) AndroidScheduleMode.alarmClock,
      if (exact) AndroidScheduleMode.exactAllowWhileIdle,
      AndroidScheduleMode.inexactAllowWhileIdle,
    ];
    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          e.id,
          e.title,
          e.body,
          tz.TZDateTime.from(e.time, tz.local),
          _details(t, kind: e.kind, withSound: withSound, sound: e.sound),
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          payload: e.payload,
        );
        return true;
      } catch (err) {
        debugPrint('schedule ${e.id} ($mode): $err');
        onError?.call('$mode: $err');
      }
    }
    return false;
  }

  /// تجربة حقيقية: أذان مجدول بعد دقيقة بنفس طريقة أذان الصلاة (لإغلاق التطبيق والشاشة والتأكد).
  Future<DateTime?> scheduleTestInOneMinute({required bool withSound, required S t, String? sound}) async {
    if (!_ready) return null;
    final at = DateTime.now().add(const Duration(minutes: 1));
    lastTestError = null;
    final ok = await _schedule(
      AdhanEvent(id: 1950, time: at, title: t.adhanTestTitle, body: t.adhanTestScheduledBody, sound: sound),
      t,
      withSound: withSound,
      exact: await canScheduleExact(),
      onError: (e) => lastTestError = e,
    );
    return ok ? at : null;
  }

  /// آخر خطأ في تجربة الدقيقة (للتشخيص).
  String? lastTestError;

  /// هل الإشعارات مسموحة للتطبيق؟
  Future<bool> notificationsAllowed() async {
    if (!_ready) return false;
    if (!Platform.isAndroid) return true;
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      return await android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return true;
    }
  }

  /// إشعار فوري لتجربة صوت (أذان أو أذان الفجر أو الإقامة).
  Future<void> showAdhanTest({required bool withSound, required S t, String? sound}) async {
    if (!_ready) return;
    await _plugin.show(
      _adhanIdStart + 900,
      t.adhanTestTitle,
      sound == null ? t.adhanTestBody : t.muezzinName(sound),
      _details(t,
          kind: sound == iqamaSound ? AlertKind.iqama : AlertKind.adhan, withSound: withSound, sound: sound),
    );
  }

  /// يوقف صوت التجربة.
  Future<void> stopTest() => _plugin.cancel(_adhanIdStart + 900);
}
