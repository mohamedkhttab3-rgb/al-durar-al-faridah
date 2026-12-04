import 'dart:io';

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
    _muezzin = Storage.getString(StorageKeys.prayerMuezzin) ?? 'adhan_madinah';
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

  /// المؤذن المختار: adhan_makkah | adhan_madinah | adhan_cairo.
  String get muezzin => _muezzin;

  Future<void> setMuezzin(String key) async {
    _muezzin = key;
    await Storage.put(StorageKeys.prayerMuezzin, key);
    notifyListeners();
    await rescheduleAdhan();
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
    await rescheduleAdhan();
  }

  /// يحدد الموقع بالـ GPS (يعمل بلا إنترنت) ثم يسمّيه بأقرب مدينة في القاعدة المضمّنة.
  Future<LocateResult> useGps(S s) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return LocateResult.serviceOff;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied) return LocateResult.denied;
      if (perm == LocationPermission.deniedForever) return LocateResult.deniedForever;

      Position? pos = await Geolocator.getLastKnownPosition();
      pos ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low, timeLimit: Duration(seconds: 25)),
      );

      final db = await CityDb.load();
      final near = db.nearest(pos.latitude, pos.longitude);
      String name;
      String? country;
      if (near != null && near.$2 <= 120) {
        name = near.$1.label(s.isAr);
        country = near.$1.countryCode;
      } else {
        name = '${pos.latitude.toStringAsFixed(2)}°, ${pos.longitude.toStringAsFixed(2)}°';
        country = near != null && near.$2 <= 600 ? near.$1.countryCode : null;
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
    await rescheduleAdhan();
  }

  Future<void> setMadhab(String key) async {
    _madhabKey = key;
    await Storage.put(StorageKeys.prayerMadhab, key);
    notifyListeners();
    await rescheduleAdhan();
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
    await rescheduleAdhan();
  }

  Future<void> setAdhanPrayer(PrayerKind kind, bool value) async {
    value ? _adhanPrayers.add(kind) : _adhanPrayers.remove(kind);
    await Storage.put(StorageKeys.prayerAdhanPrayers, _adhanPrayers.map((p) => p.name).toList());
    await Storage.put('${StorageKeys.prayerAdhanPrayers}_set', true);
    notifyListeners();
    await rescheduleAdhan();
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
    await rescheduleAdhan();
    return true;
  }

  // ───────────── جدولة الأذان ─────────────

  /// عدد الأيام المجدولة مقدماً (حد iOS: 64 إشعاراً معلّقاً).
  int get _daysAhead => Platform.isIOS ? 12 : 14;

  /// يعيد جدولة إشعارات الأذان للأيام القادمة. يُستدعى عند فتح التطبيق وعند تغيّر أي إعداد.
  Future<void> rescheduleAdhan() async {
    final service = NotificationService.instance;
    final t = S.forCode(Storage.getString(StorageKeys.languageCode) ?? 'ar');
    if (!_adhanOn || !hasLocation) {
      await service.scheduleAdhan(const [], withSound: false, t: t);
      return;
    }
    final now = DateTime.now();
    final events = <AdhanEvent>[];
    for (var d = 0; d < _daysAhead; d++) {
      final day = dayFor(now.add(Duration(days: d)));
      if (day == null) continue;
      for (final kind in PrayerKind.values) {
        if (!_adhanPrayers.contains(kind)) continue;
        final time = day.timeOf(kind);
        if (!time.isAfter(now)) continue;
        events.add(AdhanEvent(
          id: 2000 + d * 10 + kind.index,
          time: time,
          title: t.adhanTitle(t.prayerName(kind)),
          body: t.adhanBody(_place),
          sound: kind == PrayerKind.fajr ? NotificationService.fajrSound : null,
        ));
      }
    }
    await service.scheduleAdhan(events, withSound: _adhanSound, t: t, muezzin: _muezzin);
  }
}
