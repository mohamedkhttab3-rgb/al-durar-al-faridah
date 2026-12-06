#!/usr/bin/env python3
"""
يبني assets/data/cities.json: قائمة دول ومدن للاختيار اليدوي لموقع مواقيت الصلاة (دون إنترنت).

المصدر: GeoNames عبر https://github.com/lutangar/cities.json  (رخصة CC BY 4.0 — https://www.geonames.org)
   cities.json = مدن ذات سكان > 1000 أو مراكز إدارية.

القواعد:
  • الدول العربية والإسلامية: كل مدن القاعدة (أسماؤها لاتينية للبحث، ومعها اسم عربي لأشهرها).
  • دول المهجر الكبرى: أشهر المدن فقط (قائمة MAJORS).
  • لا يُحسب المنطقة الزمنية هنا: يعرض التطبيق الأوقات بتوقيت الجهاز.

الاستخدام:
    python3 tools/build_cities.py path/to/cities.json assets/data/cities.json
"""
import json
import sys
import unicodedata

# رمز الدولة ← (الاسم العربي، الاسم الإنجليزي، كل المدن؟)
COUNTRIES = {
    "SA": ("السعودية", "Saudi Arabia", True), "EG": ("مصر", "Egypt", True),
    "AE": ("الإمارات", "United Arab Emirates", True), "QA": ("قطر", "Qatar", True),
    "KW": ("الكويت", "Kuwait", True), "BH": ("البحرين", "Bahrain", True),
    "OM": ("عُمان", "Oman", True), "YE": ("اليمن", "Yemen", True),
    "JO": ("الأردن", "Jordan", True), "PS": ("فلسطين", "Palestine", True),
    "LB": ("لبنان", "Lebanon", True), "SY": ("سوريا", "Syria", True),
    "IQ": ("العراق", "Iraq", True), "LY": ("ليبيا", "Libya", True),
    "TN": ("تونس", "Tunisia", True), "DZ": ("الجزائر", "Algeria", True),
    "MA": ("المغرب", "Morocco", True), "SD": ("السودان", "Sudan", True),
    "MR": ("موريتانيا", "Mauritania", True), "SO": ("الصومال", "Somalia", True),
    "DJ": ("جيبوتي", "Djibouti", True), "KM": ("جزر القمر", "Comoros", True),
    "TR": ("تركيا", "Türkiye", True), "IR": ("إيران", "Iran", True),
    "PK": ("باكستان", "Pakistan", True), "BD": ("بنغلاديش", "Bangladesh", True),
    "AF": ("أفغانستان", "Afghanistan", True), "ID": ("إندونيسيا", "Indonesia", True),
    "MY": ("ماليزيا", "Malaysia", True), "BN": ("بروناي", "Brunei", True),
    "SG": ("سنغافورة", "Singapore", True), "NG": ("نيجيريا", "Nigeria", False),
    "SN": ("السنغال", "Senegal", False), "ML": ("مالي", "Mali", False),
    "NE": ("النيجر", "Niger", False), "TD": ("تشاد", "Chad", False),
    "ET": ("إثيوبيا", "Ethiopia", False), "KE": ("كينيا", "Kenya", False),
    "ZA": ("جنوب أفريقيا", "South Africa", False),
    "UZ": ("أوزبكستان", "Uzbekistan", False), "KZ": ("كازاخستان", "Kazakhstan", False),
    "AZ": ("أذربيجان", "Azerbaijan", False), "AL": ("ألبانيا", "Albania", False),
    "BA": ("البوسنة والهرسك", "Bosnia and Herzegovina", False), "XK": ("كوسوفو", "Kosovo", False),
    "IN": ("الهند", "India", False), "RU": ("روسيا", "Russia", False),
    "GB": ("المملكة المتحدة", "United Kingdom", False), "US": ("الولايات المتحدة", "United States", False),
    "CA": ("كندا", "Canada", False), "AU": ("أستراليا", "Australia", False),
    "FR": ("فرنسا", "France", False), "DE": ("ألمانيا", "Germany", False),
    "IT": ("إيطاليا", "Italy", False), "ES": ("إسبانيا", "Spain", False),
    "NL": ("هولندا", "Netherlands", False), "BE": ("بلجيكا", "Belgium", False),
    "SE": ("السويد", "Sweden", False), "CH": ("سويسرا", "Switzerland", False),
    "AT": ("النمسا", "Austria", False), "NO": ("النرويج", "Norway", False),
    "DK": ("الدنمارك", "Denmark", False), "IE": ("أيرلندا", "Ireland", False),
    "NZ": ("نيوزيلندا", "New Zealand", False), "JP": ("اليابان", "Japan", False),
    "CN": ("الصين", "China", False), "BR": ("البرازيل", "Brazil", False),
}

