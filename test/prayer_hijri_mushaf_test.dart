// اختبارات: مواقيت الصلاة، التاريخ الهجري (أم القرى)، وتخطيط صفحات المصحف.
// التشغيل:  flutter test

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:al_durar_al_faridah/core/utils/arabic_text.dart';
import 'package:al_durar_al_faridah/core/utils/hijri_date.dart';
import 'package:al_durar_al_faridah/features/prayer/city_db.dart';
import 'package:al_durar_al_faridah/features/prayer/prayer_logic.dart';
import 'package:al_durar_al_faridah/features/quran/data/mushaf_models.dart';
import 'package:al_durar_al_faridah/features/quran/data/quran_models.dart';
import 'package:al_durar_al_faridah/core/prayer/adhan/adhan_base.dart';

/// دقيقة اليوم بتوقيت UTC.
int _utcMinutes(DateTime t) => t.toUtc().hour * 60 + t.toUtc().minute;

int _expected(String hhmmAmPm, int utcOffsetHours) {
  final m = RegExp(r'(\d+):(\d+) (AM|PM)').firstMatch(hhmmAmPm)!;
  var h = int.parse(m.group(1)!) % 12;
  if (m.group(3) == 'PM') h += 12;
  return (h * 60 + int.parse(m.group(2)!) - utcOffsetHours * 60) % 1440;
}

void _expectClose(DateTime actual, String expectedLocal, int offset, String label, int tol) {
  final diff = (_utcMinutes(actual) - _expected(expectedLocal, offset)).abs();
  expect(diff <= tol || diff >= 1440 - tol, isTrue, reason: '$label: المتوقع $expectedLocal (UTC+$offset) والناتج ${actual.toUtc()}');
}

