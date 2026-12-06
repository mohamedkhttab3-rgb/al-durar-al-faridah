// يُشغَّل على محاكي أندرويد في GitHub Actions (انظر tools/run_alarm_test.sh):
// يتحقق أن تنبيه الأذان يُجدول فعلاً ويظهر في وقته بالثانية تقريباً وبقناة صوت المؤذن.
import 'package:al_durar_al_faridah/core/l10n/strings.dart';
import 'package:al_durar_al_faridah/core/services/notification_service.dart';
import 'package:al_durar_al_faridah/core/services/storage.dart';
import 'package:al_durar_al_faridah/features/prayer/prayer_controller.dart';
import 'package:al_durar_al_faridah/features/prayer/prayer_logic.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AndroidFlutterLocalNotificationsPlugin android;

  setUpAll(() async {
    await Storage.init();
    await NotificationService.instance.init();
    android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()!;
    // أندرويد 13+: إذن الإشعارات يُمنح من سكربت الاختبار (adb pm grant) — ننتظره
    for (var i = 0; i < 60 && !(await android.areNotificationsEnabled() ?? false); i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
  });

  testWidgets('sounds are bundled and exact alarms are allowed', (tester) async {
    final service = NotificationService.instance;
    // ignore: avoid_print
    print('ALARM-TEST bundled=${service.bundledMuezzins.length} notificationsEnabled='
        '${await android.areNotificationsEnabled()} exact=${await service.canScheduleExact()}');
    expect(service.bundledMuezzins.containsAll(NotificationService.allSounds), isTrue);
    expect(await android.areNotificationsEnabled(), isTrue);
    expect(await service.canScheduleExact(), isTrue, reason: 'exact alarms must be allowed');
  });

  testWidgets('enabling the adhan schedules a month of alerts', (tester) async {
    final c = PrayerController();
    await c.setLocation(lat: 24.7136, lng: 46.6753, place: 'الرياض', countryCode: 'SA');
    expect(await c.setAdhanOn(true), isTrue);
    await c.rescheduleAdhan(); // الجدولة تعمل في الخلفية — ننتظرها هنا
    final pending = await FlutterLocalNotificationsPlugin().pendingNotificationRequests();
    final adhan = pending.where((p) => p.id >= 2000 && p.id < 3000).length;
    final iqama = pending.where((p) => p.id >= 3000 && p.id < 4000).length;
    final azkar = pending.where((p) => p.id >= 4000 && p.id < 4900).length;
    // ignore: avoid_print
    print('ALARM-TEST pending adhan=$adhan iqama=$iqama azkar=$azkar total=${pending.length}');
    expect(adhan, greaterThanOrEqualTo(145));
    expect(iqama, greaterThanOrEqualTo(30));
    expect(azkar, greaterThanOrEqualTo(30));
    expect(pending.any((p) => p.id == 4900), isTrue);
    final st = NotificationService.instance.lastStatus!;
    // ignore: avoid_print
    print('ALARM-TEST status $st');
    expect(st['failed'], 0);
    expect(st['next'], isNotNull);
  });

  testWidgets('adhan and iqama fire on time', (tester) async {
    final service = NotificationService.instance;
    final t = S.forCode('ar');
    final at = DateTime.now().add(const Duration(seconds: 40));
    final iqamaAt = at.add(const Duration(seconds: 20));
    await service.scheduleAdhan([
      AdhanEvent(
        id: 2000,
        time: at,
        title: t.adhanTitle(t.prayerName(PrayerKind.fajr)),
        body: t.adhanBody('الرياض'),
        sound: 'fajr_makkah',
      ),
      AdhanEvent(
        id: 3000,
        time: iqamaAt,
        title: t.iqamaTitle(t.prayerName(PrayerKind.fajr)),
        body: t.iqamaBody,
        kind: AlertKind.iqama,
        sound: NotificationService.iqamaSound,
      ),
    ], withSound: true, t: t);

    DateTime? adhanShown, iqamaShown;
    while (DateTime.now().isBefore(iqamaAt.add(const Duration(seconds: 40)))) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final ids = (await android.getActiveNotifications()).map((a) => a.id).toSet();
      if (adhanShown == null && ids.contains(2000)) adhanShown = DateTime.now();
      if (iqamaShown == null && ids.contains(3000)) iqamaShown = DateTime.now();
      if (adhanShown != null && iqamaShown != null) break;
    }
    final channels = await android.getNotificationChannels() ?? const <AndroidNotificationChannel>[];
    final ch = channels.where((c) => c.id.startsWith('fajr_makkah_')).firstOrNull;
    // ignore: avoid_print
    print('ALARM-TEST adhan due=$at shown=$adhanShown '
        'delay=${adhanShown?.difference(at).inMilliseconds}ms | '
        'iqama due=$iqamaAt shown=$iqamaShown delay=${iqamaShown?.difference(iqamaAt).inMilliseconds}ms | '
        'channel=${ch?.id} playSound=${ch?.playSound} importance=${ch?.importance}');
    expect(adhanShown, isNotNull, reason: 'adhan notification never appeared');
    expect(adhanShown!.difference(at).inSeconds.abs(), lessThanOrEqualTo(5));
    expect(iqamaShown, isNotNull, reason: 'iqama notification never appeared');
    expect(iqamaShown!.difference(iqamaAt).inSeconds.abs(), lessThanOrEqualTo(10));
    expect(ch, isNotNull);
    expect(ch!.playSound, isTrue);
  });
}