# الدول التي تُدرج مدنها كلها (الأعلى) ← وإلا فهذه القائمة فقط (اسم المدينة كما في GeoNames).
MAJORS = {
    "NG": ["Lagos", "Kano", "Abuja", "Ibadan", "Kaduna"], "SN": ["Dakar", "Touba", "Thiès"],
    "ML": ["Bamako", "Timbuktu"], "NE": ["Niamey"], "TD": ["N'Djamena"],
    "ET": ["Addis Ababa", "Dire Dawa", "Harar"], "KE": ["Nairobi", "Mombasa"],
    "ZA": ["Johannesburg", "Cape Town", "Durban", "Pretoria"],
    "UZ": ["Tashkent", "Samarkand", "Bukhara"], "KZ": ["Almaty", "Astana"], "AZ": ["Baku"],
    "AL": ["Tirana"], "BA": ["Sarajevo"], "XK": ["Pristina"],
    "IN": ["New Delhi", "Mumbai", "Hyderabad", "Lucknow", "Kolkata", "Bengaluru", "Chennai", "Srinagar"],
    "RU": ["Moscow", "Kazan", "Saint Petersburg", "Grozny", "Ufa"],
    "GB": ["London", "Birmingham", "Manchester", "Glasgow", "Leeds", "Liverpool", "Bradford", "Edinburgh", "Cardiff"],
    "US": ["New York City", "Los Angeles", "Chicago", "Houston", "Dearborn", "Detroit", "Washington", "Dallas",
           "Philadelphia", "San Francisco", "Atlanta", "Boston", "Seattle", "Miami", "Phoenix", "Minneapolis"],
    "CA": ["Toronto", "Montréal", "Ottawa", "Vancouver", "Calgary", "Edmonton", "Mississauga"],
    "AU": ["Sydney", "Melbourne", "Brisbane", "Perth", "Adelaide", "Canberra"],
    "FR": ["Paris", "Marseille", "Lyon", "Toulouse", "Lille", "Nice", "Strasbourg"],
    "DE": ["Berlin", "Hamburg", "Munich", "Köln", "Frankfurt am Main", "Stuttgart", "Düsseldorf"],
    "IT": ["Rome", "Milan", "Naples", "Turin"], "ES": ["Madrid", "Barcelona", "Valencia", "Sevilla"],
    "NL": ["Amsterdam", "Rotterdam", "The Hague", "Utrecht"], "BE": ["Brussels", "Antwerp"],
    "SE": ["Stockholm", "Gothenburg", "Malmö"], "CH": ["Zürich", "Geneva", "Bern"], "AT": ["Vienna"],
    "NO": ["Oslo"], "DK": ["Copenhagen"], "IE": ["Dublin"], "NZ": ["Auckland", "Wellington"],
    "JP": ["Tokyo", "Osaka"], "CN": ["Beijing", "Shanghai", "Ürümqi"], "BR": ["São Paulo", "Rio de Janeiro"],
}

# أسماء عربية للمدن الكبرى: (الدولة، الاسم في GeoNames) ← الاسم العربي
# أسماء عربية إضافية لمدن السعودية (tools/sa_arabic_names.json)
import os as _os
SA_EXTRA = json.load(open(_os.path.join(_os.path.dirname(__file__), 'sa_arabic_names.json'), encoding='utf-8'))