void main() {
  group('مواقيت الصلاة مقابل الجداول المرجعية لمكتبة Adhan', () {
    // (المدينة، خط العرض، خط الطول، الطريقة، فرق التوقيت، التاريخ، الفجر، الشروق، الظهر، العصر، المغرب، العشاء)
    final cases = <List<Object>>[
      ['مكة', 21.427009, 39.828685, 'umm_al_qura', 3, '2016-01-05', '5:38 AM', '7:00 AM', '12:26 PM', '3:31 PM', '5:52 PM', '7:22 PM'],
      ['مكة', 21.427009, 39.828685, 'umm_al_qura', 3, '2016-02-04', '5:39 AM', '6:57 AM', '12:35 PM', '3:48 PM', '6:12 PM', '7:42 PM'],
      ['مكة', 21.427009, 39.828685, 'umm_al_qura', 3, '2016-03-05', '5:22 AM', '6:38 AM', '12:32 PM', '3:55 PM', '6:27 PM', '7:57 PM'],
      ['دبي', 25.263056, 55.297222, 'dubai', 4, '2016-01-01', '5:42 AM', '7:01 AM', '12:25 PM', '3:24 PM', '5:44 PM', '7:03 PM'],
      ['دبي', 25.263056, 55.297222, 'dubai', 4, '2016-03-01', '5:25 AM', '6:39 AM', '12:34 PM', '3:54 PM', '6:24 PM', '7:38 PM'],
      ['الدوحة', 25.283897, 51.52877, 'qatar', 3, '2016-01-01', '4:58 AM', '6:19 AM', '11:37 AM', '2:35 PM', '4:55 PM', '6:25 PM'],
      ['الكويت', 29.370865, 47.979139, 'kuwait', 3, '2016-01-01', '5:18 AM', '6:42 AM', '11:51 AM', '2:42 PM', '5:01 PM', '6:23 PM'],
      ['الكويت', 29.370865, 47.979139, 'kuwait', 3, '2016-03-01', '4:56 AM', '6:15 AM', '12:01 PM', '3:19 PM', '5:47 PM', '7:04 PM'],
    ];
    for (final c in cases) {
      test('${c[0]} ${c[5]}', () {
        final d = DateTime.parse(c[5] as String);
        // نحسب ليوم UTC نفسه؛ اختبار المنطق الأساسي دون الاعتماد على منطقة جهاز الاختبار.
        final p = PrayerTimes(
          Coordinates(c[1] as double, c[2] as double),
          DateComponents(d.year, d.month, d.day),
          PrayerLogic.methodByKey(c[3] as String).method.getParameters(),
        );
        final off = c[4] as int;
        // جدول الكويت المرجعي موثّق بهامش ±2 دقيقة في ملفات اختبار المكتبة؛ والباقي ±1 (تقريب الدقيقة).
        final tol = c[0] == 'الكويت' ? 2 : 1;
        _expectClose(p.fajr, c[6] as String, off, 'الفجر', tol);
        _expectClose(p.sunrise, c[7] as String, off, 'الشروق', tol);
        _expectClose(p.dhuhr, c[8] as String, off, 'الظهر', tol);
        _expectClose(p.asr, c[9] as String, off, 'العصر', tol);
        _expectClose(p.maghrib, c[10] as String, off, 'المغرب', tol);
        _expectClose(p.isha, c[11] as String, off, 'العشاء', tol);
      });
    }

    test('PrayerLogic.compute يرتّب الأوقات في اليوم ذاته', () {
      final day = PrayerLogic.compute(
        latitude: 21.4266,
        longitude: 39.8256,
        day: DateTime(2026, 6, 20),
        methodKey: 'umm_al_qura',
        madhab: Madhab.shafi,
      );
      final order = [day.fajr, day.sunrise, day.dhuhr, day.asr, day.maghrib, day.isha];
      for (var i = 1; i < order.length; i++) {
        expect(order[i].isAfter(order[i - 1]), isTrue);
      }
      for (final t in order) {
        expect((t.year, t.month, t.day), (2026, 6, 20));
      }
    });

    test('الصلاة القادمة', () {
      final today = PrayerLogic.compute(
        latitude: 21.4266, longitude: 39.8256, day: DateTime(2026, 6, 20),
        methodKey: 'umm_al_qura', madhab: Madhab.shafi);
      final tomorrow = PrayerLogic.compute(
        latitude: 21.4266, longitude: 39.8256, day: DateTime(2026, 6, 21),
        methodKey: 'umm_al_qura', madhab: Madhab.shafi);
      final next = PrayerLogic.next([today, tomorrow], today.dhuhr.subtract(const Duration(minutes: 5)));
      expect(next?.kind, PrayerKind.dhuhr);
      final afterIsha = PrayerLogic.next([today, tomorrow], today.isha.add(const Duration(minutes: 1)));
      expect(afterIsha?.kind, PrayerKind.fajr);
      expect(afterIsha!.time.isAfter(today.isha), isTrue);
    });

    test('الطريقة التلقائية حسب الدولة', () {
      expect(PrayerLogic.autoMethodKey('SA'), 'umm_al_qura');
      expect(PrayerLogic.autoMethodKey('EG'), 'egyptian');
      expect(PrayerLogic.autoMethodKey('PK'), 'karachi');
      expect(PrayerLogic.autoMethodKey('US'), 'north_america');
      expect(PrayerLogic.autoMethodKey(null), 'muslim_world_league');
      expect(PrayerLogic.autoMadhab('PK'), Madhab.hanafi);
      expect(PrayerLogic.autoMadhab('SA'), Madhab.shafi);
    });
  });

  group('التاريخ الهجري (أم القرى)', () {
    // [سنة ميلادية، شهر، يوم، سنة هجرية، شهر، يوم] — مولَّدة من جدول hijridate نفسه.
    final vectors = <List<int>>[
      [2026, 12, 3, 1448, 6, 23],
      [2026, 2, 18, 1447, 9, 1],
      [2026, 3, 20, 1447, 10, 1],
      [2025, 3, 1, 1446, 9, 1],
      [2024, 6, 16, 1445, 12, 10],
      [1924, 8, 1, 1343, 1, 1],
      [2077, 11, 15, 1500, 12, 29],
      [2000, 1, 1, 1420, 9, 24],
      [2030, 1, 5, 1451, 9, 1],
      [1983, 2, 8, 1403, 4, 25],
      [1952, 1, 26, 1371, 4, 28],
      [1995, 11, 5, 1416, 6, 12],
      [2041, 10, 18, 1463, 10, 23],
      [1933, 8, 31, 1352, 5, 10],
      [1937, 12, 31, 1356, 10, 28],
      [2072, 5, 12, 1495, 4, 24],
      [2021, 2, 25, 1442, 7, 13],
      [1941, 11, 21, 1360, 11, 3],
      [1990, 8, 13, 1411, 1, 22],
      [2029, 7, 27, 1451, 3, 15],
      [1935, 5, 30, 1354, 2, 27],
      [2016, 1, 19, 1437, 4, 9],
      [1963, 7, 11, 1383, 2, 20],
      [1931, 9, 24, 1350, 5, 11],
      [1940, 6, 3, 1359, 4, 26],
      [2002, 10, 23, 1423, 8, 17],
      [2000, 1, 13, 1420, 10, 6],
      [1937, 7, 15, 1356, 5, 7],
      [1968, 3, 8, 1387, 12, 9],
      [1941, 4, 11, 1360, 3, 15],
      [2023, 11, 16, 1445, 5, 2],
      [2001, 3, 4, 1421, 12, 9],
      [1935, 8, 10, 1354, 5, 10],
      [2073, 5, 12, 1496, 5, 5],
      [2026, 6, 17, 1448, 1, 2],
      [1947, 3, 20, 1366, 4, 27],
      [1965, 1, 21, 1384, 9, 19],
      [2038, 2, 25, 1460, 1, 21],
      [2037, 7, 31, 1459, 6, 18],
    ];
    for (final v in vectors) {
      test('${v[0]}-${v[1]}-${v[2]}', () {
        final h = HijriDate.fromGregorian(DateTime(v[0], v[1], v[2]));
        expect(h, isNotNull);
        expect((h!.year, h.month, h.day), (v[3], v[4], v[5]));
      });
    }

    test('بداية رمضان وعيد الفطر 1447هـ حسب أم القرى', () {
      expect(HijriDate.fromGregorian(DateTime(2026, 2, 18)), const HijriDate(1447, 9, 1));
      expect(HijriDate.fromGregorian(DateTime(2026, 3, 20)), const HijriDate(1447, 10, 1));
    });

    test('خارج المدى يعيد null، والتعديل اليدوي يُزاح يوماً', () {
      expect(HijriDate.fromGregorian(DateTime(1900, 1, 1)), isNull);
      final base = HijriDate.fromGregorian(DateTime(2026, 2, 18))!;
      final plus = HijriDate.fromGregorian(DateTime(2026, 2, 18), adjustDays: 1)!;
      expect(plus.day, base.day + 1);
    });

    test('طول الشهر 29 أو 30', () {
      final h = HijriDate.fromGregorian(DateTime(2026, 12, 3))!;
      expect([29, 30].contains(h.monthLength), isTrue);
    });
  });

  group('قاعدة المدن', () {
    test('cities.json: الدول والمدن والإحداثيات صالحة', () {
      final raw = File('assets/data/cities.json').readAsStringSync();
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final countries = data['countries'] as List;
      expect(countries.length, greaterThan(50));
      var total = 0;
      for (final c in countries) {
        final cities = c['cities'] as List;
        expect(cities, isNotEmpty, reason: c['c'] as String);
        for (final city in cities) {
          final lat = (city[2] as num).toDouble();
          final lng = (city[3] as num).toDouble();
          expect(lat.abs() <= 90 && lng.abs() <= 180, isTrue, reason: '${city[0]}');
          total++;
        }
      }
      expect(total, greaterThan(10000));
      final sa = countries.firstWhere((c) => c['c'] == 'SA') as Map;
      final names = (sa['cities'] as List).map((c) => c[1] as String).toSet();
      expect(names.containsAll({'مكة المكرمة', 'المدينة المنورة', 'الرياض', 'جدة'}), isTrue);
    });

    test('المسافة بين مكة والمدينة قرابة 340 كم', () {
      final d = CityDb.distanceKm(21.4266, 39.8256, 24.4686, 39.6142);
      expect(d, inInclusiveRange(330, 350));
    });
  });

  group('تخطيط صفحات المصحف', () {
    test('604 صفحة، وكل آية تُعاد من الأسطر حرفاً بحرف كما في quran.json', () {
      final surahs = parseQuran(File('assets/data/quran.json').readAsStringSync());
      final pages = parseMushaf(File('assets/data/mushaf_pages.json').readAsStringSync());
      expect(surahs.length, 114);
      expect(pages.length, 604);

      final words = <(int, int), List<String>>{};
      final ends = <(int, int), int>{};
      var headers = 0;
      var basmalas = 0;
      for (final p in pages) {
        expect(p.lines.length, p.number <= 2 ? 8 : 15, reason: 'صفحة ${p.number}');
        for (final l in p.lines) {
          switch (l.kind) {
            case MushafLineKind.surahHeader:
              headers++;
            case MushafLineKind.basmala:
              basmalas++;
            case MushafLineKind.text:
              for (final seg in l.segments) {
                words.putIfAbsent((seg.surah, seg.ayah), () => []).addAll(seg.words);
                if (seg.end) ends[(seg.surah, seg.ayah)] = (ends[(seg.surah, seg.ayah)] ?? 0) + 1;
              }
            case MushafLineKind.empty:
              break;
          }
        }
      }
      expect(headers, 114);
      expect(basmalas, 112);

      var checked = 0;
      for (final s in surahs) {
        for (final a in s.ayahs) {
          final key = (s.number, a.number);
          expect(ends[key], 1, reason: 'رقم الآية ${s.number}:${a.number}');
          final rebuilt = '${words[key]!.join(' ')}\u00a0${ArabicText.digits(a.number)}';
          expect(rebuilt, a.text, reason: 'الآية ${s.number}:${a.number}');
          checked++;
        }
      }
      expect(checked, 6236);
    });
  });
}
