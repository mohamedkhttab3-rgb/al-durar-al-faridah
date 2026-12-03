#!/usr/bin/env python3
"""
يحوّل ملف مجمع الملك فهد (رواية حفص، الإصدار 18) إلى ملف assets/data/quran.json
الذي يقرؤه التطبيق.

المصدر:  https://github.com/thetruetruth/quran-data-kfgqpc  → hafs/data/hafsData_v18.json
         (منقول من منصة مطوري برمجيات القرآن الكريم: https://qurancomplex.gov.sa/techquran/dev/)

الاستخدام:
    python3 tools/build_quran.py path/to/hafsData_v18.json assets/data/quran.json [path/to/tanzil-simple-clean.json]

الملف الثالث (اختياري): نص مشروع تنزيل الإملائي (simple-clean) — يُضاف كفهرس بحث ثانٍ فقط
حتى يجد البحث الكلمة بالرسمين (مثل «السموات» و«السماوات»). نص العرض يبقى نص المجمع كما هو.
مصدره: https://github.com/risan/quran-json → data/tanzil/simple-clean.json

لا يعدّل السكربت نص الآيات إطلاقاً؛ ينسخه كما هو ويتحقق من:
  • 114 سورة و 6236 آية
  • تطابق عدد آيات كل سورة مع البيانات الوصفية لمشروع تنزيل
  • تسلسل أرقام الآيات وانتهاء كل آية برقمها (الذي يرسمه خط المصحف كعلامة نهاية الآية)
"""
import json
import re
import sys

# عدد آيات كل سورة (من البيانات الوصفية لمشروع تنزيل) — للتحقق فقط.
AYAH_COUNTS = [
    7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
    112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85, 54, 53,
    89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13, 14, 11, 11, 18, 12,
    12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42, 29, 19, 36, 25, 22, 17, 19, 26,
    30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
]

# السور المدنية حسب البيانات الوصفية لمشروع تنزيل (28 سورة)؛ الباقي مكي.
MEDINAN = {2, 3, 4, 5, 8, 9, 13, 22, 24, 33, 47, 48, 49, 55, 57, 58, 59, 60, 61, 62, 63, 64, 65,
           66, 76, 98, 99, 110}

# تصحيح خطأ إملائي في «اسم السورة» فقط (بيانات وصفية، لا نص الآيات): «الشوري» ← «الشورى» كما في تنزيل.
NAME_FIXES = {42: "الشورى"}

ARABIC_DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")
TASHKEEL = re.compile(r"[ؐ-ًؚ-ٰٟۖ-ۭـ]")


def fail(msg: str) -> None:
    print(f"خطأ: {msg}", file=sys.stderr)
    sys.exit(1)


def main() -> None:
    if len(sys.argv) not in (3, 4):
        fail("الاستخدام: build_quran.py <hafsData_v18.json> <out.json> [tanzil-simple-clean.json]")
    src, out = sys.argv[1], sys.argv[2]
    tanzil = {}
    if len(sys.argv) == 4:
        with open(sys.argv[3], encoding="utf-8-sig") as f:
            t = json.load(f)
        tanzil = {(int(v["chapter"]), int(v["verse"])): str(v["text"]).strip() for ch in t.values() for v in ch}
        if len(tanzil) != 6236:
            fail(f"ملف تنزيل يحوي {len(tanzil)} آية بدلاً من 6236")

    with open(src, encoding="utf-8-sig") as f:
        rows = json.load(f)
    if not isinstance(rows, list):
        fail("الملف المتوقع قائمة من الآيات (hafsData_v18.json)")

    surahs: dict[int, dict] = {}
    for r in rows:
        sura = int(r["sora"] if "sora" in r else r["sura_no"])
        aya = int(r["aya_no"])
        text = str(r["aya_text"]).strip()
        plain = str(r["aya_text_emlaey"]).strip()
        expected_tail = str(aya).translate(ARABIC_DIGITS)
        if not text.endswith(expected_tail):
            fail(f"الآية {sura}:{aya} لا تنتهي برقمها")
        s = surahs.setdefault(sura, {
            "n": sura,
            "name": NAME_FIXES.get(sura, TASHKEEL.sub("", str(r["sora_name_ar"])).strip()),
            "en": str(r["sora_name_en"]).strip(),
            "type": "medinan" if sura in MEDINAN else "meccan",
            "ayahs": [],
        })
        ayah = {
            "n": aya,
            "t": text,                 # النص العثماني كما هو (مع رقم الآية في آخره)
            "s": plain,                # النص الإملائي — للبحث
            "p": int(r["page"]),       # رقم الصفحة في مصحف المدينة
            "j": int(r["jozz"]),       # رقم الجزء
        }
        alt = tanzil.get((sura, aya))
        if alt and alt != plain:
            ayah["s2"] = alt           # رسم إملائي بديل من تنزيل — للبحث فقط
        s["ayahs"].append(ayah)

    if sorted(surahs) != list(range(1, 115)):
        fail(f"عدد السور {len(surahs)} بدلاً من 114")
    total = 0
    for n in range(1, 115):
        ayahs = surahs[n]["ayahs"]
        ayahs.sort(key=lambda a: a["n"])
        if [a["n"] for a in ayahs] != list(range(1, len(ayahs) + 1)):
            fail(f"أرقام آيات سورة {n} غير متسلسلة")
        if len(ayahs) != AYAH_COUNTS[n - 1]:
            fail(f"سورة {n}: {len(ayahs)} آية والمتوقع {AYAH_COUNTS[n - 1]}")
        total += len(ayahs)
    if total != 6236:
        fail(f"مجموع الآيات {total} بدلاً من 6236")

    data = {
        "source": "مجمع الملك فهد لطباعة المصحف الشريف — رواية حفص عن عاصم (hafsData v18)",
        "surahs": [surahs[n] for n in range(1, 115)],
    }
    with open(out, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
    print(f"تم: 114 سورة، {total} آية → {out}")


if __name__ == "__main__":
    main()
