import '../../core/prayer/adhan/adhan_base.dart';
import '../../core/utils/hijri_date.dart';

/// الصلوات الخمس التي يُنبَّه لها بالأذان.
enum PrayerKind { fajr, dhuhr, asr, maghrib, isha }

/// مواقيت يوم واحد (بتوقيت الجهاز المحلي).
class PrayerDay {
  const PrayerDay({
    required this.date,
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  final DateTime date;
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  DateTime timeOf(PrayerKind k) => switch (k) {
        PrayerKind.fajr => fajr,
        PrayerKind.dhuhr => dhuhr,
        PrayerKind.asr => asr,
        PrayerKind.maghrib => maghrib,
        PrayerKind.isha => isha,
      };
}

/// الصلاة القادمة (أو الشروق) مع وقتها.
class NextPrayer {
  const NextPrayer(this.kind, this.time, {this.isSunrise = false});

  /// null عند الشروق.
  final PrayerKind? kind;
  final DateTime time;
  final bool isSunrise;
}

/// طريقة حساب: مفتاحها يُحفظ في الإعدادات.
class PrayerMethod {
  const PrayerMethod(this.key, this.ar, this.en, this.method);

  final String key;
  final String ar;
  final String en;
  final CalculationMethod method;

  String label(bool isAr) => isAr ? ar : en;
}

class PrayerLogic {
  PrayerLogic._();

  static const methods = <PrayerMethod>[
    PrayerMethod('umm_al_qura', 'أم القرى (مكة المكرمة)', 'Umm al-Qura (Makkah)', CalculationMethod.umm_al_qura),
    PrayerMethod('egyptian', 'الهيئة المصرية العامة للمساحة', 'Egyptian General Authority of Survey',
        CalculationMethod.egyptian),
    PrayerMethod('muslim_world_league', 'رابطة العالم الإسلامي', 'Muslim World League',
        CalculationMethod.muslim_world_league),
    PrayerMethod('karachi', 'جامعة العلوم الإسلامية بكراتشي', 'University of Islamic Sciences, Karachi',
        CalculationMethod.karachi),
    PrayerMethod('dubai', 'منطقة الخليج (دبي)', 'Gulf Region (Dubai)', CalculationMethod.dubai),
    PrayerMethod('kuwait', 'الكويت', 'Kuwait', CalculationMethod.kuwait),
    PrayerMethod('qatar', 'قطر', 'Qatar', CalculationMethod.qatar),
    PrayerMethod('north_america', 'أمريكا الشمالية (ISNA)', 'North America (ISNA)',
        CalculationMethod.north_america),
    PrayerMethod('singapore', 'سنغافورة / ماليزيا / إندونيسيا', 'Singapore / Malaysia / Indonesia',
        CalculationMethod.singapore),
    PrayerMethod('turkey', 'رئاسة الشؤون الدينية التركية', 'Diyanet (Türkiye)', CalculationMethod.turkey),
    PrayerMethod('tehran', 'معهد الجيوفيزياء بجامعة طهران', 'University of Tehran', CalculationMethod.tehran),
    PrayerMethod('moon_sighting_committee', 'لجنة رؤية الهلال', 'Moonsighting Committee',
        CalculationMethod.moon_sighting_committee),
  ];

  static PrayerMethod methodByKey(String key) =>
      methods.firstWhere((m) => m.key == key, orElse: () => methods[2]);

  /// الطريقة المعتمدة عادةً في كل دولة (تُستعمل عند اختيار «تلقائي»).
  static const _countryMethod = <String, String>{
    'SA': 'umm_al_qura', 'YE': 'umm_al_qura',
    'EG': 'egyptian', 'SD': 'egyptian', 'SY': 'egyptian', 'LB': 'egyptian', 'IQ': 'egyptian', 'LY': 'egyptian',
    'PS': 'egyptian', 'SO': 'egyptian', 'DJ': 'egyptian',
    'AE': 'dubai', 'OM': 'dubai', 'BH': 'dubai', 'KW': 'kuwait', 'QA': 'qatar',
    'PK': 'karachi', 'BD': 'karachi', 'IN': 'karachi', 'AF': 'karachi',
    'TR': 'turkey', 'IR': 'tehran',
    'SG': 'singapore', 'MY': 'singapore', 'ID': 'singapore', 'BN': 'singapore',
    'US': 'north_america', 'CA': 'north_america',
  };

  static const _hanafiCountries = {'PK', 'BD', 'IN', 'AF'};

  /// مفتاح الطريقة حسب رمز الدولة (الافتراضي: رابطة العالم الإسلامي).
  static String autoMethodKey(String? countryCode) => _countryMethod[countryCode] ?? 'muslim_world_league';

  static Madhab autoMadhab(String? countryCode) =>
      _hanafiCountries.contains(countryCode) ? Madhab.hanafi : Madhab.shafi;

  /// يحسب مواقيت يوم [day] لموقع معيّن بتوقيت الجهاز المحلي.
  ///
  /// المكتبة تحسب الأوقات لتاريخ UTC؛ ولأن اليوم المحلي قد يتقاطع مع يومين بتوقيت UTC
  /// (شرق آسيا وأستراليا مثلاً) نحسب اليوم السابق والتالي أيضاً ونختار لكل صلاة
  /// الوقت الذي يقع في اليوم المحلي المطلوب.
  static PrayerDay compute({
    required double latitude,
    required double longitude,
    required DateTime day,
    required String methodKey,
    required Madhab madhab,
    int hijriAdjust = 0,
  }) {
    final coords = Coordinates(latitude, longitude);
    final base = DateTime(day.year, day.month, day.day);

    PrayerTimes at(DateTime d) {
      final params = methodByKey(methodKey).method.getParameters();
      params.madhab = madhab;
      if (latitude.abs() >= 48) {
        params.highLatitudeRule = HighLatitudeRule.seventh_of_the_night;
      }
      // أم القرى: العشاء بعد المغرب بـ 90 دقيقة، وتزاد 30 دقيقة في رمضان.
      if (params.method == CalculationMethod.umm_al_qura) {
        final h = HijriDate.fromGregorian(d, adjustDays: hijriAdjust);
        if (h != null && h.month == 9) params.adjustments.isha = 30;
      }
      return PrayerTimes(coords, DateComponents(d.year, d.month, d.day), params);
    }

    final candidates = [
      at(base.subtract(const Duration(days: 1))),
      at(base),
      at(base.add(const Duration(days: 1))),
    ];

    DateTime pick(DateTime Function(PrayerTimes) get) {
      for (final c in candidates) {
        final t = get(c);
        if (t.year == base.year && t.month == base.month && t.day == base.day) return t;
      }
      return get(candidates[1]);
    }

    return PrayerDay(
      date: base,
      fajr: pick((p) => p.fajr),
      sunrise: pick((p) => p.sunrise),
      dhuhr: pick((p) => p.dhuhr),
      asr: pick((p) => p.asr),
      maghrib: pick((p) => p.maghrib),
      isha: pick((p) => p.isha),
    );
  }

  /// أول حدث قادم (صلاة أو شروق) بعد [now] من قائمة أيام مرتبة.
  static NextPrayer? next(List<PrayerDay> days, DateTime now) {
    for (final d in days) {
      final events = <NextPrayer>[
        NextPrayer(PrayerKind.fajr, d.fajr),
        NextPrayer(null, d.sunrise, isSunrise: true),
        NextPrayer(PrayerKind.dhuhr, d.dhuhr),
        NextPrayer(PrayerKind.asr, d.asr),
        NextPrayer(PrayerKind.maghrib, d.maghrib),
        NextPrayer(PrayerKind.isha, d.isha),
      ];
      for (final e in events) {
        if (e.time.isAfter(now)) return e;
      }
    }
    return null;
  }
}