AR = {
    ("SA", "Riyadh"): "الرياض", ("SA", "Ta’if"): "الطائف", ("SA", "Jeddah"): "جدة", ("SA", "Makkah"): "مكة المكرمة",
    ("SA", "Madinah"): "المدينة المنورة", ("SA", "Dammam"): "الدمام", ("SA", "Khobar"): "الخبر",
    ("SA", "Tabuk"): "تبوك", ("SA", "Abha"): "أبها", ("SA", "Buraydah"): "بريدة",
    ("SA", "Ha'il"): "حائل", ("SA", "Jizan"): "جازان", ("SA", "Najrān"): "نجران", ("SA", "Yanbu"): "ينبع",
    ("EG", "Cairo"): "القاهرة", ("EG", "Alexandria"): "الإسكندرية", ("EG", "Giza"): "الجيزة",
    ("EG", "Port Said"): "بورسعيد", ("EG", "Suez"): "السويس", ("EG", "Luxor"): "الأقصر",
    ("EG", "Aswān"): "أسوان", ("EG", "Tanta"): "طنطا", ("EG", "Al Mansurah"): "المنصورة",
    ("EG", "Assiut"): "أسيوط", ("EG", "Ismailia"): "الإسماعيلية", ("EG", "Al Fayyum"): "الفيوم",
    ("EG", "Zagazig"): "الزقازيق", ("EG", "Damietta"): "دمياط", ("EG", "Hurghada"): "الغردقة",
    ("EG", "Sharm el-Sheikh"): "شرم الشيخ", ("EG", "Minya"): "المنيا", ("EG", "Sohag"): "سوهاج",
    ("EG", "Qina"): "قنا", ("EG", "Banī Suwayf"): "بني سويف", ("EG", "Damanhur"): "دمنهور",
    ("EG", "Kafr ash Shaykh"): "كفر الشيخ", ("EG", "Banhā"): "بنها", ("EG", "Shibīn al Kawm"): "شبين الكوم",
    ("EG", "6th of October City"): "مدينة 6 أكتوبر", 
    ("AE", "Abu Dhabi"): "أبو ظبي", ("AE", "Dubai"): "دبي", ("AE", "Sharjah"): "الشارقة",
    ("AE", "Al Ain City"): "العين", ("AE", "Ajman"): "عجمان", ("AE", "Ras Al Khaimah"): "رأس الخيمة",
    ("AE", "Fujairah"): "الفجيرة", ("QA", "Doha"): "الدوحة", ("QA", "Ar Rayyān"): "الريان",
    ("KW", "Kuwait City"): "مدينة الكويت", ("BH", "Manama"): "المنامة", ("OM", "Muscat"): "مسقط",
    ("OM", "Şalālah"): "صلالة", ("YE", "Sanaa"): "صنعاء", ("YE", "Aden"): "عدن",
    ("JO", "Amman"): "عمّان", ("JO", "Irbid"): "إربد", ("JO", "Zarqa"): "الزرقاء", ("JO", "Aqaba"): "العقبة",
    ("PS", "Gaza"): "غزة", ("PS", "Ramallah"): "رام الله", ("PS", "Hebron"): "الخليل",
    ("PS", "Nablus"): "نابلس", ("PS", "East Jerusalem"): "القدس", ("LB", "Beirut"): "بيروت",
    ("LB", "Tripoli"): "طرابلس", ("LB", "Sidon"): "صيدا", ("SY", "Damascus"): "دمشق",
    ("SY", "Aleppo"): "حلب", ("SY", "Homs"): "حمص", ("SY", "Latakia"): "اللاذقية", ("SY", "Ḩamāh"): "حماة",
    ("IQ", "Baghdad"): "بغداد", ("IQ", "Basrah"): "البصرة", ("IQ", "Mosul"): "الموصل",
    ("IQ", "Erbil"): "أربيل", ("IQ", "Najaf"): "النجف", ("IQ", "Karbala"): "كربلاء",
    ("LY", "Tripoli"): "طرابلس", ("LY", "Benghazi"): "بنغازي", ("LY", "Misratah"): "مصراتة",
    ("TN", "Tunis"): "تونس", ("TN", "Sfax"): "صفاقس", ("TN", "Sousse"): "سوسة", ("TN", "Kairouan"): "القيروان",
    ("DZ", "Algiers"): "الجزائر", ("DZ", "Oran"): "وهران", ("DZ", "Constantine"): "قسنطينة",
    ("DZ", "Annaba"): "عنابة", ("MA", "Rabat"): "الرباط", ("MA", "Casablanca"): "الدار البيضاء",
    ("MA", "Marrakesh"): "مراكش", ("MA", "Fes"): "فاس", ("MA", "Tangier"): "طنجة", ("MA", "Agadir"): "أكادير",
    ("MA", "Meknes"): "مكناس", ("MA", "Oujda"): "وجدة", ("MA", "Tétouan"): "تطوان",
    ("SD", "Khartoum"): "الخرطوم", ("SD", "Omdurman"): "أم درمان", ("SD", "Port Sudan"): "بورتسودان",
    ("MR", "Nouakchott"): "نواكشوط", ("SO", "Mogadishu"): "مقديشو", ("DJ", "Djibouti"): "جيبوتي",
    ("KM", "Moroni"): "موروني", ("TR", "Istanbul"): "إسطنبول", ("TR", "Ankara"): "أنقرة", ("TR", "İzmir"): "إزمير",
    ("IR", "Tehran"): "طهران", ("IR", "Mashhad"): "مشهد", ("IR", "Isfahan"): "أصفهان",
    ("PK", "Karachi"): "كراتشي", ("PK", "Lahore"): "لاهور", ("PK", "Islamabad"): "إسلام آباد",
    ("BD", "Dhaka"): "دكا", ("AF", "Kabul"): "كابل", ("ID", "Jakarta"): "جاكرتا",
    ("MY", "Kuala Lumpur"): "كوالالمبور", ("SG", "Singapore"): "سنغافورة",
    ("GB", "London"): "لندن", ("US", "New York City"): "نيويورك", ("FR", "Paris"): "باريس",
    ("DE", "Berlin"): "برلين", ("CA", "Toronto"): "تورونتو", ("AU", "Sydney"): "سيدني",
}


