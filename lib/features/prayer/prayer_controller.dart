import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/l10n/strings.dart';
import '../../core/prayer/adhan/adhan_base.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage.dart';
import 'city_db.dart';
import 'prayer_logic.dart';

enum LocateResult { ok, serviceOff, denied, deniedForever, failed }

/// إعدادات مواقيت الصلاة والأذان وحسابها. يعمل بلا إنترنت.
class PrayerController extends ChangeNotifier {
  PrayerController() {
    _lat = Storage.getDouble(StorageKeys.prayerLat, double.nan);
    _lng = Storage.getDouble(StorageKeys.prayerLng, double.nan);
    _place = Storage.getString(StorageKeys.prayerPlace) ?? '';
    _country = Storage.getString(StorageKeys.prayerCountry);
    _methodKey = Storage.getString(StorageKeys.prayerMethod) ?? 'auto';
    _madhabKey = Storage.getString(StorageKeys.prayerMadhab) ?? 'auto';
    _adhanOn = Storage.getBool(StorageKeys.prayerAdhanOn, false);
    _adhanSound = Storage.getBool(StorageKeys.prayerAdhanSound, true);
    _muezzin = Storage.getString(StorageKeys.prayerMuezzin) ?? 'adhan_makkah';
    _fajrMuezzin = Storage.getString(StorageKeys.prayerFajrMuezzin) ?? 'fajr_makkah';
    _iqamaOn = Storage.getBool(StorageKeys.prayerIqamaOn, true);
    _afterAzkarOn = Storage.getBool(StorageKeys.prayerAfterAzkarOn, true);
    for (final k in PrayerKind.values) {
      _iqamaMinutes[k] = Storage.getInt(StorageKeys.prayerIqama(k.name), defaultIqama[k]!).clamp(1, 60).toInt();
    }
    final saved = Storage.getStringList(StorageKeys.prayerAdhanPrayers);
    _adhanPrayers = saved.isEmpty && !Storage.getBool('${StorageKeys.prayerAdhanPrayers}_set', false)
        ? PrayerKind.values.toSet()
        : saved.map((k) => PrayerKind.values.where((p) => p.name == k)).expand((e) => e).toSet();
    _hijriAdjust = Storage.getInt(StorageKeys.hijriAdjust, 0).clamp(-2, 2).toInt();
  }

  late double _lat;
  late double _lng;
  late String _place;
  String? _country;
  late String _methodKey;
  late String _madhabKey;
  late bool _adhanOn;
  late bool _adhanSound;
  late String _muezzin;
  late String _fajrMuezzin;
  late bool _iqamaOn;
  late bool _afterAzkarOn;
  final Map<PrayerKind, int> _iqamaMinutes = {};

  /// المدة الافتراضية بين الأذان والإقامة (بالدقائق) — المعمول به في أكثر المساجد.
  static const defaultIqama = {
    PrayerKind.fajr: 25,
    PrayerKind.dhuhr: 20,
    PrayerKind.asr: 20,
    PrayerKind.maghrib: 10,
    PrayerKind.isha: 20,
  };

  /// المدة من الإقامة إلى انتهاء الصلاة تقريباً (لتذكير أذكار ما بعد الصلاة).
  static const _prayerLength = Duration(minutes: 10);
  late Set<PrayerKind> _adhanPrayers;
  late int _hijriAdjust;

  bool get hasLocation => !_lat.isNaN && !_lng.isNaN;
  double get latitude => _lat;
  double get longitude => _lng;
  String get place => _place;
  String? get countryCode => _country;

  /// 'auto' أو مفتاح طريقة الحساب.
  String get methodKey => _methodKey;
  String get madhabKey => _madhabKey;
  bool get adhanOn => _adhanOn;
  bool get adhanSound => _adhanSound;

  /// مؤذن باقي الصلوات (مفتاح من NotificationService.muezzins).
  String get muezzin => _pick(_muezzin, NotificationService.instance.selectableMuezzins);

  /// مؤذن الفجر (مفتاح من NotificationService.fajrMuezzins).
  String get fajrMuezzin => _pick(_fajrMuezzin, NotificationService.instance.selectableFajr);

  /// يعيد [key] إن كان صوته متاحاً، وإلا أول صوت متاح.
  static String _pick(String key, List<String> available) =>
      available.contains(key) || available.isEmpty ? key : available.first;

