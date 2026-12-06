import 'dart:math' as math;

import '../../core/constants.dart';
import '../../core/data/load_status.dart';
import '../../core/utils/arabic_text.dart';

class City {
  const City(this.name, this.nameAr, this.lat, this.lng, this.countryCode);

  final String name;
  final String nameAr;
  final double lat;
  final double lng;
  final String countryCode;

  String label(bool isAr) => isAr && nameAr.isNotEmpty ? nameAr : name;
}

class Country {
  const Country(this.code, this.nameAr, this.nameEn, this.cities);

  final String code;
  final String nameAr;
  final String nameEn;
  final List<City> cities;

  String label(bool isAr) => isAr ? nameAr : nameEn;
}

/// قائمة الدول والمدن (assets/data/cities.json — مصدرها GeoNames، رخصة CC BY 4.0).
class CityDb {
  CityDb(this.countries);

  final List<Country> countries;

  static CityDb? _cache;

  static Future<CityDb> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final result = await loadAssetInBackground(DataAssets.cities, _parse) ?? const <Country>[];
    return _cache = CityDb(result);
  }

  static List<Country> _parse(String raw) {
    final decoded = jsonDecodeTolerant(raw);
    final list = decoded is Map ? decoded['countries'] : decoded;
    if (list is! List) return const [];
    final out = <Country>[];
    for (final c in list.whereType<Map>()) {
      final code = asString(c['c']);
      final cities = <City>[];
      for (final r in (c['cities'] as List? ?? const [])) {
        if (r is! List || r.length < 4) continue;
        cities.add(City(
          asString(r[0]),
          asString(r[1]),
          (r[2] as num).toDouble(),
          (r[3] as num).toDouble(),
          code,
        ));
      }
      out.add(Country(code, asString(c['ar']), asString(c['en']), List.unmodifiable(cities)));
    }
    return List.unmodifiable(out);
  }

  /// أولوية الدول في نتائج البحث (العربية أولاً).
  static const _priority = [
    'SA', 'EG', 'AE', 'KW', 'QA', 'BH', 'OM', 'JO', 'PS', 'IQ', 'SY', 'LB', 'YE', 'SD', 'LY', 'TN', 'DZ', 'MA',
  ];

  List<(City, String, String, String)>? _index; // (مدينة، اسم عربي مطبّع، مفتاح لاتيني، هيكل النطق)

  List<(City, String, String, String)> get _searchIndex => _index ??= [
        for (final c in countries)
          for (final city in c.cities)
            (
              city,
              ArabicText.normalize(city.nameAr),
              ArabicText.latinKey(city.name),
              ArabicText.skeleton(city.name),
            ),
      ];

  /// بحث المدن بالعربية أو الإنجليزية، ومطابقة النطق للمدن ذات الاسم اللاتيني فقط
  /// (مثل «الخرج» ← Al Kharj). [countryCode] لحصر البحث في دولة.
  List<City> search(String query, {String? countryCode, int limit = 60}) {
    final raw = query.trim();
    if (raw.isEmpty) return const [];
    final q = ArabicText.normalize(raw);
    final qLatin = ArabicText.latinKey(raw);
    final qSkel = ArabicText.skeleton(raw);
    final useSkel = qSkel.replaceAll(' ', '').length >= 2;
    final hits = <(int, int, City)>[];
    for (final (city, ar, latin, skel) in _searchIndex) {
      if (countryCode != null && city.countryCode != countryCode) continue;
      int? rank;
      if (q.isNotEmpty && ar.isNotEmpty) {
        if (ar == q) {
          rank = 0;
        } else if (ar.startsWith(q)) {
          rank = 1;
        } else if (ar.contains(q)) {
          rank = 3;
        }
      }
      if (rank == null && qLatin.isNotEmpty) {
        if (latin == qLatin) {
          rank = 0;
        } else if (latin.startsWith(qLatin)) {
          rank = 1;
        } else if (latin.contains(qLatin)) {
          rank = 3;
        }
      }
      if (rank == null && useSkel && skel.isNotEmpty) {
        if (skel == qSkel) {
          rank = 2;
        } else if (skel.startsWith(qSkel)) {
          rank = 4;
        } else if (skel.contains(' $qSkel')) {
          rank = 5;
        }
      }
      if (rank == null) continue;
      final p = _priority.indexOf(city.countryCode);
      hits.add((rank, p < 0 ? 99 : p, city));
    }
    hits.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
    return [for (final h in hits.take(limit)) h.$3];
  }

  Country? country(String? code) {
    for (final c in countries) {
      if (c.code == code) return c;
    }
    return null;
  }

  /// أقرب مدينة لإحداثيات معيّنة، مع المسافة بالكيلومتر.
  (City, double)? nearest(double lat, double lng) {
    City? best;
    var bestKm = double.infinity;
    for (final c in countries) {
      for (final city in c.cities) {
        // فلترة سريعة قبل حساب المسافة الدقيقة
        if ((city.lat - lat).abs() > 6 || (city.lng - lng).abs() > 8) continue;
        final d = distanceKm(lat, lng, city.lat, city.lng);
        if (d < bestKm) {
          bestKm = d;
          best = city;
        }
      }
    }
    return best == null ? null : (best, bestKm);
  }

  static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1);
    final dLng = rad(lng2 - lng1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.min(1.0, math.sqrt(a)));
  }
}