def fix(msg):
    print("خطأ:", msg, file=sys.stderr)
    sys.exit(1)


def key(s):
    return "".join(c for c in unicodedata.normalize("NFKD", s) if not unicodedata.combining(c)).lower()


def main():
    if len(sys.argv) != 3:
        fix("الاستخدام: build_cities.py cities.json out.json")
    src = json.load(open(sys.argv[1], encoding="utf-8"))
    by_country = {}
    for c in src:
        by_country.setdefault(c["country"], []).append(c)

    out = []
    used_ar = set()
    for code, (ar, en, full) in COUNTRIES.items():
        rows = by_country.get(code, [])
        if not rows:
            fix(f"لا مدن للدولة {code}")
        seen = {}
        for r in rows:
            name = r["name"].strip()
            if name and name not in seen:
                seen[name] = r
        if full:
            picked = list(seen.values())
        else:
            picked = []
            for n in MAJORS.get(code, []):
                r = seen.get(n)
                if r is None:
                    print(f"تنبيه: المدينة {n} ({code}) غير موجودة في المصدر — تُتجاهل")
                    continue
                picked.append(r)
        cities = []
        for r in picked:
            name = r["name"].strip()
            lat, lng = round(float(r["lat"]), 4), round(float(r["lng"]), 4)
            if not (-90 <= lat <= 90 and -180 <= lng <= 180):
                fix(f"إحداثيات غير صالحة: {name}")
            a = AR.get((code, name)) or (SA_EXTRA.get(name, '') if code == 'SA' else '')
            if a:
                used_ar.add((code, name))
            cities.append([name, a or "", lat, lng])
        # الأسماء العربية أولاً ثم اللاتينية أبجدياً
        cities.sort(key=lambda c: (c[1] == "", key(c[0])))
        out.append({"c": code, "ar": ar, "en": en, "cities": cities})

    missing = [k for k in AR if k not in used_ar and k[0] in COUNTRIES]
    if missing:
        print("تنبيه: أسماء عربية بلا مدينة مطابقة في المصدر:", ", ".join(f"{c}:{n}" for c, n in missing))

    out.sort(key=lambda c: key(c["en"]))
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        json.dump({"source": "GeoNames (CC BY 4.0) عبر lutangar/cities.json", "countries": out},
                  f, ensure_ascii=False, separators=(",", ":"))
    total = sum(len(c["cities"]) for c in out)
    print(f"تم: {len(out)} دولة، {total} مدينة، منها {len(used_ar)} باسم عربي → {sys.argv[2]}")


if __name__ == "__main__":
    main()