  Future<void> setMuezzin(String key) async {
    _muezzin = key;
    await Storage.put(StorageKeys.prayerMuezzin, key);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setFajrMuezzin(String key) async {
    _fajrMuezzin = key;
    await Storage.put(StorageKeys.prayerFajrMuezzin, key);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  bool get iqamaOn => _iqamaOn;
  bool get afterAzkarOn => _afterAzkarOn;
  int iqamaMinutes(PrayerKind k) => _iqamaMinutes[k] ?? defaultIqama[k]!;

  Future<void> setIqamaOn(bool v) async {
    _iqamaOn = v;
    await Storage.put(StorageKeys.prayerIqamaOn, v);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setIqamaMinutes(PrayerKind k, int minutes) async {
    _iqamaMinutes[k] = minutes.clamp(1, 60).toInt();
    await Storage.put(StorageKeys.prayerIqama(k.name), _iqamaMinutes[k]!);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setAfterAzkarOn(bool v) async {
    _afterAzkarOn = v;
    await Storage.put(StorageKeys.prayerAfterAzkarOn, v);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  /// أول تشغيل بعد التحديث: تفعيل تنبيهات الأذان والإقامة والأذكار مرة واحدة.
  /// يعيد true إن فُعّلت (أي مُنح إذن الإشعارات).
  Future<bool> enableAlertsOnce() async {
    if (Storage.getBool(StorageKeys.alertsDefaultsDone, false)) return false;
    await Storage.put(StorageKeys.alertsDefaultsDone, true);
    final service = NotificationService.instance;
    if (!await service.requestPermission()) return false;
    _adhanOn = true;
    _iqamaOn = true;
    _afterAzkarOn = true;
    await Storage.put(StorageKeys.prayerAdhanOn, true);
    await Storage.put(StorageKeys.prayerIqamaOn, true);
    await Storage.put(StorageKeys.prayerAfterAzkarOn, true);
    final m = service.morning, e = service.evening;
    if (!m.enabled) await service.saveMorning(ReminderSetting(enabled: true, minutesOfDay: m.minutesOfDay));
    if (!e.enabled) await service.saveEvening(ReminderSetting(enabled: true, minutesOfDay: e.minutesOfDay));
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
    return true;
  }
  Set<PrayerKind> get adhanPrayers => Set.unmodifiable(_adhanPrayers);

  /// تعديل التاريخ الهجري بالأيام (-2…+2) لمن يخالف بلده تقويم أم القرى.
  int get hijriAdjust => _hijriAdjust;

  PrayerMethod get effectiveMethod =>
      PrayerLogic.methodByKey(_methodKey == 'auto' ? PrayerLogic.autoMethodKey(_country) : _methodKey);

  Madhab get effectiveMadhab => switch (_madhabKey) {
        'hanafi' => Madhab.hanafi,
        'shafi' => Madhab.shafi,
        _ => PrayerLogic.autoMadhab(_country),
      };

  PrayerDay? dayFor(DateTime day) {
    if (!hasLocation) return null;
    try {
      return PrayerLogic.compute(
        latitude: _lat,
        longitude: _lng,
        day: day,
        methodKey: effectiveMethod.key,
        madhab: effectiveMadhab,
        hijriAdjust: _hijriAdjust,
      );
    } catch (e) {
      debugPrint('PrayerController.dayFor: $e');
      return null;
    }
  }

  /// الصلاة القادمة (اليوم أو غداً).
  NextPrayer? nextPrayer([DateTime? now]) {
    final t = now ?? DateTime.now();
    final today = dayFor(t);
    final tomorrow = dayFor(t.add(const Duration(days: 1)));
    if (today == null || tomorrow == null) return null;
    return PrayerLogic.next([today, tomorrow], t);
  }

  // ───────────── الموقع ─────────────

  Future<void> setLocation({
    required double lat,
    required double lng,
    required String place,
    String? countryCode,
  }) async {
    _lat = lat;
    _lng = lng;
    _place = place;
    _country = countryCode;
    await Storage.put(StorageKeys.prayerLat, lat);
    await Storage.put(StorageKeys.prayerLng, lng);
    await Storage.put(StorageKeys.prayerPlace, place);
    if (countryCode == null) {
      await Storage.remove(StorageKeys.prayerCountry);
    } else {
      await Storage.put(StorageKeys.prayerCountry, countryCode);
    }
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  /// يحدد الموقع بالـ GPS (يعمل بلا إنترنت) ثم يسمّيه بأقرب مدينة في القاعدة المضمّنة.
  Future<LocateResult> useGps(S s) async {
    try {
      Position? pos;
      if (kIsWeb) {
        // المتصفح يطلب الإذن بنفسه عند أول طلب للموقع
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 25)),
          );
        } catch (e) {
          debugPrint('PrayerController.useGps(web): $e');
          return LocateResult.denied;
        }
      }
      if (!kIsWeb) {
        if (!await Geolocator.isLocationServiceEnabled()) return LocateResult.serviceOff;
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied) return LocateResult.denied;
        if (perm == LocationPermission.deniedForever) return LocateResult.deniedForever;
        try {
          pos = await Geolocator.getLastKnownPosition(); // فوري إن كان معروفاً
        } catch (_) {}
      }
      if (pos == null) {
        try {
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)),
          );
        } catch (_) {
          // داخل المباني قد يتأخر الـ GPS: نكتفي بدقة الشبكة (تكفي لمواقيت المدينة)
          pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(accuracy: LocationAccuracy.lowest, timeLimit: Duration(seconds: 20)),
          );
        }
      }
      if (pos == null) return LocateResult.failed;

      // من هنا الموقع معروف: أي خطأ في التسمية لا يُعدّ فشلاً في تحديد الموقع
      String name = '${pos.latitude.toStringAsFixed(2)}°, ${pos.longitude.toStringAsFixed(2)}°';
      String? country;
      try {
        final db = await CityDb.load();
        final near = db.nearest(pos.latitude, pos.longitude);
        if (near != null && near.$2 <= 120) {
          name = near.$1.label(s.isAr);
          country = near.$1.countryCode;
        } else {
          country = near != null && near.$2 <= 600 ? near.$1.countryCode : null;
        }
      } catch (e) {
        debugPrint('PrayerController.useGps(name): $e');
      }
      await setLocation(lat: pos.latitude, lng: pos.longitude, place: name, countryCode: country);
      return LocateResult.ok;
    } catch (e) {
      debugPrint('PrayerController.useGps: $e');
      return LocateResult.failed;
    }
  }

  // ───────────── الإعدادات ─────────────

  Future<void> setMethod(String key) async {
    _methodKey = key;
    await Storage.put(StorageKeys.prayerMethod, key);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setMadhab(String key) async {
    _madhabKey = key;
    await Storage.put(StorageKeys.prayerMadhab, key);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setHijriAdjust(int days) async {
    _hijriAdjust = days.clamp(-2, 2).toInt();
    await Storage.put(StorageKeys.hijriAdjust, _hijriAdjust);
    notifyListeners();
  }

  Future<void> setAdhanSound(bool value) async {
    _adhanSound = value;
    await Storage.put(StorageKeys.prayerAdhanSound, value);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  Future<void> setAdhanPrayer(PrayerKind kind, bool value) async {
    value ? _adhanPrayers.add(kind) : _adhanPrayers.remove(kind);
    await Storage.put(StorageKeys.prayerAdhanPrayers, _adhanPrayers.map((p) => p.name).toList());
    await Storage.put('${StorageKeys.prayerAdhanPrayers}_set', true);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
  }

  /// تفعيل/إيقاف تنبيه الأذان. عند التفعيل يُطلب إذن الإشعارات أولاً.
  /// يعيد false إذا رُفض الإذن.
  Future<bool> setAdhanOn(bool value) async {
    if (value) {
      final granted = await NotificationService.instance.requestPermission();
      if (!granted) return false;
    }
    _adhanOn = value;
    await Storage.put(StorageKeys.prayerAdhanOn, value);
    notifyListeners();
    unawaited(rescheduleAdhan()); // في الخلفية: لا تنتظر الواجهة جدولة ~200 منبّه
    return true;
  }

  // ───────────── جدولة الأذان ─────────────

  /// عدد أيام الأذان المجدولة مقدماً، وعدد أيام الإقامة والأذكار.
  /// أندرويد: أذان 30 يوماً (150 منبّهاً) + إقامة/أذكار 7 أيام — أقل من حد 500 منبّه لبعض الأجهزة.
  /// iOS: 64 إشعاراً معلّقاً فقط (منها تذكيرا الصباح والمساء وتنبيه التجديد).
  (int, int) _window() {
    final n = _adhanPrayers.length;
    final extras = (_iqamaOn ? 1 : 0) + (_afterAzkarOn ? 1 : 0);
    if (defaultTargetPlatform != TargetPlatform.iOS) return (30, 7);
    if (n == 0) return (1, 1);
    final days = (61 ~/ (n * (1 + extras))).clamp(1, 12).toInt();
    return (days, days);
  }

  /// يعيد جدولة تنبيهات الأذان والإقامة وأذكار ما بعد الصلاة للأيام القادمة.
  /// يُستدعى عند فتح التطبيق وعند تغيّر أي إعداد. لا يرمي أخطاء أبداً.
  Future<void> rescheduleAdhan() {
    // جدولة واحدة في كل مرة؛ إن تغيّر إعداد أثناءها تُعاد مرة بعدها بأحدث الإعدادات
    if (_running != null) {
      _again = true;
      return _running!;
    }
    final run = () async {
      do {
        _again = false;
        try {
          await _reschedule();
        } catch (e) {
          debugPrint('PrayerController.rescheduleAdhan: $e');
        }
      } while (_again);
    }();
    _running = run.whenComplete(() => _running = null);
    return _running!;
  }

  Future<void>? _running;
  bool _again = false;

  Future<void> _reschedule() async {
    final service = NotificationService.instance;
    final t = S.forCode(Storage.getString(StorageKeys.languageCode) ?? 'ar');
    if (!_adhanOn || !hasLocation) {
      await service.scheduleAdhan(const [], withSound: false, t: t);
      return;
    }
    final (adhanDays, extraDays) = _window();
    final now = DateTime.now();
    final events = <AdhanEvent>[];
    DateTime? lastAdhan;
    for (var d = 0; d < adhanDays; d++) {
      final day = dayFor(now.add(Duration(days: d)));
      if (day == null) continue;
      for (final kind in PrayerKind.values) {
        if (!_adhanPrayers.contains(kind)) continue;
        final time = day.timeOf(kind);
        // صلاة الجمعة: لا إقامة بعد مدة ثابتة (تسبقها الخطبة)
        final jumuah = kind == PrayerKind.dhuhr && time.weekday == DateTime.friday;
        final name = jumuah ? t.jumuah : t.prayerName(kind);
        final slot = d * 10 + kind.index;
        events.add(AdhanEvent(
          id: 2000 + slot,
          time: time,
          title: t.adhanTitle(name),
          body: t.adhanBody(_place),
          sound: kind == PrayerKind.fajr ? fajrMuezzin : muezzin,
          label: name,
        ));
        lastAdhan = time;
        if (d >= extraDays) continue;
        final iqama = time.add(Duration(minutes: iqamaMinutes(kind)));
        if (_iqamaOn && !jumuah) {
          events.add(AdhanEvent(
            id: 3000 + slot,
            time: iqama,
            title: t.iqamaTitle(name),
            body: t.iqamaBody,
            kind: AlertKind.iqama,
            sound: NotificationService.iqamaSound,
          ));
        }
        if (_afterAzkarOn) {
          events.add(AdhanEvent(
            id: 4000 + slot,
            time: jumuah ? time.add(const Duration(minutes: 50)) : iqama.add(_prayerLength),
            title: t.afterAzkarTitle(name),
            body: t.afterAzkarBody,
            kind: AlertKind.afterAzkar,
            payload: 'azkar:afterPrayer',
          ));
        }
      }
    }
    // إن لم يُفتح التطبيق حتى آخر يوم مجدول: تذكير بفتحه لتجديد المواعيد
    if (lastAdhan != null) {
      events.add(AdhanEvent(
        id: 4900,
        time: lastAdhan.add(const Duration(minutes: 30)),
        title: t.renewTitle,
        body: t.renewBody,
        kind: AlertKind.afterAzkar,
      ));
    }
    await service.scheduleAdhan(events, withSound: _adhanSound, t: t);
  }
}
