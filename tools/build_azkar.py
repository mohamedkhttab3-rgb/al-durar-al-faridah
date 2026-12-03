#!/usr/bin/env python3
"""
يحوّل بيانات «حصن المسلم» من مستودع Islamic-Pro-azkar-API إلى assets/data/azkar.json.

المصدر:  https://github.com/YousefAsalya/Islamic-Pro-azkar-API  → data/ar.json  (رخصة MIT)
         النص من كتاب «حصن المسلم» للشيخ سعيد بن علي بن وهف القحطاني.

الاستخدام:
    python3 tools/build_azkar.py path/to/ar.json assets/data/azkar.json [path/to/en.json]

الملف الإنجليزي (اختياري) من المستودع نفسه: يُضاف عنوان الباب ونص الترجمة لكل ذكر بعد التحقق
من تطابق أرقام الأبواب والأذكار وأعداد التكرار تماماً بين الملفين.

نص الذكر يُنسخ كما هو. تُصحَّح عناوين الأبواب فقط (تحويل أشكال العرض العربية
إلى الحروف القياسية وإزالة حركة شاردة في أول الكلمة).

تصحيح عدد التكرار: إذا نصّ متن الكتاب في آخر الذكر على عدد مرات التكرار لكامل الذكر
— مثل «(سبع مرات)» بعد القوسين الختاميين — وخالفه حقل count في المصدر، يُعتمد ما في المتن.
ويُعدّ تسبيح النوم (٣٣ + ٣٣ + ٣٤) ذكراً واحداً من 100 مرة. كل تصحيح يُطبع ويُسجَّل.
"""
import json
import re
import sys
import unicodedata


def fail(msg: str) -> None:
    print(f"خطأ: {msg}", file=sys.stderr)
    sys.exit(1)


TASHKEEL = re.compile(r"[\u064B-\u0652\u0640]")
NUMBERS = {"مرتين": 2, "ثلاث": 3, "ثلاثا": 3, "أربع": 4, "خمس": 5, "سبع": 7, "عشر": 10,
           "مائة": 100, "مئة": 100}
# عدد مذكور في آخر الذكر بعد «))» ويخص الذكر كله: (( ... )) (سبع مرات).
TRAILING_COUNT = re.compile(
    r"\)\)\s*\((مرتين|ثلاث|ثلاثا|أربع|خمس|سبع|عشر|مائة|مئة)\s*(?:مرات|مرة)?\s*\)\s*\.?\s*$")
SLEEP_TASBIH = re.compile(r"\(ثلاثا وثلاثين\).*\(ثلاثا وثلاثين\).*\(أربعا وثلاثين\)")


# تصحيحات نصية موثّقة بعد مقابلة البيانات بنسخة ثانية من «حصن المسلم» (rn0x/hisn_almuslim_json):
# (عنوان الباب، رقم الذكر) ← (النص الصحيح، الترجمة، السبب)
TEXT_FIXES = {
    ("الدعاء لمن قال غفر الله لك", 1): (
        "((وَلَكَ)).",
        "And you (too).",
        "في المصدر تكرر نص «جزاك الله خيراً» من باب «الدعاء لمن صنع إليك معروفاً» خطأً؛ "
        "والصواب في حصن المسلم: «ولك» (أحمد 5/28، والنسائي في عمل اليوم والليلة 421)",
    ),
}


def stated_count(text: str) -> int | None:
    t = TASHKEEL.sub("", text).strip()
    m = TRAILING_COUNT.search(t)
    if m:
        return NUMBERS[m.group(1)]
    if SLEEP_TASBIH.search(t):
        return 33 + 33 + 34
    return None


def clean_title(title: str) -> str:
    t = unicodedata.normalize("NFKC", title)
    t = re.sub(r"(^|\s)[ً-ْ]+", r"\1", t)   # حركة في بداية كلمة (خطأ مطبعي في المصدر)
    t = re.sub(r"\s+", " ", t)
    return t.strip()


def main() -> None:
    if len(sys.argv) not in (3, 4):
        fail("الاستخدام: build_azkar.py <ar.json> <out.json> [en.json]")
    with open(sys.argv[1], encoding="utf-8-sig") as f:
        cats = json.load(f)
    english = {}
    if len(sys.argv) == 4:
        with open(sys.argv[3], encoding="utf-8-sig") as f:
            english = {int(c["id"]): c for c in json.load(f)}
        for c in cats:
            e = english.get(int(c["id"]))
            if e is None:
                fail(f"الباب {c['id']} غير موجود في الملف الإنجليزي")
            ia = [(x["id"], x["count"]) for x in c.get("array") or []]
            ie = [(x["id"], x["count"]) for x in e.get("array") or []]
            if ia != ie:
                fail(f"عدم تطابق أذكار الباب {c['id']} بين العربي والإنجليزي")
    if not isinstance(cats, list):
        fail("الملف المتوقع قائمة أبواب (data/ar.json)")

    out_cats = []
    total = 0
    corrections = []
    for c in cats:
        items = []
        en_items = {x["id"]: x for x in (english.get(int(c["id"]), {}).get("array") or [])}
        for it in c.get("array") or []:
            text = str(it.get("text") or "").strip()
            if not text:
                continue
            try:
                count = int(it.get("count") or 1)
            except (TypeError, ValueError):
                count = 1
            count = max(count, 1)
            fix = TEXT_FIXES.get((clean_title(str(c.get("category") or "")), len(items) + 1))
            if fix:
                corrections.append(f"{clean_title(str(c.get('category') or ''))} — الذكر {len(items) + 1}: {fix[2]}")
                text = fix[0]
            stated = stated_count(text)
            if stated is not None and stated != count:
                corrections.append(f"{clean_title(str(c.get('category') or ''))} — الذكر {len(items) + 1}: "
                                   f"{count} ← {stated} (كما في المتن)")
                count = stated
            item = {"text": text, "count": count}
            en_text = " ".join(str((en_items.get(it["id"]) or {}).get("text") or "").split())
            if fix:
                en_text = fix[1]
            if en_text:
                item["text_en"] = en_text
            items.append(item)
        if not items:
            continue
        total += len(items)
        cat = {
            "id": int(c["id"]),
            "title": clean_title(str(c.get("category") or "")),
            "items": items,
        }
        e = english.get(int(c["id"]))
        if e and e.get("category"):
            cat["title_en"] = " ".join(str(e["category"]).split())
        out_cats.append(cat)

    if not any("الصباح" in c["title"] for c in out_cats):
        fail("لم يُعثر على باب أذكار الصباح")

    data = {
        "source": "حصن المسلم — سعيد بن علي بن وهف القحطاني (بيانات Islamic-Pro-azkar-API، رخصة MIT)",
        "corrections": corrections,
        "categories": out_cats,
    }
    with open(sys.argv[2], "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
    print(f"تم: {len(out_cats)} باباً، {total} ذكراً → {sys.argv[2]}")
    for c in corrections:
        print("  تصحيح:", c)


if __name__ == "__main__":
    main()
